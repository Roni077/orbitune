import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_providers.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Persistent docked mini-player rendered above the bottom navigation bar or
/// at the bottom of wide content panes when a track is loaded.
class OrbituneMiniPlayer extends ConsumerWidget {
  /// Creates an [OrbituneMiniPlayer].
  const OrbituneMiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<EqualizerState>>(
      equalizerControllerProvider,
      (_, _) {},
    );

    // Scope structural watch so high-frequency position ticks only rebuild
    // [_MiniPlayerProgressBar].
    final header = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => (
          track: s.currentTrack,
          playing: s.playing,
          isBuffering: s.isBuffering,
          isReconnecting: s.isReconnecting,
          reconnectAttempt: s.reconnectAttempt,
          hasPrevious: s.hasPrevious,
          hasNext: s.hasNext,
          hasFailure: s.activeFailure != null,
          liveStreamTitle: s.liveStreamTitle,
        ),
      ),
    );
    final track = header.track;
    final animDuration = OrbituneDurations.resolve(
      context,
      OrbituneDurations.miniPlayer,
    );

    if (track == null) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return AnimatedSize(
      duration: animDuration,
      curve: Curves.easeOutCubic,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: GestureDetector(
          key: const ValueKey<String>('mini_player_container'),
          onTap: () {
            HapticFeedback.lightImpact();
            context.push(AppRoutes.nowPlaying);
          },
          onVerticalDragEnd: (DragEndDetails details) {
            if ((details.primaryVelocity ?? 0) < -250) {
              HapticFeedback.lightImpact();
              context.push(AppRoutes.nowPlaying);
            }
          },
          onHorizontalDragEnd: (DragEndDetails details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity < -250) {
              HapticFeedback.lightImpact();
              ref.read(playerNotifierProvider.notifier).skipNext();
            } else if (velocity > 250) {
              HapticFeedback.lightImpact();
              ref.read(playerNotifierProvider.notifier).skipPrevious();
            }
          },
          child: Material(
            color: scheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tokens.miniPlayerRadius),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const _MiniPlayerProgressBar(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    children: <Widget>[
                      ArtworkImage(
                        artworkUrl: track.artworkUrl,
                        localPath: track.localPath,
                        size: 46,
                        borderRadius: tokens.artworkRadius,
                        dataSaver: dataSaver,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              header.isReconnecting
                                  ? l10n.playerReconnecting(
                                      header.reconnectAttempt,
                                    )
                                  : (header.isBuffering
                                        ? l10n.playerBuffering
                                        : (header.hasFailure
                                              ? l10n.errorRetry
                                              : ((track.isLiveStream &&
                                                        header
                                                                .liveStreamTitle !=
                                                            null &&
                                                        header
                                                            .liveStreamTitle!
                                                            .isNotEmpty)
                                                    ? header.liveStreamTitle!
                                                    : track.artist))),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: header.hasFailure
                                    ? scheme.error
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        key: const ValueKey<String>('mini_player_previous'),
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 44,
                        ),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        tooltip: l10n.playerPrevious,
                        onPressed: header.hasPrevious
                            ? () {
                                HapticFeedback.lightImpact();
                                ref
                                    .read(playerNotifierProvider.notifier)
                                    .skipPrevious();
                              }
                            : null,
                        icon: const Icon(Icons.skip_previous_rounded, size: 24),
                      ),
                      IconButton(
                        key: const ValueKey<String>('mini_player_play_pause'),
                        constraints: const BoxConstraints(
                          minWidth: 42,
                          minHeight: 44,
                        ),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        tooltip: header.playing
                            ? l10n.playerPause
                            : l10n.playerPlay,
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          if (header.hasFailure) {
                            ref
                                .read(playerNotifierProvider.notifier)
                                .retryPlayback();
                          } else {
                            ref
                                .read(playerNotifierProvider.notifier)
                                .togglePlayPause();
                          }
                        },
                        icon: header.isBuffering
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: scheme.primary,
                                ),
                              )
                            : Icon(
                                header.playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 28,
                              ),
                      ),
                      IconButton(
                        key: const ValueKey<String>('mini_player_next'),
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 44,
                        ),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        tooltip: l10n.playerNext,
                        onPressed: header.hasNext
                            ? () {
                                HapticFeedback.lightImpact();
                                ref
                                    .read(playerNotifierProvider.notifier)
                                    .skipNext();
                              }
                            : null,
                        icon: const Icon(Icons.skip_next_rounded, size: 24),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniPlayerProgressBar extends ConsumerWidget {
  const _MiniPlayerProgressBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final timing = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => (
          position: s.position,
          duration: s.duration,
          isBuffering: s.isBuffering,
        ),
      ),
    );
    final totalMs = timing.duration.inMilliseconds;
    final posMs = timing.position.inMilliseconds;
    final progress = totalMs > 0 ? (posMs / totalMs).clamp(0.0, 1.0) : 0.0;

    return LinearProgressIndicator(
      value: timing.isBuffering ? null : progress,
      minHeight: 2.5,
      backgroundColor: scheme.surfaceContainerHigh,
      color: tokens.playAccent,
    );
  }
}
