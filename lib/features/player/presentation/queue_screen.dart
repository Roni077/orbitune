import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#12` — Interactive playback queue supporting drag-to-reorder,
/// play-next promotion, removal, shuffle, clear confirmation, and saving the
/// active queue as a persistent SQLite playlist.
class QueueScreen extends ConsumerWidget {
  /// Creates a [QueueScreen].
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final snapshot = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => (
          queue: s.queue,
          currentIndex: s.currentIndex,
          currentTrack: s.currentTrack,
          playing: s.playing,
          shuffleEnabled: s.shuffleEnabled,
        ),
      ),
    );
    final notifier = ref.read(playerNotifierProvider.notifier);
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return Scaffold(
      key: const ValueKey<String>('queue_screen'),
      appBar: AppBar(
        title: Text(l10n.screenQueue),
        actions: <Widget>[
          if (snapshot.queue.isNotEmpty) ...<Widget>[
            IconButton(
              key: const ValueKey<String>('queue_shuffle_btn'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: l10n.playerShuffle,
              color: snapshot.shuffleEnabled ? tokens.playAccent : null,
              onPressed: () {
                HapticFeedback.lightImpact();
                notifier.toggleShuffle();
              },
              icon: const Icon(Icons.shuffle_rounded),
            ),
            IconButton(
              key: const ValueKey<String>('queue_save_playlist_btn'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: l10n.queueSaveAsPlaylist,
              onPressed: () => _showSavePlaylistDialog(context, ref),
              icon: const Icon(Icons.playlist_add_rounded),
            ),
            IconButton(
              key: const ValueKey<String>('queue_clear_btn'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: l10n.queueClear,
              onPressed: () => _confirmClearQueue(context, ref),
              icon: const Icon(Icons.clear_all_rounded),
            ),
          ],
        ],
      ),
      body: snapshot.queue.isEmpty
          ? OrbituneEmptyState(
              title: l10n.queueEmptyTitle,
              subtitle: l10n.queueEmptySubtitle,
              actionLabel: l10n.navHome,
              onAction: () => context.go(AppRoutes.home),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: OrbituneBreakpoints.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (snapshot.currentTrack case final Track current)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          tokens.pagePadding,
                          12,
                          tokens.pagePadding,
                          8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.queueNowPlaying,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Material(
                              color: scheme.primaryContainer.withValues(
                                alpha: 0.35,
                              ),
                              borderRadius: BorderRadius.circular(
                                tokens.cardRadius,
                              ),
                              child: ListTile(
                                leading: ArtworkImage(
                                  artworkUrl: current.artworkUrl,
                                  localPath: current.localPath,
                                  size: 48,
                                  borderRadius: tokens.artworkRadius,
                                  dataSaver: dataSaver,
                                ),
                                title: Text(
                                  current.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  current.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Icon(
                                  snapshot.playing
                                      ? Icons.graphic_eq_rounded
                                      : Icons.pause_circle_outline_rounded,
                                  color: tokens.playAccent,
                                ),
                                onTap: () => context.push(AppRoutes.nowPlaying),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l10n.queueUpNext,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: ReorderableListView.builder(
                        key: const ValueKey<String>('queue_list'),
                        padding: EdgeInsets.only(bottom: tokens.pagePadding),
                        itemCount: snapshot.queue.length,
                        onReorderItem: (int oldIndex, int newIndex) {
                          HapticFeedback.selectionClick();
                          notifier.reorderQueue(oldIndex, newIndex);
                        },
                        itemBuilder: (BuildContext context, int index) {
                          final item = snapshot.queue[index];
                          final isCurrent = index == snapshot.currentIndex;
                          return ListTile(
                            key: ValueKey<String>(
                              'queue_item_${index}_${item.id}',
                            ),
                            leading: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                ReorderableDragStartListener(
                                  index: index,
                                  child: const Padding(
                                    padding: EdgeInsets.all(8),
                                    child: Icon(Icons.drag_handle_rounded),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                ArtworkImage(
                                  artworkUrl: item.artworkUrl,
                                  localPath: item.localPath,
                                  size: 44,
                                  borderRadius: 10,
                                  dataSaver: dataSaver,
                                ),
                              ],
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: isCurrent ? tokens.playAccent : null,
                              ),
                            ),
                            subtitle: Text(
                              item.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: PopupMenuButton<String>(
                              key: ValueKey<String>('queue_item_menu_$index'),
                              onSelected: (String action) {
                                switch (action) {
                                  case 'play_next':
                                    final target = index < snapshot.currentIndex
                                        ? snapshot.currentIndex
                                        : (snapshot.currentIndex + 1).clamp(
                                            0,
                                            snapshot.queue.length - 1,
                                          );
                                    notifier.reorderQueue(index, target);
                                  case 'remove':
                                    notifier.removeFromQueue(index);
                                }
                              },
                              itemBuilder: (BuildContext ctx) =>
                                  <PopupMenuEntry<String>>[
                                    if (!isCurrent)
                                      PopupMenuItem<String>(
                                        value: 'play_next',
                                        child: Text(l10n.queuePlayNextAction),
                                      ),
                                    PopupMenuItem<String>(
                                      value: 'remove',
                                      child: Text(l10n.queueRemoveAction),
                                    ),
                                  ],
                            ),
                            onTap: () => notifier.skipToIndex(index),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _confirmClearQueue(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.queueClearConfirmTitle),
        content: Text(l10n.queueClearConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          FilledButton(
            key: const ValueKey<String>('dialog_confirm_btn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.dialogConfirm),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      HapticFeedback.mediumImpact();
      await ref.read(playerNotifierProvider.notifier).clearQueue();
    }
  }

  Future<void> _showSavePlaylistDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _SaveQueueAsPlaylistDialog(l10n: l10n),
    );

    if (name == null || name.trim().isEmpty || !context.mounted) {
      return;
    }

    final result = await ref
        .read(playerNotifierProvider.notifier)
        .saveQueueAsPlaylist(name);
    if (!context.mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case Success<String>():
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.queueSavedPlaylist(name.trim()))),
        );
      case FailureResult<String>(:final failure):
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }
}

class _SaveQueueAsPlaylistDialog extends StatefulWidget {
  const _SaveQueueAsPlaylistDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_SaveQueueAsPlaylistDialog> createState() =>
      _SaveQueueAsPlaylistDialogState();
}

class _SaveQueueAsPlaylistDialogState
    extends State<_SaveQueueAsPlaylistDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.l10n.queueSaveAsPlaylist),
      content: TextField(
        key: const ValueKey<String>('queue_playlist_name_field'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: widget.l10n.queuePlaylistNameHint,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.l10n.dialogCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('dialog_confirm_btn'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(widget.l10n.dialogConfirm),
        ),
      ],
    );
  }
}
