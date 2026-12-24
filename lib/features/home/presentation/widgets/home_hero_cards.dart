import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/artwork_palette_provider.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Dynamic-artwork hero card used for the Home "Continue Listening" section.
class HomeContinueHeroCard extends ConsumerWidget {
  /// Creates a [HomeContinueHeroCard].
  const HomeContinueHeroCard({
    required this.track,
    required this.position,
    required this.dataSaver,
    required this.onTap,
    this.onLongPress,
    this.eyebrowLabel,
    super.key,
  });

  /// Active or last-played track to resume.
  final Track track;

  /// Saved playback offset within [track].
  final Duration position;

  /// Reduces artwork decode resolution when Data-Saver mode is enabled.
  final bool dataSaver;

  /// Primary tap callback resuming playback.
  final VoidCallback onTap;

  /// Optional long-press callback opening the track context sheet.
  final VoidCallback? onLongPress;

  /// Optional eyebrow label above the track title.
  final String? eyebrowLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isDark = theme.brightness == Brightness.dark;
    final isAmoled = scheme.surface == Colors.black;

    final palette =
        ref
            .watch(
              artworkPaletteProvider((
                url: track.artworkUrl,
                path: track.localPath,
              )),
            )
            .value ??
        ArtworkGradientColors.fallback;

    final progress = track.durationMs > 0
        ? (position.inMilliseconds / track.durationMs).clamp(0.0, 1.0)
        : 0.0;
    final showTiming = track.durationMs > 0 || position > Duration.zero;
    final borderRadius = BorderRadius.circular(20);

    final primaryForeground = isDark
        ? const Color(0xFFF8FAFC)
        : scheme.onPrimaryContainer;
    final secondaryForeground = isDark
        ? Colors.white.withValues(alpha: 0.80)
        : scheme.onPrimaryContainer.withValues(alpha: 0.78);
    final progressTrackColor = isDark
        ? Colors.white.withValues(alpha: 0.20)
        : scheme.onPrimaryContainer.withValues(alpha: 0.16);
    final progressValueColor = isDark ? tokens.playAccent : scheme.primary;

    final gradient = isDark
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              palette.topColor,
              palette.middleColor,
              palette.bottomColor,
            ],
          )
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              scheme.primaryContainer,
              Color.lerp(scheme.primaryContainer, palette.accentColor, 0.14) ??
                  scheme.primaryContainer,
            ],
          );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: borderRadius,
          border: isAmoled ? Border.all(color: tokens.amoledBorder) : null,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.45)
                  : Colors.transparent,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTap();
                },
                onLongPress: onLongPress == null
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        onLongPress!();
                      },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          ArtworkImage(
                            artworkUrl: track.artworkUrl,
                            localPath: track.localPath,
                            size: 72,
                            borderRadius: tokens.artworkRadius,
                            dataSaver: dataSaver,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.graphic_eq_rounded,
                                      size: 14,
                                      color: progressValueColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        (eyebrowLabel ?? l10n.homePlayingResume)
                                            .toUpperCase(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: secondaryForeground,
                                              letterSpacing: 0.6,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: primaryForeground,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: secondaryForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: tokens.playAccent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: tokens.onPlayAccent,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                      if (showTiming) ...<Widget>[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 4,
                            backgroundColor: progressTrackColor,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progressValueColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              _formatDuration(position),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: secondaryForeground,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (track.durationMs > 0)
                              Text(
                                _formatDuration(
                                  Duration(milliseconds: track.durationMs),
                                ),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: secondaryForeground,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wide snap spotlight carousel with artwork backdrop, bottom contrast scrim,
/// kind badge, circular action button, and stadium-pill page indicator.
class HomeSpotlightCarousel extends StatefulWidget {
  /// Creates a [HomeSpotlightCarousel].
  const HomeSpotlightCarousel({
    required this.items,
    required this.dataSaver,
    required this.onItemTap,
    this.onItemLongPress,
    this.badgeLabelBuilder,
    this.height = 188,
    super.key,
  });

  /// Discovery items displayed in the carousel (capped at 10 cards).
  final List<YtmDiscoveryItem> items;

  /// Reduces artwork decode resolution when Data-Saver mode is enabled.
  final bool dataSaver;

  /// Invoked when a spotlight card is tapped.
  final void Function(YtmDiscoveryItem item, int index) onItemTap;

  /// Optional long-press callback opening contextual actions.
  final ValueChanged<YtmDiscoveryItem>? onItemLongPress;

  /// Optional override mapping a [YtmItemKind] to its badge label.
  final String Function(BuildContext context, YtmItemKind kind)?
  badgeLabelBuilder;

  /// Visual card height in logical pixels.
  final double height;

  @override
  State<HomeSpotlightCarousel> createState() => _HomeSpotlightCarouselState();
}

class _HomeSpotlightCarouselState extends State<HomeSpotlightCarousel> {
  static const int _maxVisibleCards = 10;

  PageController? _pageController;
  double _viewportFraction = 0.88;
  int _currentPage = 0;

  List<YtmDiscoveryItem> get _visibleItems =>
      widget.items.take(_maxVisibleCards).toList(growable: false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.sizeOf(
      context,
    ).width.clamp(0.0, OrbituneBreakpoints.maxDashboardWidth);
    final nextFraction = width >= OrbituneBreakpoints.expanded
        ? 0.42
        : (width >= OrbituneBreakpoints.medium ? 0.56 : 0.88);
    if (_pageController == null || _viewportFraction != nextFraction) {
      final previous = _pageController;
      _viewportFraction = nextFraction;
      final clampedInitial = _visibleItems.isEmpty
          ? 0
          : _currentPage.clamp(0, _visibleItems.length - 1);
      _pageController = PageController(
        initialPage: clampedInitial,
        viewportFraction: _viewportFraction,
      );
      previous?.dispose();
    }
  }

  @override
  void didUpdateWidget(covariant HomeSpotlightCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = _visibleItems.length;
    if (count == 0) {
      _currentPage = 0;
    } else if (_currentPage >= count) {
      _currentPage = count - 1;
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isAmoled = scheme.surface == Colors.black;
    final duration = OrbituneDurations.resolve(
      context,
      OrbituneDurations.miniPlayer,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _pageController,
            itemCount: items.length,
            onPageChanged: (int index) {
              if (_currentPage != index) {
                setState(() => _currentPage = index);
              }
            },
            itemBuilder: (BuildContext context, int index) {
              final item = items[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _SpotlightCard(
                  item: item,
                  badgeLabel:
                      widget.badgeLabelBuilder?.call(context, item.kind) ??
                      _defaultBadgeLabel(context, item.kind),
                  dataSaver: widget.dataSaver,
                  isAmoled: isAmoled,
                  amoledBorder: tokens.amoledBorder,
                  playAccent: tokens.playAccent,
                  onPlayAccent: tokens.onPlayAccent,
                  onTap: () => widget.onItemTap(item, index),
                  onLongPress: widget.onItemLongPress == null
                      ? null
                      : () => widget.onItemLongPress!(item),
                ),
              );
            },
          ),
        ),
        if (items.length > 1) ...<Widget>[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (var i = 0; i < items.length; i++)
                _SpotlightIndicatorDot(
                  isActive: i == _currentPage,
                  activeColor: scheme.primary,
                  inactiveColor: scheme.onSurfaceVariant.withValues(
                    alpha: 0.35,
                  ),
                  duration: duration,
                ),
            ],
          ),
        ],
      ],
    );
  }

  static String _defaultBadgeLabel(BuildContext context, YtmItemKind kind) {
    final l10n = AppLocalizations.of(context)!;
    return switch (kind) {
      YtmItemKind.song => l10n.searchFilterSongs,
      YtmItemKind.video => l10n.searchFilterVideos,
      YtmItemKind.album => l10n.searchScopeAlbum,
      YtmItemKind.artist => l10n.searchScopeArtist,
      YtmItemKind.playlist => l10n.searchFilterPlaylists,
    };
  }
}

final class _SpotlightCard extends StatelessWidget {
  const _SpotlightCard({
    required this.item,
    required this.badgeLabel,
    required this.dataSaver,
    required this.isAmoled,
    required this.amoledBorder,
    required this.playAccent,
    required this.onPlayAccent,
    required this.onTap,
    this.onLongPress,
  });

  final YtmDiscoveryItem item;
  final String badgeLabel;
  final bool dataSaver;
  final bool isAmoled;
  final Color amoledBorder;
  final Color playAccent;
  final Color onPlayAccent;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasArtwork = item.artworkUrl != null && item.artworkUrl!.isNotEmpty;
    final borderRadius = BorderRadius.circular(22);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: isAmoled ? Border.all(color: amoledBorder) : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (hasArtwork)
              Positioned.fill(
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: ArtworkImage(
                    artworkUrl: item.artworkUrl,
                    size: 256,
                    borderRadius: 0,
                    dataSaver: dataSaver,
                  ),
                ),
              )
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      scheme.surfaceContainerHigh,
                      scheme.primaryContainer.withValues(alpha: 0.45),
                    ],
                  ),
                ),
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Icon(
                      item.isPlayable
                          ? Icons.music_note_rounded
                          : Icons.album_rounded,
                      size: 64,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.transparent,
                    Color(0x94000000),
                    Color(0xD6000000),
                  ],
                  stops: <double>[0.22, 0.62, 1.0],
                ),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTap();
                },
                onLongPress: onLongPress == null
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        onLongPress!();
                      },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: ShapeDecoration(
                          color: Colors.black.withValues(alpha: 0.58),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          badgeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (item.subtitle.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    item.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.white.withValues(
                                        alpha: 0.84,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: item.isPlayable
                                  ? playAccent
                                  : scheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              item.isPlayable
                                  ? Icons.play_arrow_rounded
                                  : Icons.arrow_forward_rounded,
                              color: item.isPlayable
                                  ? onPlayAccent
                                  : scheme.onPrimary,
                              size: 26,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _SpotlightIndicatorDot extends StatelessWidget {
  const _SpotlightIndicatorDot({
    required this.isActive,
    required this.activeColor,
    required this.inactiveColor,
    required this.duration,
  });

  final bool isActive;
  final Color activeColor;
  final Color inactiveColor;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final decoration = ShapeDecoration(
      color: isActive ? activeColor : inactiveColor,
      shape: const StadiumBorder(),
    );
    final width = isActive ? 20.0 : 6.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: duration == Duration.zero
          ? Container(width: width, height: 6, decoration: decoration)
          : AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: width,
              height: 6,
              decoration: decoration,
            ),
    );
  }
}

String _formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds.clamp(0, 86400);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final secStr = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$secStr';
  }
  return '$minutes:$secStr';
}
