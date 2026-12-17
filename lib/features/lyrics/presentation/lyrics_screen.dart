import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lyric/flutter_lyric.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/lyrics/domain/lyrics_models.dart';
import 'package:orbitune/features/lyrics/presentation/lyrics_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/artwork_palette_provider.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Optional callback importing custom `.lrc` / `.txt` lyrics text in tests.
typedef LyricsImporterCallback = Future<String?> Function();

/// Screen `#18` — Full-screen Synchronized & Static Lyrics viewer (`FEAT-11-01`
/// .. `FEAT-11-12`) with `.lrc` import, manual `±ms` sync calibration, font
/// scaling/alignment, and background customization.
class LyricsScreen extends ConsumerWidget {
  /// Creates a [LyricsScreen].
  const LyricsScreen({this.onImportLyrics, super.key});

  /// Optional `.lrc` / `.txt` importer override for widget tests.
  final LyricsImporterCallback? onImportLyrics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final snapshot = ref.watch(playerNotifierProvider);
    final track = snapshot.currentTrack;

    if (track == null) {
      return Scaffold(
        key: const ValueKey<String>('lyrics_screen'),
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.playerClose,
            onPressed: () => context.pop(),
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
          title: Text(l10n.lyricsTitle),
        ),
        body: OrbituneEmptyState(
          title: l10n.playerNothingPlaying,
          subtitle: l10n.lyricsNoTrackSubtitle,
          actionLabel: l10n.navHome,
          onAction: () => context.go(AppRoutes.home),
        ),
      );
    }

    final settings = ref.watch(settingsProvider);
    final paletteAsync = ref.watch(
      artworkPaletteProvider((url: track.artworkUrl, path: track.localPath)),
    );
    final palette =
        paletteAsync.asData?.value ?? ArtworkGradientColors.fallback;
    final scheme = Theme.of(context).colorScheme;
    final animDuration = OrbituneDurations.resolve(
      context,
      OrbituneDurations.route,
    );

    final (
      BoxDecoration bgDecoration,
      Color fgColor,
      Color mutedColor,
    ) = switch (settings.lyricsBackgroundMode) {
      LyricsBackgroundMode.artworkGradient => (
        BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              palette.topColor,
              palette.middleColor,
              palette.bottomColor,
            ],
          ),
        ),
        Colors.white,
        Colors.white.withValues(alpha: 0.65),
      ),
      LyricsBackgroundMode.themeSurface => (
        BoxDecoration(color: scheme.surface),
        scheme.onSurface,
        scheme.onSurfaceVariant,
      ),
      LyricsBackgroundMode.amoledBlack => (
        const BoxDecoration(color: Colors.black),
        Colors.white,
        const Color(0xFFA1A1B5),
      ),
      LyricsBackgroundMode.frostedDark => (
        const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF14182B), Color(0xFF0B0D18)],
          ),
        ),
        Colors.white,
        const Color(0xFFB4BCD0),
      ),
    };

    final needsScrim =
        settings.lyricsBackgroundMode == LyricsBackgroundMode.artworkGradient;

    return Scaffold(
      key: const ValueKey<String>('lyrics_screen'),
      backgroundColor: scheme.surface,
      body: AnimatedContainer(
        duration: animDuration,
        decoration: bgDecoration,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: needsScrim
                ? Colors.black.withValues(alpha: 0.52)
                : Colors.transparent,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              child: Column(
                children: <Widget>[
                  _LyricsTopBar(
                    track: track,
                    fgColor: fgColor,
                    mutedColor: mutedColor,
                    onImport: () => _handleImport(context, ref, track),
                    onRefresh: () => ref
                        .read(currentTrackLyricsProvider.notifier)
                        .refreshOnline(),
                    onCustomize: () => _showCustomizeSheet(context, ref),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: OrbituneBreakpoints.maxContentWidth,
                        ),
                        child: OrbituneLyricsBody(
                          track: track,
                          fgColor: fgColor,
                          mutedColor: mutedColor,
                          accentColor:
                              settings.lyricsBackgroundMode ==
                                  LyricsBackgroundMode.themeSurface
                              ? scheme.primary
                              : palette.accentColor,
                          onImport: () => _handleImport(context, ref, track),
                        ),
                      ),
                    ),
                  ),
                  _LyricsSyncAndTransportBar(
                    track: track,
                    fgColor: fgColor,
                    mutedColor: mutedColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleImport(
    BuildContext context,
    WidgetRef ref,
    Track track,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    String? rawText;
    final customImporter = onImportLyrics;
    if (customImporter != null) {
      rawText = await customImporter();
    } else {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['lrc', 'txt'],
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        rawText = utf8.decode(bytes, allowMalformed: true);
      }
    }

    if (rawText == null || rawText.trim().isEmpty) {
      return;
    }
    final res = await ref
        .read(currentTrackLyricsProvider.notifier)
        .importLyrics(track, rawText);
    if (!context.mounted) return;
    final msg = switch (res) {
      Success<LyricsEntry>() => l10n.lyricsImportedSuccess,
      FailureResult<LyricsEntry>(:final failure) => failure.message,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showCustomizeSheet(BuildContext context, WidgetRef ref) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext ctx) => const _LyricsCustomizationSheet(),
    );
  }
}

/// Reusable synced + static lyrics viewport shared by [LyricsScreen] and
/// the `>= 1024dp` wide Now Playing two-pane split.
class OrbituneLyricsBody extends ConsumerStatefulWidget {
  /// Creates an [OrbituneLyricsBody].
  const OrbituneLyricsBody({
    required this.track,
    required this.fgColor,
    required this.mutedColor,
    required this.accentColor,
    this.onImport,
    super.key,
  });

  /// Active track whose lyrics are displayed.
  final Track track;

  /// High-contrast foreground color for active lines.
  final Color fgColor;

  /// Muted foreground color for inactive lines.
  final Color mutedColor;

  /// Highlight color for the active synced line.
  final Color accentColor;

  /// Optional callback invoked when user taps "Import .lrc / .txt".
  final VoidCallback? onImport;

  @override
  ConsumerState<OrbituneLyricsBody> createState() => _OrbituneLyricsBodyState();
}

class _OrbituneLyricsBodyState extends ConsumerState<OrbituneLyricsBody> {
  late final OrbituneLyricProgressSource _progressSource;
  late final LyricController _lyricController;
  String? _loadedSignature;

  @override
  void initState() {
    super.initState();
    final handler = ref.read(audioHandlerProvider);
    _progressSource = OrbituneLyricProgressSource(handler);
    _lyricController = LyricController(progressSource: _progressSource);
  }

  @override
  void dispose() {
    _lyricController.dispose();
    unawaited(_progressSource.dispose());
    super.dispose();
  }

  void _syncControllerWithEntry(LyricsEntry? entry) {
    if (entry == null || !entry.hasSynced) {
      if (_loadedSignature != null) {
        _loadedSignature = null;
        _lyricController.clear();
      }
      return;
    }

    final signature =
        '${entry.trackKey}:${entry.updatedAtMs}:${entry.syncedLrc.hashCode}';
    if (_loadedSignature != signature) {
      _loadedSignature = signature;
      _lyricController.load(entry.syncedLrc!);
    }
    final nextOffset = Duration(milliseconds: entry.offsetMs);
    if (_lyricController.timeOffset != nextOffset) {
      _lyricController.timeOffset = nextOffset;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lyricsAsync = ref.watch(currentTrackLyricsProvider);
    final settings = ref.watch(settingsProvider);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return lyricsAsync.when(
      loading: () => ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        itemCount: 8,
        itemBuilder: (BuildContext context, int index) =>
            const OrbituneShimmerTile(),
      ),
      error: (Object error, _) => OrbituneErrorState(
        failure: error is AppFailure
            ? error
            : UnexpectedFailure(error.toString(), cause: error),
        actionLabel: l10n.errorRetry,
        onRetry: () =>
            ref.read(currentTrackLyricsProvider.notifier).refreshOnline(),
      ),
      data: (LyricsEntry? entry) {
        _syncControllerWithEntry(entry);
        if (entry == null || !entry.hasAny) {
          return OrbituneEmptyState(
            title: l10n.lyricsEmptyTitle,
            subtitle: l10n.lyricsEmptySubtitle,
            actionLabel: widget.onImport != null
                ? l10n.lyricsImportAction
                : l10n.lyricsSearchOnlineAction,
            onAction:
                widget.onImport ??
                () => ref
                    .read(currentTrackLyricsProvider.notifier)
                    .refreshOnline(),
          );
        }

        if (entry.hasSynced) {
          final textAlign = settings.lyricsAlignment == LyricsAlignment.center
              ? TextAlign.center
              : TextAlign.start;
          final contentAlign =
              settings.lyricsAlignment == LyricsAlignment.center
              ? LyricContentAlignment.center
              : LyricContentAlignment.start;
          final fontSize = settings.lyricsFontSize.clamp(14.0, 36.0);

          final preset = LyricPreset(
            displayMode: LyricDisplayMode.scrollable,
            textStyle: TextStyle(
              fontSize: fontSize,
              height: 1.4,
              color: widget.mutedColor,
              fontWeight: FontWeight.w500,
            ),
            activeTextStyle: TextStyle(
              fontSize: fontSize + 4,
              height: 1.4,
              color: widget.fgColor,
              fontWeight: FontWeight.w700,
            ),
            selectedTextColor: widget.fgColor,
            textAlign: textAlign,
            contentAlignment: contentAlign,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            lineSpacing: 22,
            activeAnchor: const LyricAnchor.fraction(
              0.42,
              target: LyricAnchorTarget.mainText,
            ),
            highlight: LyricHighlight.solid(
              widget.accentColor,
              tailFadeWidth: 20,
            ),
            edgeFade: const LyricEdgeFade.fraction(top: 0.08, bottom: 0.14),
            scrollAnimation: disableAnimations
                ? const LyricScrollAnimation.fixed(duration: Duration.zero)
                : const LyricScrollAnimation.fixed(
                    duration: Duration(milliseconds: 420),
                  ),
            interactive: true,
          );

          return LyricView(
            key: const ValueKey<String>('lyrics_synced_view'),
            controller: _lyricController,
            preset: preset,
            onLineTap: (LyricLineDetails details) {
              HapticFeedback.lightImpact();
              final targetPos = details.seekPosition.isNegative
                  ? Duration.zero
                  : details.seekPosition;
              ref.read(playerNotifierProvider.notifier).seekTo(targetPos);
            },
          );
        }

        // Static plain-text lyrics fallback.
        final lines = entry.displayText
            .split('\n')
            .map((String l) => l.trimRight())
            .toList(growable: false);
        final textAlign = settings.lyricsAlignment == LyricsAlignment.center
            ? TextAlign.center
            : TextAlign.start;

        return ListView.builder(
          key: const ValueKey<String>('lyrics_static_view'),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          itemCount: lines.length,
          itemBuilder: (BuildContext context, int index) {
            final line = lines[index];
            if (line.isEmpty) {
              return const SizedBox(height: 14);
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: SelectableText(
                line,
                textAlign: textAlign,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: settings.lyricsFontSize.clamp(14.0, 36.0),
                  height: 1.5,
                  color: widget.fgColor.withValues(alpha: 0.92),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _LyricsTopBar extends StatelessWidget {
  const _LyricsTopBar({
    required this.track,
    required this.fgColor,
    required this.mutedColor,
    required this.onImport,
    required this.onRefresh,
    required this.onCustomize,
  });

  final Track track;
  final Color fgColor;
  final Color mutedColor;
  final VoidCallback onImport;
  final VoidCallback onRefresh;
  final VoidCallback onCustomize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Row(
        children: <Widget>[
          IconButton(
            key: const ValueKey<String>('lyrics_close_btn'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            color: fgColor,
            tooltip: l10n.playerClose,
            onPressed: () => context.pop(),
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
          ),
          ArtworkImage(
            artworkUrl: track.artworkUrl,
            localPath: track.localPath,
            size: 40,
            borderRadius: 10,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: fgColor),
                ),
                Text(
                  track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: mutedColor),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey<String>('lyrics_import_btn'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            color: fgColor,
            tooltip: l10n.lyricsImportAction,
            onPressed: onImport,
            icon: const Icon(Icons.upload_file_rounded),
          ),
          IconButton(
            key: const ValueKey<String>('lyrics_refresh_btn'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            color: fgColor,
            tooltip: l10n.lyricsSearchOnlineAction,
            onPressed: onRefresh,
            icon: const Icon(Icons.sync_rounded),
          ),
          IconButton(
            key: const ValueKey<String>('lyrics_customize_btn'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            color: fgColor,
            tooltip: l10n.lyricsCustomizeAction,
            onPressed: onCustomize,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
    );
  }
}

class _LyricsSyncAndTransportBar extends ConsumerWidget {
  const _LyricsSyncAndTransportBar({
    required this.track,
    required this.fgColor,
    required this.mutedColor,
  });

  final Track track;
  final Color fgColor;
  final Color mutedColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = OrbituneDesignTokens.of(context);
    final snapshot = ref.watch(playerNotifierProvider);
    final entry = ref.watch(currentTrackLyricsProvider).asData?.value;
    final notifier = ref.read(playerNotifierProvider.notifier);
    final lyricsNotifier = ref.read(currentTrackLyricsProvider.notifier);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: fgColor.withValues(alpha: 0.08),
        border: Border(top: BorderSide(color: fgColor.withValues(alpha: 0.14))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (entry != null && entry.hasSynced)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('lyrics_offset_minus_500'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: fgColor,
                    ),
                    onPressed: () => lyricsNotifier.adjustOffset(deltaMs: -500),
                    child: const Text('-0.5s'),
                  ),
                  TextButton(
                    key: const ValueKey<String>('lyrics_offset_minus_100'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: fgColor,
                    ),
                    onPressed: () => lyricsNotifier.adjustOffset(deltaMs: -100),
                    child: const Text('-0.1s'),
                  ),
                  ActionChip(
                    key: const ValueKey<String>('lyrics_offset_reset'),
                    label: Text(
                      l10n.lyricsOffsetLabel(entry.offsetMs),
                      style: const TextStyle(
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    onPressed: () => lyricsNotifier.adjustOffset(reset: true),
                  ),
                  TextButton(
                    key: const ValueKey<String>('lyrics_offset_plus_100'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: fgColor,
                    ),
                    onPressed: () => lyricsNotifier.adjustOffset(deltaMs: 100),
                    child: const Text('+0.1s'),
                  ),
                  TextButton(
                    key: const ValueKey<String>('lyrics_offset_plus_500'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: fgColor,
                    ),
                    onPressed: () => lyricsNotifier.adjustOffset(deltaMs: 500),
                    child: const Text('+0.5s'),
                  ),
                ],
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                color: fgColor,
                tooltip: l10n.playerPrevious,
                onPressed: snapshot.hasPrevious
                    ? () => notifier.skipPrevious()
                    : null,
                icon: const Icon(Icons.skip_previous_rounded, size: 30),
              ),
              const SizedBox(width: 12),
              FilledButton.tonal(
                key: const ValueKey<String>('lyrics_play_pause_btn'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(56, 48),
                  backgroundColor: tokens.playAccent,
                  foregroundColor: tokens.onPlayAccent,
                ),
                onPressed: () => notifier.togglePlayPause(),
                child: Icon(
                  snapshot.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                color: fgColor,
                tooltip: l10n.playerNext,
                onPressed: snapshot.hasNext ? () => notifier.skipNext() : null,
                icon: const Icon(Icons.skip_next_rounded, size: 30),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LyricsCustomizationSheet extends ConsumerWidget {
  const _LyricsCustomizationSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                l10n.lyricsCustomizeAction,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    l10n.lyricsFontSizeLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${settings.lyricsFontSize.round()} sp',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
              Slider(
                key: const ValueKey<String>('lyrics_font_size_slider'),
                value: settings.lyricsFontSize.clamp(14.0, 36.0),
                min: 14,
                max: 36,
                divisions: 11,
                onChanged: (double value) {
                  settingsNotifier.updateSettings(
                    (AppSettings s) => s.copyWith(lyricsFontSize: value),
                  );
                },
              ),
              const SizedBox(height: 12),
              Text(
                l10n.lyricsAlignmentLabel,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SegmentedButton<LyricsAlignment>(
                segments: <ButtonSegment<LyricsAlignment>>[
                  ButtonSegment<LyricsAlignment>(
                    value: LyricsAlignment.center,
                    label: Text(l10n.lyricsAlignCenter),
                    icon: const Icon(Icons.format_align_center_rounded),
                  ),
                  ButtonSegment<LyricsAlignment>(
                    value: LyricsAlignment.start,
                    label: Text(l10n.lyricsAlignStart),
                    icon: const Icon(Icons.format_align_left_rounded),
                  ),
                ],
                selected: <LyricsAlignment>{settings.lyricsAlignment},
                onSelectionChanged: (Set<LyricsAlignment> selected) {
                  settingsNotifier.updateSettings(
                    (AppSettings s) =>
                        s.copyWith(lyricsAlignment: selected.first),
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                l10n.lyricsBackgroundLabel,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: Text(l10n.lyricsBgArtwork),
                    selected:
                        settings.lyricsBackgroundMode ==
                        LyricsBackgroundMode.artworkGradient,
                    onSelected: (_) => settingsNotifier.updateSettings(
                      (AppSettings s) => s.copyWith(
                        lyricsBackgroundMode:
                            LyricsBackgroundMode.artworkGradient,
                      ),
                    ),
                  ),
                  ChoiceChip(
                    label: Text(l10n.lyricsBgTheme),
                    selected:
                        settings.lyricsBackgroundMode ==
                        LyricsBackgroundMode.themeSurface,
                    onSelected: (_) => settingsNotifier.updateSettings(
                      (AppSettings s) => s.copyWith(
                        lyricsBackgroundMode: LyricsBackgroundMode.themeSurface,
                      ),
                    ),
                  ),
                  ChoiceChip(
                    label: Text(l10n.lyricsBgAmoled),
                    selected:
                        settings.lyricsBackgroundMode ==
                        LyricsBackgroundMode.amoledBlack,
                    onSelected: (_) => settingsNotifier.updateSettings(
                      (AppSettings s) => s.copyWith(
                        lyricsBackgroundMode: LyricsBackgroundMode.amoledBlack,
                      ),
                    ),
                  ),
                  ChoiceChip(
                    label: Text(l10n.lyricsBgFrosted),
                    selected:
                        settings.lyricsBackgroundMode ==
                        LyricsBackgroundMode.frostedDark,
                    onSelected: (_) => settingsNotifier.updateSettings(
                      (AppSettings s) => s.copyWith(
                        lyricsBackgroundMode: LyricsBackgroundMode.frostedDark,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
