import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/details/presentation/details_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/playlists/domain/playlist_models.dart';
import 'package:orbitune/features/playlists/presentation/playlist_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Screen `#10` — Playlist Details supporting YouTube Music playlists, smart
/// playlists, and full local playlist management (rename, description, custom
/// artwork, reorder, remove, duplicate, offline filter, M3U8/JSON export,
/// delete).
class PlaylistDetailsScreen extends ConsumerStatefulWidget {
  /// Creates a [PlaylistDetailsScreen].
  const PlaylistDetailsScreen({required this.playlistId, super.key});

  /// Local or YouTube Music playlist ID.
  final String playlistId;

  @override
  ConsumerState<PlaylistDetailsScreen> createState() =>
      _PlaylistDetailsScreenState();
}

class _PlaylistDetailsScreenState extends ConsumerState<PlaylistDetailsScreen> {
  bool _offlineOnly = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asyncPlaylist = ref.watch(playlistDetailsProvider(widget.playlistId));
    final localSummary = ref
        .watch(playlistLocalSummaryProvider(widget.playlistId))
        .asData
        ?.value;
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return Scaffold(
      key: const ValueKey<String>('playlist_details_screen'),
      appBar: AppBar(
        title: Text(l10n.screenPlaylistDetails),
        actions: <Widget>[
          if (localSummary != null)
            PopupMenuButton<String>(
              key: const ValueKey<String>('playlist_details_menu'),
              onSelected: (String action) =>
                  _handleLocalAction(context, action, localSummary, l10n),
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                if (!localSummary.isSmart)
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Text(l10n.playlistEditAction),
                  ),
                if (!localSummary.isSmart)
                  PopupMenuItem<String>(
                    value: 'artwork',
                    child: Text(l10n.playlistChangeArtworkAction),
                  ),
                PopupMenuItem<String>(
                  value: 'dup',
                  child: Text(l10n.playlistDuplicateAction),
                ),
                PopupMenuItem<String>(
                  value: 'export_m3u',
                  child: Text(l10n.playlistExportM3u8Action),
                ),
                PopupMenuItem<String>(
                  value: 'export_json',
                  child: Text(l10n.playlistExportJsonAction),
                ),
                PopupMenuItem<String>(
                  value: 'delete',
                  child: Text(l10n.playlistDeleteAction),
                ),
              ],
            ),
        ],
      ),
      body: asyncPlaylist.when(
        loading: () => ListView.builder(
          itemCount: 6,
          itemBuilder: (_, _) => const OrbituneShimmerTile(),
        ),
        error: (Object error, _) => OrbituneErrorState(
          failure: error is AppFailure
              ? error
              : UnexpectedFailure(error.toString()),
          actionLabel: l10n.errorRetry,
          onRetry: () =>
              ref.invalidate(playlistDetailsProvider(widget.playlistId)),
        ),
        data: (Result<YtmPlaylistDetails> res) => switch (res) {
          FailureResult<YtmPlaylistDetails>(:final failure) =>
            OrbituneErrorState(
              failure: failure,
              actionLabel: l10n.errorRetry,
              onRetry: () =>
                  ref.invalidate(playlistDetailsProvider(widget.playlistId)),
            ),
          Success<YtmPlaylistDetails>(value: final playlist) =>
            _PlaylistDetailsBody(
              playlist: playlist,
              localSummary: localSummary,
              dataSaver: dataSaver,
              offlineOnly: _offlineOnly,
              onOfflineOnlyChanged: (bool value) =>
                  setState(() => _offlineOnly = value),
            ),
        },
      ),
    );
  }

  Future<void> _handleLocalAction(
    BuildContext context,
    String action,
    PlaylistSummary summary,
    AppLocalizations l10n,
  ) async {
    final repo = ref.read(playlistRepositoryProvider);
    switch (action) {
      case 'edit':
        await _showEditPlaylistDialog(context, summary, l10n);
      case 'artwork':
        final picked = await FilePicker.pickFile(type: FileType.image);
        if (picked != null && picked.path != null && picked.path!.isNotEmpty) {
          await repo.setCustomArtwork(
            playlistId: summary.id,
            sourceImagePath: picked.path!,
          );
          _refreshPlaylist(summary.id);
        }
      case 'dup':
        final res = await repo.duplicatePlaylist(summary.id);
        ref.invalidate(playlistsProvider);
        if (!context.mounted) return;
        if (res case Success<PlaylistSummary>(value: final copy)) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(l10n.playlistDuplicatedFeedback(copy.name)),
              ),
            );
        }
      case 'export_m3u':
        final res = await repo.exportPlaylistM3u8(summary.id);
        if (res case Success<String>(value: final m3u8)) {
          await SharePlus.instance.share(
            ShareParams(text: m3u8, subject: '${summary.name}.m3u8'),
          );
        }
      case 'export_json':
        final res = await repo.exportPlaylistJson(summary.id);
        if (res case Success<String>(value: final json)) {
          await SharePlus.instance.share(
            ShareParams(text: json, subject: '${summary.name}.json'),
          );
        }
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            title: Text(l10n.playlistDeleteAction),
            content: Text(l10n.playlistDeleteConfirmBody(summary.name)),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.dialogCancel),
              ),
              FilledButton(
                key: const ValueKey<String>('playlist_delete_confirm_btn'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.dialogConfirm),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await repo.deletePlaylist(summary.id);
          ref.invalidate(playlistsProvider);
          ref.invalidate(playlistCollectionsProvider);
          if (context.mounted) {
            context.pop();
          }
        }
    }
  }

  Future<void> _showEditPlaylistDialog(
    BuildContext context,
    PlaylistSummary summary,
    AppLocalizations l10n,
  ) async {
    final result = await showDialog<({String name, String desc, String tag})>(
      context: context,
      builder: (_) => _EditPlaylistDialog(summary: summary, l10n: l10n),
    );
    if (result == null || result.name.isEmpty) return;
    await ref
        .read(playlistRepositoryProvider)
        .updatePlaylist(
          playlistId: summary.id,
          name: result.name,
          description: result.desc,
          collectionTag: result.tag,
          clearCollectionTag: result.tag.isEmpty,
        );
    _refreshPlaylist(summary.id);
  }

  void _refreshPlaylist(String playlistId) {
    ref.invalidate(playlistDetailsProvider(playlistId));
    ref.invalidate(playlistLocalSummaryProvider(playlistId));
    ref.invalidate(playlistsProvider);
    ref.invalidate(playlistCollectionsProvider);
  }
}

class _PlaylistDetailsBody extends ConsumerWidget {
  const _PlaylistDetailsBody({
    required this.playlist,
    required this.localSummary,
    required this.dataSaver,
    required this.offlineOnly,
    required this.onOfflineOnlyChanged,
  });

  final YtmPlaylistDetails playlist;
  final PlaylistSummary? localSummary;
  final bool dataSaver;
  final bool offlineOnly;
  final ValueChanged<bool> onOfflineOnlyChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isFav =
        ref
            .watch(
              entityFavoriteProvider((
                entityType: 'playlist',
                entityId: playlist.id,
              )),
            )
            .asData
            ?.value ??
        localSummary?.isFavorite ??
        false;
    final allTracks = playlist.tracks;
    final tracks = offlineOnly
        ? allTracks
              .where(
                (Track t) =>
                    t.sourceType == TrackSourceType.local ||
                    t.sourceType == TrackSourceType.download,
              )
              .toList(growable: false)
        : allTracks;
    final canReorder =
        localSummary != null && !localSummary!.isSmart && !offlineOnly;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32, top: 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                child: Column(
                  children: <Widget>[
                    ArtworkImage(
                      artworkUrl: playlist.artworkUrl,
                      size: 192,
                      borderRadius: 18,
                      dataSaver: dataSaver,
                      iconSize: 68,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      playlist.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        Chip(label: Text(playlist.authorName)),
                        Chip(
                          label: Text(l10n.detailsTracksCount(tracks.length)),
                        ),
                        if (localSummary?.collectionTag != null &&
                            localSummary!.collectionTag!.isNotEmpty)
                          Chip(
                            avatar: const Icon(
                              Icons.label_outline_rounded,
                              size: 16,
                            ),
                            label: Text(localSummary!.collectionTag!),
                          ),
                        if (allTracks.any(
                          (Track t) =>
                              t.sourceType == TrackSourceType.local ||
                              t.sourceType == TrackSourceType.download,
                        ))
                          FilterChip(
                            key: const ValueKey<String>(
                              'playlist_offline_only_chip',
                            ),
                            label: Text(l10n.playlistOfflineOnlyFilter),
                            selected: offlineOnly,
                            onSelected: onOfflineOnlyChanged,
                          ),
                      ],
                    ),
                    if (playlist.description != null &&
                        playlist.description!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        playlist.description!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: <Widget>[
                        if (tracks.isNotEmpty)
                          FilledButton.icon(
                            key: const ValueKey<String>(
                              'playlist_play_all_btn',
                            ),
                            onPressed: () =>
                                YtmItemActions.playQueueWithFeedback(
                                  context,
                                  ref,
                                  tracks,
                                ),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(l10n.detailsPlayAll),
                          ),
                        if (tracks.length > 1)
                          FilledButton.tonalIcon(
                            onPressed: () {
                              final shuffled = List<Track>.of(tracks)
                                ..shuffle();
                              YtmItemActions.playQueueWithFeedback(
                                context,
                                ref,
                                shuffled,
                              );
                            },
                            icon: const Icon(Icons.shuffle_rounded),
                            label: Text(l10n.detailsShufflePlay),
                          ),
                        IconButton.filledTonal(
                          key: const ValueKey<String>('playlist_favorite_btn'),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: l10n.playerFavorite,
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            if (localSummary != null) {
                              await ref
                                  .read(playlistRepositoryProvider)
                                  .toggleFavoritePlaylist(localSummary!);
                              ref.invalidate(
                                playlistLocalSummaryProvider(playlist.id),
                              );
                              ref.invalidate(
                                entityFavoriteProvider((
                                  entityType: 'playlist',
                                  entityId: playlist.id,
                                )),
                              );
                              ref.invalidate(playlistsProvider);
                            } else {
                              await toggleEntityFavorite(
                                ref,
                                entityType: 'playlist',
                                entityId: playlist.id,
                                title: playlist.title,
                                subtitle: playlist.authorName,
                                artworkUrl: playlist.artworkUrl,
                              );
                            }
                          },
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFav ? scheme.error : null,
                          ),
                        ),
                        if (tracks.isNotEmpty)
                          IconButton.filledTonal(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            tooltip: l10n.detailsQueueAll,
                            onPressed: () async {
                              final notifier = ref.read(
                                playerNotifierProvider.notifier,
                              );
                              for (final track in tracks) {
                                await notifier.addToQueue(track);
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l10n.detailsAddedToQueue(
                                          playlist.title,
                                        ),
                                      ),
                                    ),
                                  );
                              }
                            },
                            icon: const Icon(Icons.add_to_queue_rounded),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              if (tracks.isEmpty)
                OrbituneEmptyState(
                  title: playlist.title,
                  subtitle: l10n.detailsDescriptionEmpty,
                )
              else if (canReorder)
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: tracks.length,
                  onReorderItem: (int oldIndex, int newIndex) async {
                    HapticFeedback.selectionClick();
                    await ref
                        .read(playlistRepositoryProvider)
                        .reorderPlaylistTracks(
                          playlistId: playlist.id,
                          oldIndex: oldIndex,
                          newIndex: newIndex,
                        );
                    ref.invalidate(playlistDetailsProvider(playlist.id));
                    ref.invalidate(playlistsProvider);
                  },
                  itemBuilder: (BuildContext context, int index) {
                    final track = tracks[index];
                    return ListTile(
                      key: ValueKey<String>('pl_track_${track.id}'),
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          ReorderableDragStartListener(
                            index: index,
                            child: const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: Icon(Icons.drag_handle_rounded),
                            ),
                          ),
                          ArtworkImage(
                            artworkUrl: track.artworkUrl ?? playlist.artworkUrl,
                            localPath: track.localPath,
                            size: 48,
                            borderRadius: 10,
                            dataSaver: dataSaver,
                          ),
                        ],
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
                          IconButton(
                            key: ValueKey<String>('pl_remove_${track.id}'),
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            tooltip: l10n.playlistRemoveTrackAction,
                            icon: const Icon(
                              Icons.remove_circle_outline_rounded,
                            ),
                            onPressed: () async {
                              await ref
                                  .read(playlistRepositoryProvider)
                                  .removeTrackFromPlaylist(
                                    playlistId: playlist.id,
                                    trackId: track.id,
                                  );
                              ref.invalidate(
                                playlistDetailsProvider(playlist.id),
                              );
                              ref.invalidate(playlistsProvider);
                            },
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
                )
              else
                ...List<Widget>.generate(tracks.length, (int index) {
                  final track = tracks[index];
                  final item = YtmDiscoveryItem(
                    id: track.id,
                    kind: YtmItemKind.song,
                    title: track.title,
                    subtitle: track.artist,
                    artworkUrl: track.artworkUrl ?? playlist.artworkUrl,
                    durationMs: track.durationMs,
                    artistId: track.artistId,
                    albumId: track.albumId,
                    albumName: track.album,
                  );
                  return YtmMediaTile(
                    item: item,
                    leadingIndex: index + 1,
                    dataSaver: dataSaver,
                    onTap: () => YtmItemActions.playQueueWithFeedback(
                      context,
                      ref,
                      tracks,
                      initialIndex: index,
                    ),
                    onMorePressed: () => YtmItemActions.showTrackContextSheet(
                      context,
                      ref,
                      track,
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditPlaylistDialog extends StatefulWidget {
  const _EditPlaylistDialog({required this.summary, required this.l10n});

  final PlaylistSummary summary;
  final AppLocalizations l10n;

  @override
  State<_EditPlaylistDialog> createState() => _EditPlaylistDialogState();
}

class _EditPlaylistDialogState extends State<_EditPlaylistDialog> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.summary.name,
  );
  late final TextEditingController _descController = TextEditingController(
    text: widget.summary.description ?? '',
  );
  late final TextEditingController _collectionController =
      TextEditingController(text: widget.summary.collectionTag ?? '');

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _collectionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.playlistEditAction),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              key: const ValueKey<String>('edit_playlist_name_input'),
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.queuePlaylistNameHint,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey<String>('edit_playlist_desc_input'),
              controller: _descController,
              decoration: InputDecoration(
                labelText: l10n.playlistDescriptionHint,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey<String>('edit_playlist_collection_input'),
              controller: _collectionController,
              decoration: InputDecoration(
                labelText: l10n.playlistCollectionHint,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('edit_playlist_confirm_btn'),
          onPressed: () => Navigator.of(context).pop((
            name: _nameController.text.trim(),
            desc: _descController.text.trim(),
            tag: _collectionController.text.trim(),
          )),
          child: Text(l10n.dialogConfirm),
        ),
      ],
    );
  }
}
