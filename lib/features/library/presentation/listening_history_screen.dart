import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/home/presentation/home_providers.dart';
import 'package:orbitune/features/library/domain/library_models.dart';
import 'package:orbitune/features/library/presentation/library_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

enum _HistoryViewMode { timeline, mostPlayed }

/// Screen `#16` — Listening History & Most Played ranking (`FEAT-09-05`,
/// `FEAT-09-07..09`, `FEAT-16-13`).
class ListeningHistoryScreen extends ConsumerStatefulWidget {
  /// Creates a [ListeningHistoryScreen].
  const ListeningHistoryScreen({super.key});

  @override
  ConsumerState<ListeningHistoryScreen> createState() =>
      _ListeningHistoryScreenState();
}

class _ListeningHistoryScreenState
    extends ConsumerState<ListeningHistoryScreen> {
  _HistoryViewMode _mode = _HistoryViewMode.timeline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = OrbituneDesignTokens.of(context);
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return Scaffold(
      key: const ValueKey<String>('listening_history_screen'),
      appBar: AppBar(
        title: Text(l10n.drawerHistory),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('history_clear_btn'),
            tooltip: l10n.settingsClearPlaybackHistory,
            onPressed: () => _confirmClearHistory(context, l10n),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              12,
              tokens.pagePadding,
              8,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: SegmentedButton<_HistoryViewMode>(
                  key: const ValueKey<String>('history_mode_segment'),
                  segments: <ButtonSegment<_HistoryViewMode>>[
                    ButtonSegment<_HistoryViewMode>(
                      value: _HistoryViewMode.timeline,
                      icon: const Icon(Icons.history_rounded),
                      label: Text(l10n.historyTabTimeline),
                    ),
                    ButtonSegment<_HistoryViewMode>(
                      value: _HistoryViewMode.mostPlayed,
                      icon: const Icon(Icons.trending_up_rounded),
                      label: Text(l10n.historyTabMostPlayed),
                    ),
                  ],
                  selected: <_HistoryViewMode>{_mode},
                  onSelectionChanged: (Set<_HistoryViewMode> next) {
                    if (next.isNotEmpty) {
                      setState(() => _mode = next.first);
                    }
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: _mode == _HistoryViewMode.timeline
                ? _HistoryTimelineView(dataSaver: dataSaver)
                : _MostPlayedView(dataSaver: dataSaver),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearHistory(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.dialogClearPlaybackTitle),
        content: Text(l10n.dialogClearPlaybackBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('history_clear_confirm_btn'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.dialogConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final res = await ref
        .read(libraryRepositoryProvider)
        .clearListeningHistory();
    ref.invalidate(listeningHistoryProvider);
    ref.invalidate(mostPlayedTracksProvider);
    ref.invalidate(libraryTracksProvider);
    ref.invalidate(homeNotifierProvider);
    if (!context.mounted) return;
    final msg = res.fold(
      onSuccess: (_) => l10n.feedbackPlaybackCleared,
      onFailure: (AppFailure f) => f.message,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _HistoryTimelineView extends ConsumerWidget {
  const _HistoryTimelineView({required this.dataSaver});

  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncHistory = ref.watch(listeningHistoryProvider);
    final currentLimit = ref.watch(listeningHistoryLimitProvider);
    final dateFormatter = DateFormat.yMMMd().add_Hm();

    return asyncHistory.when(
      loading: () => ListView.builder(
        itemCount: 6,
        itemBuilder: (_, _) => const OrbituneShimmerTile(),
      ),
      error: (Object err, _) => OrbituneErrorState(
        failure: err is AppFailure ? err : UnexpectedFailure(err.toString()),
        actionLabel: l10n.errorRetry,
        onRetry: () => ref.invalidate(listeningHistoryProvider),
      ),
      data: (Result<List<PlaybackHistoryEntry>> res) => switch (res) {
        FailureResult<List<PlaybackHistoryEntry>>(:final failure) =>
          OrbituneErrorState(
            failure: failure,
            actionLabel: l10n.errorRetry,
            onRetry: () => ref.invalidate(listeningHistoryProvider),
          ),
        Success<List<PlaybackHistoryEntry>>(value: final entries) =>
          entries.isEmpty
              ? OrbituneEmptyState(
                  title: l10n.historyEmptyTitle,
                  subtitle: l10n.historyEmptySubtitle,
                  actionLabel: l10n.homeOpenExplore,
                  onAction: () => context.go(AppRoutes.explore),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: ListView.builder(
                      padding: const EdgeInsets.only(
                        bottom: OrbituneSpacing.xl,
                      ),
                      itemCount:
                          entries.length +
                          (entries.length >= currentLimit ? 1 : 0),
                      itemBuilder: (BuildContext context, int index) {
                        if (index >= entries.length) {
                          return Center(
                            child: TextButton.icon(
                              key: const ValueKey<String>(
                                'history_load_more_btn',
                              ),
                              onPressed: () => ref
                                  .read(listeningHistoryLimitProvider.notifier)
                                  .loadMore(),
                              icon: const Icon(Icons.expand_more_rounded),
                              label: Text(l10n.commonLoadMore),
                            ),
                          );
                        }
                        final entry = entries[index];
                        final track = entry.track;
                        final playedTime = dateFormatter.format(
                          DateTime.fromMillisecondsSinceEpoch(entry.playedAtMs),
                        );

                        return ListTile(
                          key: ValueKey<String>(
                            'history_entry_${entry.historyId}',
                          ),
                          leading: ArtworkImage(
                            artworkUrl: track.artworkUrl,
                            localPath: track.localPath,
                            size: 48,
                            borderRadius: 10,
                            dataSaver: dataSaver,
                          ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${track.artist} · $playedTime',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                tooltip: l10n.historyRemoveEntryTooltip,
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () async {
                                  HapticFeedback.lightImpact();
                                  await ref
                                      .read(libraryRepositoryProvider)
                                      .deleteHistoryEntry(entry.historyId);
                                  ref.invalidate(listeningHistoryProvider);
                                },
                              ),
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                tooltip: l10n.playerSongDetailsAction,
                                icon: const Icon(Icons.more_vert_rounded),
                                onPressed: () =>
                                    YtmItemActions.showTrackContextSheet(
                                      context,
                                      ref,
                                      track,
                                    ),
                              ),
                            ],
                          ),
                          onTap: () => YtmItemActions.playTrackWithFeedback(
                            context,
                            ref,
                            track,
                          ),
                        );
                      },
                    ),
                  ),
                ),
      },
    );
  }
}

class _MostPlayedView extends ConsumerWidget {
  const _MostPlayedView({required this.dataSaver});

  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final asyncTracks = ref.watch(mostPlayedTracksProvider);

    return asyncTracks.when(
      loading: () => ListView.builder(
        itemCount: 6,
        itemBuilder: (_, _) => const OrbituneShimmerTile(),
      ),
      error: (Object err, _) => OrbituneErrorState(
        failure: err is AppFailure ? err : UnexpectedFailure(err.toString()),
        actionLabel: l10n.errorRetry,
        onRetry: () => ref.invalidate(mostPlayedTracksProvider),
      ),
      data: (Result<List<Track>> res) => switch (res) {
        FailureResult<List<Track>>(:final failure) => OrbituneErrorState(
          failure: failure,
          actionLabel: l10n.errorRetry,
          onRetry: () => ref.invalidate(mostPlayedTracksProvider),
        ),
        Success<List<Track>>(value: final tracks) =>
          tracks.isEmpty
              ? OrbituneEmptyState(
                  title: l10n.historyMostPlayedEmptyTitle,
                  subtitle: l10n.historyMostPlayedEmptySubtitle,
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemExtent: 72,
                      itemCount: tracks.length,
                      itemBuilder: (BuildContext context, int index) {
                        final track = tracks[index];
                        return ListTile(
                          key: ValueKey<String>('most_played_${track.id}'),
                          leading: ArtworkImage(
                            artworkUrl: track.artworkUrl,
                            localPath: track.localPath,
                            size: 48,
                            borderRadius: 10,
                            dataSaver: dataSaver,
                          ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Chip(
                                label: Text(
                                  l10n.historyPlayCountLabel(track.playCount),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                icon: const Icon(Icons.more_vert_rounded),
                                onPressed: () =>
                                    YtmItemActions.showTrackContextSheet(
                                      context,
                                      ref,
                                      track,
                                    ),
                              ),
                            ],
                          ),
                          onTap: () => YtmItemActions.playQueueWithFeedback(
                            context,
                            ref,
                            tracks,
                            initialIndex: index,
                          ),
                        );
                      },
                    ),
                  ),
                ),
      },
    );
  }
}
