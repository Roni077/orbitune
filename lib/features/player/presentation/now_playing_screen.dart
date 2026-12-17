import 'package:audio_video_progress_bar/audio_video_progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/features/lyrics/presentation/lyrics_screen.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/artwork_palette_provider.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/player/presentation/widgets/audio_visualizer.dart';
import 'package:orbitune/features/playlists/presentation/widgets/add_to_playlist_sheet.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#11` — Full-screen Now Playing view with dynamic artwork-derived
/// gradient, protective contrast scrim, animated artwork, audio visualizer,
/// interactive seek bar, swipe gestures, and two-pane desktop/tablet support.
class NowPlayingScreen extends ConsumerWidget {
  /// Creates a [NowPlayingScreen].
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final currentTrack = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => s.currentTrack,
      ),
    );
    final track = currentTrack;

    if (track == null) {
      return Scaffold(
        key: const ValueKey<String>('now_playing_screen'),
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.playerClose,
            onPressed: () => context.pop(),
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
          title: Text(l10n.screenNowPlaying),
        ),
        body: OrbituneEmptyState(
          title: l10n.playerNothingPlaying,
          subtitle: l10n.queueEmptySubtitle,
          actionLabel: l10n.navHome,
          onAction: () => context.go(AppRoutes.home),
        ),
      );
    }

    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );
    final paletteAsync = ref.watch(
      artworkPaletteProvider((url: track.artworkUrl, path: track.localPath)),
    );
    final palette =
        paletteAsync.asData?.value ?? ArtworkGradientColors.fallback;
    final animDuration = OrbituneDurations.resolve(
      context,
      OrbituneDurations.route,
    );

    return Scaffold(
      key: const ValueKey<String>('now_playing_screen'),
      backgroundColor: palette.bottomColor,
      body: AnimatedContainer(
        duration: animDuration,
        decoration: BoxDecoration(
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
        child: DecoratedBox(
          // Protective dark scrim guaranteeing >= 4.5:1 foreground contrast.
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.48),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final isExpanded =
                      constraints.maxWidth >= OrbituneBreakpoints.expanded;
                  if (isExpanded) {
                    return Row(
                      children: <Widget>[
                        Expanded(
                          flex: 6,
                          child: _NowPlayingMainPane(
                            track: track,
                            palette: palette,
                            dataSaver: dataSaver,
                            showQueueButton: false,
                          ),
                        ),
                        VerticalDivider(
                          width: 1,
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                        Expanded(
                          flex: 4,
                          child: _EmbeddedQueuePane(
                            track: track,
                            palette: palette,
                          ),
                        ),
                      ],
                    );
                  }

                  return _NowPlayingMainPane(
                    track: track,
                    palette: palette,
                    dataSaver: dataSaver,
                    showQueueButton: true,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NowPlayingMainPane extends ConsumerWidget {
  const _NowPlayingMainPane({
    required this.track,
    required this.palette,
    required this.dataSaver,
    required this.showQueueButton,
  });

  final Track track;
  final ArtworkGradientColors palette;
  final bool dataSaver;
  final bool showQueueButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = OrbituneDesignTokens.of(context);
    final isFavorite =
        ref.watch(isTrackFavoriteProvider(track.id)).asData?.value ?? false;
    final sleepState = ref.watch(sleepTimerProvider).asData?.value;
    final controls = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => (
          playing: s.playing,
          isBuffering: s.isBuffering,
          isReconnecting: s.isReconnecting,
          reconnectAttempt: s.reconnectAttempt,
          activeFailure: s.activeFailure,
          liveStreamTitle: s.liveStreamTitle,
          shuffleEnabled: s.shuffleEnabled,
          repeatMode: s.repeatMode,
          hasPrevious: s.hasPrevious,
          hasNext: s.hasNext,
          speed: s.speed,
        ),
      ),
    );
    final notifier = ref.read(playerNotifierProvider.notifier);

    final badgeLabel = track.isLiveStream
        ? l10n.playerLiveBadge
        : (track.codec != AudioCodec.unknown
              ? track.codec.name.toUpperCase()
              : track.sourceType.name.toUpperCase());

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragEnd: (DragEndDetails details) {
        if ((details.primaryVelocity ?? 0) > 350) {
          context.pop();
        }
      },
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.pagePadding + 4,
          vertical: 12,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconButton(
                      key: const ValueKey<String>('now_playing_close_btn'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      color: Colors.white,
                      tooltip: l10n.playerClose,
                      onPressed: () => context.pop(),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 30,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        badgeLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      key: const ValueKey<String>('now_playing_details_btn'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      color: Colors.white,
                      tooltip: l10n.playerSongDetailsAction,
                      onPressed: () =>
                          context.push(AppRoutes.songDetails(track.id)),
                      icon: const Icon(Icons.info_outline_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Center(
                  child: GestureDetector(
                    key: const ValueKey<String>('now_playing_artwork_swipe'),
                    onHorizontalDragEnd: (DragEndDetails details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity < -250) {
                        HapticFeedback.lightImpact();
                        notifier.skipNext();
                      } else if (velocity > 250) {
                        HapticFeedback.lightImpact();
                        notifier.skipPrevious();
                      }
                    },
                    child: AnimatedScale(
                      scale: controls.playing ? 1.0 : 0.94,
                      duration: OrbituneDurations.resolve(
                        context,
                        OrbituneDurations.route,
                      ),
                      curve: Curves.easeOutCubic,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.45),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: LayoutBuilder(
                          builder:
                              (
                                BuildContext context,
                                BoxConstraints artConstraints,
                              ) {
                                final side = artConstraints.maxWidth
                                    .clamp(180.0, 320.0)
                                    .toDouble();
                                return ArtworkImage(
                                  artworkUrl: track.artworkUrl,
                                  localPath: track.localPath,
                                  size: side,
                                  borderRadius: 24,
                                  dataSaver: dataSaver,
                                  iconSize: 84,
                                );
                              },
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _NowPlayingVisualizerSection(accentColor: palette.accentColor),
                const SizedBox(height: 20),
                Text(
                  track.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    InkWell(
                      onTap:
                          track.artistId != null && track.artistId!.isNotEmpty
                          ? () => context.push(
                              AppRoutes.artistDetails(track.artistId!),
                            )
                          : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          (track.isLiveStream &&
                                  controls.liveStreamTitle != null &&
                                  controls.liveStreamTitle!.isNotEmpty)
                              ? controls.liveStreamTitle!
                              : track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ),
                    if (track.album != null && track.album!.isNotEmpty)
                      InkWell(
                        onTap:
                            track.albumId != null && track.albumId!.isNotEmpty
                            ? () => context.push(
                                AppRoutes.albumDetails(track.albumId!),
                              )
                            : null,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '• ${track.album!}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (controls.isReconnecting ||
                    controls.activeFailure != null) ...<Widget>[
                  const SizedBox(height: 14),
                  _PlaybackStatusBanner(
                    failure: controls.activeFailure,
                    isReconnecting: controls.isReconnecting,
                    reconnectAttempt: controls.reconnectAttempt,
                    onRetry: notifier.retryPlayback,
                  ),
                ],
                const SizedBox(height: 18),
                _NowPlayingProgressSection(
                  trackDuration: track.duration,
                  accentColor: palette.accentColor,
                  onSeek: notifier.seekTo,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    IconButton(
                      key: const ValueKey<String>('now_playing_shuffle'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerShuffle,
                      color: controls.shuffleEnabled
                          ? tokens.playAccent
                          : Colors.white.withValues(alpha: 0.8),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        notifier.toggleShuffle();
                      },
                      icon: const Icon(Icons.shuffle_rounded),
                    ),
                    IconButton(
                      key: const ValueKey<String>('now_playing_previous'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerPrevious,
                      color: Colors.white,
                      onPressed: controls.hasPrevious
                          ? () {
                              HapticFeedback.lightImpact();
                              notifier.skipPrevious();
                            }
                          : null,
                      icon: const Icon(Icons.skip_previous_rounded, size: 34),
                    ),
                    SizedBox(
                      width: 68,
                      height: 68,
                      child: FloatingActionButton(
                        key: const ValueKey<String>('now_playing_play_pause'),
                        heroTag: 'nowPlayingFab',
                        backgroundColor: tokens.playAccent,
                        foregroundColor: tokens.onPlayAccent,
                        tooltip: controls.playing
                            ? l10n.playerPause
                            : l10n.playerPlay,
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          notifier.togglePlayPause();
                        },
                        child: controls.isBuffering
                            ? SizedBox(
                                width: 26,
                                height: 26,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.8,
                                  color: tokens.onPlayAccent,
                                ),
                              )
                            : Icon(
                                controls.playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 38,
                              ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('now_playing_next'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerNext,
                      color: Colors.white,
                      onPressed: controls.hasNext
                          ? () {
                              HapticFeedback.lightImpact();
                              notifier.skipNext();
                            }
                          : null,
                      icon: const Icon(Icons.skip_next_rounded, size: 34),
                    ),
                    IconButton(
                      key: const ValueKey<String>('now_playing_repeat'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: switch (controls.repeatMode) {
                        OrbituneRepeatMode.off => l10n.playerRepeatOff,
                        OrbituneRepeatMode.all => l10n.playerRepeatAll,
                        OrbituneRepeatMode.one => l10n.playerRepeatOne,
                      },
                      color: controls.repeatMode == OrbituneRepeatMode.off
                          ? Colors.white.withValues(alpha: 0.8)
                          : tokens.playAccent,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        notifier.cycleRepeatMode();
                      },
                      icon: Icon(
                        controls.repeatMode == OrbituneRepeatMode.one
                            ? Icons.repeat_one_rounded
                            : Icons.repeat_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: <Widget>[
                    IconButton(
                      key: const ValueKey<String>('now_playing_favorite'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerFavorite,
                      color: isFavorite ? Colors.redAccent : Colors.white,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        notifier.toggleFavorite(track);
                      },
                      icon: Icon(
                        isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('now_playing_seek_backward'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerSeekBackward,
                      color: Colors.white,
                      onPressed: () => notifier.seekBackward(),
                      icon: const Icon(Icons.replay_10_rounded),
                    ),
                    TextButton(
                      key: const ValueKey<String>('now_playing_speed_btn'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          _showSpeedSheet(context, ref, controls.speed),
                      child: Text(
                        l10n.playerSpeedValue(
                          controls.speed.toStringAsFixed(
                            controls.speed % 1 == 0 ? 1 : 2,
                          ),
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('now_playing_seek_forward'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerSeekForward,
                      color: Colors.white,
                      onPressed: () => notifier.seekForward(),
                      icon: const Icon(Icons.forward_10_rounded),
                    ),
                    IconButton(
                      key: const ValueKey<String>('now_playing_lyrics_btn'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerLyrics,
                      color: Colors.white,
                      onPressed: () => context.push(AppRoutes.lyrics),
                      icon: const Icon(Icons.lyrics_rounded),
                    ),
                    IconButton(
                      key: const ValueKey<String>('now_playing_eq_btn'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerEqualizer,
                      color: Colors.white,
                      onPressed: () => context.push(AppRoutes.equalizer),
                      icon: const Icon(Icons.equalizer_rounded),
                    ),
                    IconButton(
                      key: const ValueKey<String>(
                        'now_playing_sleep_timer_btn',
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playerSleepTimer,
                      color: (sleepState?.isActive ?? false)
                          ? tokens.playAccent
                          : Colors.white,
                      onPressed: () => _showSleepTimerSheet(context, ref),
                      icon: Icon(
                        (sleepState?.isActive ?? false)
                            ? Icons.bedtime_rounded
                            : Icons.bedtime_outlined,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>(
                        'now_playing_add_playlist_btn',
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.playlistAddToTitle,
                      color: Colors.white,
                      onPressed: () =>
                          showAddToPlaylistSheet(context, ref, <Track>[track]),
                      icon: const Icon(Icons.playlist_add_rounded),
                    ),
                    if (showQueueButton)
                      IconButton(
                        key: const ValueKey<String>('now_playing_queue_btn'),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        tooltip: l10n.playerQueue,
                        color: Colors.white,
                        onPressed: () => context.push(AppRoutes.queue),
                        icon: const Icon(Icons.queue_music_rounded),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSpeedSheet(
    BuildContext context,
    WidgetRef ref,
    double currentSpeed,
  ) {
    final l10n = AppLocalizations.of(context)!;
    return showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.playerSpeed,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.supportedPlaybackSpeeds.map((
                    double value,
                  ) {
                    final selected = (currentSpeed - value).abs() < 0.01;
                    return ChoiceChip(
                      label: Text('${value}x'),
                      selected: selected,
                      onSelected: (_) {
                        ref
                            .read(playerNotifierProvider.notifier)
                            .setSpeed(value);
                        Navigator.of(ctx).pop();
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showSleepTimerSheet(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext ctx) {
        final sleepState =
            ref.watch(sleepTimerProvider).asData?.value ??
            const SleepTimerState();
        final notifier = ref.read(playerNotifierProvider.notifier);
        const presets = <int>[15, 30, 45, 60];

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.playerSleepTimer,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                if (sleepState.isActive) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    l10n.playerSleepActiveLabel,
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final int minutes in presets)
                      ActionChip(
                        key: ValueKey<String>('sleep_timer_${minutes}m'),
                        label: Text(l10n.playerSleepTimerMinutes(minutes)),
                        onPressed: () {
                          notifier.startSleepTimer(Duration(minutes: minutes));
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ActionChip(
                      key: const ValueKey<String>('sleep_timer_end_of_track'),
                      label: Text(l10n.playerSleepEndOfTrack),
                      onPressed: () {
                        notifier.setStopAfterCurrentTrack(true);
                        Navigator.of(ctx).pop();
                      },
                    ),
                    if (sleepState.isActive)
                      ActionChip(
                        key: const ValueKey<String>('sleep_timer_cancel'),
                        label: Text(l10n.playerSleepTimerOff),
                        onPressed: () {
                          notifier.cancelSleepTimer();
                          Navigator.of(ctx).pop();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NowPlayingVisualizerSection extends ConsumerWidget {
  const _NowPlayingVisualizerSection({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viz = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => (
          playing: s.playing,
          position: s.position,
          speed: s.speed,
          audioSessionId: s.audioSessionId,
        ),
      ),
    );
    return AudioVisualizer(
      playing: viz.playing,
      position: viz.position,
      speed: viz.speed,
      audioSessionId: viz.audioSessionId,
      accentColor: accentColor,
    );
  }
}

class _NowPlayingProgressSection extends ConsumerWidget {
  const _NowPlayingProgressSection({
    required this.trackDuration,
    required this.accentColor,
    required this.onSeek,
  });

  final Duration trackDuration;
  final Color accentColor;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final timing = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => (
          position: s.position,
          duration: s.duration,
          bufferedPosition: s.bufferedPosition,
        ),
      ),
    );
    return ProgressBar(
      progress: timing.position,
      total: timing.duration > Duration.zero ? timing.duration : trackDuration,
      buffered: timing.bufferedPosition,
      onSeek: onSeek,
      barHeight: 5,
      thumbRadius: 8,
      baseBarColor: Colors.white.withValues(alpha: 0.24),
      bufferedBarColor: Colors.white.withValues(alpha: 0.42),
      progressBarColor: Colors.white,
      thumbColor: Colors.white,
      thumbGlowColor: accentColor.withValues(alpha: 0.35),
      timeLabelLocation: TimeLabelLocation.below,
      timeLabelPadding: 8,
      timeLabelTextStyle: theme.textTheme.bodySmall?.copyWith(
        color: Colors.white.withValues(alpha: 0.85),
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    );
  }
}

class _PlaybackStatusBanner extends StatelessWidget {
  const _PlaybackStatusBanner({
    required this.failure,
    required this.isReconnecting,
    required this.reconnectAttempt,
    required this.onRetry,
  });

  final AppFailure? failure;
  final bool isReconnecting;
  final int reconnectAttempt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final message = isReconnecting
        ? l10n.playerReconnecting(reconnectAttempt)
        : (failure?.message ?? '');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isReconnecting
            ? Colors.white.withValues(alpha: 0.14)
            : scheme.errorContainer.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isReconnecting ? Icons.sync_rounded : Icons.error_outline_rounded,
            color: isReconnecting ? Colors.white : scheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isReconnecting ? Colors.white : scheme.onErrorContainer,
              ),
            ),
          ),
          if (!isReconnecting)
            TextButton(
              key: const ValueKey<String>('now_playing_retry_btn'),
              onPressed: onRetry,
              child: Text(
                l10n.errorRetry,
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmbeddedQueuePane extends ConsumerStatefulWidget {
  const _EmbeddedQueuePane({required this.track, required this.palette});

  final Track track;
  final ArtworkGradientColors palette;

  @override
  ConsumerState<_EmbeddedQueuePane> createState() => _EmbeddedQueuePaneState();
}

class _EmbeddedQueuePaneState extends ConsumerState<_EmbeddedQueuePane> {
  bool _showLyrics = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final notifier = ref.read(playerNotifierProvider.notifier);
    final queueState = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) =>
            (queue: s.queue, currentIndex: s.currentIndex),
      ),
    );
    final track = widget.track;

    return Column(
      key: const ValueKey<String>('now_playing_embedded_queue'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: SegmentedButton<bool>(
                  key: const ValueKey<String>('now_playing_pane_toggle'),
                  segments: <ButtonSegment<bool>>[
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(l10n.playerQueue),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(l10n.playerLyrics),
                    ),
                  ],
                  selected: <bool>{_showLyrics},
                  onSelectionChanged: (Set<bool> value) {
                    setState(() => _showLyrics = value.first);
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: _showLyrics ? l10n.playerLyrics : l10n.screenQueue,
                color: Colors.white,
                onPressed: () => context.push(
                  _showLyrics ? AppRoutes.lyrics : AppRoutes.queue,
                ),
                icon: const Icon(Icons.open_in_full_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: _showLyrics
              ? OrbituneLyricsBody(
                  track: track,
                  fgColor: Colors.white,
                  mutedColor: Colors.white.withValues(alpha: 0.65),
                  accentColor: widget.palette.accentColor,
                )
              : ListView.builder(
                  itemExtent: 68,
                  itemCount: queueState.queue.length,
                  itemBuilder: (BuildContext context, int index) {
                    final item = queueState.queue[index];
                    final isCurrent = index == queueState.currentIndex;
                    return ListTile(
                      leading: ArtworkImage(
                        artworkUrl: item.artworkUrl,
                        localPath: item.localPath,
                        size: 44,
                        borderRadius: 10,
                      ),
                      title: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: isCurrent
                              ? OrbituneDesignTokens.of(context).playAccent
                              : Colors.white,
                        ),
                      ),
                      subtitle: Text(
                        item.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      onTap: () => notifier.skipToIndex(index),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
