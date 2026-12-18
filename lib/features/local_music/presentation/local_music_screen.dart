import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/local_music/domain/local_music_models.dart';
import 'package:orbitune/features/local_music/presentation/local_music_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/playlists/domain/playlist_models.dart';
import 'package:orbitune/features/playlists/presentation/playlist_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#15` — Local Music Player with `MediaStore` scanner, `package:path`
/// folder browser, album view, 5 sort modes, recently played local tracks, and
/// favorite local songs (`FEAT-16-01..14`).
class LocalMusicScreen extends ConsumerStatefulWidget {
  /// Creates a [LocalMusicScreen].
  const LocalMusicScreen({super.key});

  @override
  ConsumerState<LocalMusicScreen> createState() => _LocalMusicScreenState();
}

class _LocalMusicScreenState extends ConsumerState<LocalMusicScreen> {
  final TextEditingController _searchController = TextEditingController();
  LocalFolderGroup? _selectedFolder;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final state = ref.watch(localMusicNotifierProvider);
    final sort = ref.watch(localTrackSortProvider);
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        key: const ValueKey<String>('local_music_screen'),
        appBar: AppBar(
          title: Text(l10n.drawerLocalMusic),
          actions: <Widget>[
            IconButton(
              key: const ValueKey<String>('local_scan_folder_btn'),
              tooltip: l10n.localScanFolderAction,
              onPressed: () => _pickAndScanFolder(context, l10n),
              icon: const Icon(Icons.create_new_folder_outlined),
            ),
            IconButton(
              key: const ValueKey<String>('local_rescan_btn'),
              tooltip: l10n.localRescanAction,
              onPressed: state.isScanning
                  ? null
                  : () => ref
                        .read(localMusicNotifierProvider.notifier)
                        .scanDeviceMediaStore(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: <Tab>[
              Tab(
                key: const ValueKey<String>('local_tab_songs'),
                text: l10n.searchFilterSongs,
              ),
              Tab(
                key: const ValueKey<String>('local_tab_folders'),
                text: l10n.localTabFolders,
              ),
              Tab(
                key: const ValueKey<String>('local_tab_albums'),
                text: l10n.searchFilterAlbums,
              ),
              Tab(
                key: const ValueKey<String>('local_tab_recent'),
                text: l10n.localTabRecentAndFav,
              ),
            ],
          ),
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
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          key: const ValueKey<String>('local_search_field'),
                          controller: _searchController,
                          onChanged: (String value) {
                            setState(() {});
                            ref
                                .read(localMusicQueryProvider.notifier)
                                .setQuery(value);
                          },
                          decoration: InputDecoration(
                            hintText: l10n.localSearchHint,
                            prefixIcon: const Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: scheme.surfaceContainerHigh,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            suffixIcon: _searchController.text.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                      ref
                                          .read(
                                            localMusicQueryProvider.notifier,
                                          )
                                          .setQuery('');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<LocalTrackSort>(
                        key: const ValueKey<String>('local_sort_dropdown'),
                        value: sort,
                        borderRadius: BorderRadius.circular(tokens.popupRadius),
                        dropdownColor: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHigh,
                        underline: const SizedBox.shrink(),
                        onChanged: (LocalTrackSort? next) {
                          if (next != null) {
                            ref
                                .read(localTrackSortProvider.notifier)
                                .setSort(next);
                          }
                        },
                        items: <DropdownMenuItem<LocalTrackSort>>[
                          DropdownMenuItem(
                            value: LocalTrackSort.title,
                            child: Text(l10n.localSortTitle),
                          ),
                          DropdownMenuItem(
                            value: LocalTrackSort.artist,
                            child: Text(l10n.localSortArtist),
                          ),
                          DropdownMenuItem(
                            value: LocalTrackSort.album,
                            child: Text(l10n.localSortAlbum),
                          ),
                          DropdownMenuItem(
                            value: LocalTrackSort.duration,
                            child: Text(l10n.localSortDuration),
                          ),
                          DropdownMenuItem(
                            value: LocalTrackSort.dateAdded,
                            child: Text(l10n.localSortDateAdded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (state.failure != null && state.tracks.isEmpty)
              Expanded(
                child: OrbituneErrorState(
                  failure: state.failure!,
                  actionLabel:
                      state.failure is PermissionFailure &&
                          (state.failure as PermissionFailure)
                              .isPermanentlyDenied
                      ? l10n.localOpenSettingsAction
                      : l10n.localGrantAndScanAction,
                  onRetry: () {
                    final f = state.failure;
                    if (f is PermissionFailure && f.isPermanentlyDenied) {
                      ref
                          .read(localMusicNotifierProvider.notifier)
                          .openSystemSettings();
                    } else {
                      ref
                          .read(localMusicNotifierProvider.notifier)
                          .scanDeviceMediaStore();
                    }
                  },
                ),
              )
            else if (state.isScanning && state.tracks.isEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: 6,
                  itemBuilder: (_, _) => const OrbituneShimmerTile(),
                ),
              )
            else
              Expanded(
                child: TabBarView(
                  children: <Widget>[
                    _LocalSongsTab(
                      tracks: state.tracks,
                      dataSaver: dataSaver,
                      onScan: () => ref
                          .read(localMusicNotifierProvider.notifier)
                          .scanDeviceMediaStore(),
                    ),
                    _LocalFoldersTab(
                      folders: state.folders,
                      selectedFolder: _selectedFolder,
                      dataSaver: dataSaver,
                      onSelectFolder: (LocalFolderGroup? folder) =>
                          setState(() => _selectedFolder = folder),
                      onSaveAsPlaylist: (LocalFolderGroup folder) =>
                          _saveFolderAsPlaylist(context, folder, l10n),
                    ),
                    _LocalAlbumsTab(tracks: state.tracks, dataSaver: dataSaver),
                    _LocalRecentAndFavoritesTab(
                      recent: state.recentLocal,
                      favorites: state.favoriteLocal,
                      dataSaver: dataSaver,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndScanFolder(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final uri = await FilePicker.pickDirectory();
    if (uri == null || !context.mounted) return;
    final dir = uri.scheme == 'file' ? PathUtils.fromUri(uri) : uri.toString();
    if (dir.isEmpty) return;
    final res = await ref
        .read(localMusicNotifierProvider.notifier)
        .scanFolder(dir);
    if (!context.mounted) return;
    final msg = res.fold(
      onSuccess: (int count) => l10n.localScanFoundCount(count),
      onFailure: (AppFailure f) => f.message,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _saveFolderAsPlaylist(
    BuildContext context,
    LocalFolderGroup folder,
    AppLocalizations l10n,
  ) async {
    final res = await ref
        .read(playlistRepositoryProvider)
        .createPlaylist(
          name: folder.folderName,
          description: 'Local folder: ${folder.folderPath}',
          initialTracks: folder.tracks,
        );
    ref.invalidate(playlistsProvider);
    if (!context.mounted) return;
    final msg = res.fold(
      onSuccess: (PlaylistSummary pl) => l10n.queueSavedPlaylist(pl.name),
      onFailure: (AppFailure f) => f.message,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _LocalSongsTab extends ConsumerWidget {
  const _LocalSongsTab({
    required this.tracks,
    required this.dataSaver,
    required this.onScan,
  });

  final List<Track> tracks;
  final bool dataSaver;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = OrbituneDesignTokens.of(context);

    if (tracks.isEmpty) {
      return OrbituneEmptyState(
        title: l10n.localEmptyTitle,
        subtitle: l10n.localEmptySubtitle,
        actionLabel: l10n.localRescanAction,
        onAction: onScan,
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                4,
                tokens.pagePadding,
                8,
              ),
              child: Row(
                children: <Widget>[
                  FilledButton.icon(
                    key: const ValueKey<String>('local_play_all_btn'),
                    onPressed: () => YtmItemActions.playQueueWithFeedback(
                      context,
                      ref,
                      tracks,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(l10n.detailsPlayAll),
                  ),
                  const SizedBox(width: 8),
                  if (tracks.length > 1)
                    FilledButton.tonalIcon(
                      onPressed: () {
                        final shuffled = List<Track>.of(tracks)..shuffle();
                        YtmItemActions.playQueueWithFeedback(
                          context,
                          ref,
                          shuffled,
                        );
                      },
                      icon: const Icon(Icons.shuffle_rounded),
                      label: Text(l10n.detailsShufflePlay),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: tracks.length,
                itemBuilder: (BuildContext context, int index) {
                  final track = tracks[index];
                  return _LocalTrackTile(
                    track: track,
                    dataSaver: dataSaver,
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
          ],
        ),
      ),
    );
  }
}

class _LocalFoldersTab extends ConsumerWidget {
  const _LocalFoldersTab({
    required this.folders,
    required this.selectedFolder,
    required this.dataSaver,
    required this.onSelectFolder,
    required this.onSaveAsPlaylist,
  });

  final List<LocalFolderGroup> folders;
  final LocalFolderGroup? selectedFolder;
  final bool dataSaver;
  final ValueChanged<LocalFolderGroup?> onSelectFolder;
  final ValueChanged<LocalFolderGroup> onSaveAsPlaylist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final active = selectedFolder;

    if (folders.isEmpty) {
      return OrbituneEmptyState(
        title: l10n.localEmptyTitle,
        subtitle: l10n.localEmptySubtitle,
      );
    }

    if (active != null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: <Widget>[
              ListTile(
                leading: IconButton(
                  key: const ValueKey<String>('local_folder_back_btn'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => onSelectFolder(null),
                ),
                title: Text(
                  active.folderName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  active.folderPath,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: FilledButton.tonalIcon(
                  key: const ValueKey<String>('local_folder_save_playlist_btn'),
                  onPressed: () => onSaveAsPlaylist(active),
                  icon: const Icon(Icons.playlist_add_rounded),
                  label: Text(l10n.queueSaveAsPlaylist),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: active.tracks.length,
                  itemBuilder: (BuildContext context, int index) {
                    final track = active.tracks[index];
                    return _LocalTrackTile(
                      track: track,
                      dataSaver: dataSaver,
                      onTap: () => YtmItemActions.playQueueWithFeedback(
                        context,
                        ref,
                        active.tracks,
                        initialIndex: index,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: folders.length,
          itemBuilder: (BuildContext context, int index) {
            final folder = folders[index];
            return ListTile(
              key: ValueKey<String>('local_folder_${folder.folderName}_$index'),
              leading: const CircleAvatar(child: Icon(Icons.folder_rounded)),
              title: Text(
                folder.folderName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${l10n.detailsTracksCount(folder.tracks.length)} · ${folder.folderPath}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => onSelectFolder(folder),
            );
          },
        ),
      ),
    );
  }
}

class _LocalAlbumsTab extends ConsumerWidget {
  const _LocalAlbumsTab({required this.tracks, required this.dataSaver});

  final List<Track> tracks;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    if (tracks.isEmpty) {
      return OrbituneEmptyState(
        title: l10n.localEmptyTitle,
        subtitle: l10n.localEmptySubtitle,
      );
    }

    final grouped = <String, List<Track>>{};
    for (final track in tracks) {
      final albumName = (track.album == null || track.album!.trim().isEmpty)
          ? l10n.localUnknownAlbum
          : track.album!.trim();
      grouped.putIfAbsent(albumName, () => <Track>[]).add(track);
    }
    final albums = grouped.entries.toList()
      ..sort(
        (MapEntry<String, List<Track>> a, MapEntry<String, List<Track>> b) =>
            a.key.toLowerCase().compareTo(b.key.toLowerCase()),
      );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: albums.length,
          itemBuilder: (BuildContext context, int index) {
            final entry = albums[index];
            final first = entry.value.first;
            return ListTile(
              leading: ArtworkImage(
                artworkUrl: first.artworkUrl,
                localPath: first.localPath,
                size: 52,
                borderRadius: 10,
                dataSaver: dataSaver,
              ),
              title: Text(
                entry.key,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${first.artist} · ${l10n.detailsTracksCount(entry.value.length)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: l10n.detailsPlayAll,
                icon: const Icon(Icons.play_arrow_rounded),
                onPressed: () => YtmItemActions.playQueueWithFeedback(
                  context,
                  ref,
                  entry.value,
                ),
              ),
              onTap: () => YtmItemActions.playQueueWithFeedback(
                context,
                ref,
                entry.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LocalRecentAndFavoritesTab extends ConsumerWidget {
  const _LocalRecentAndFavoritesTab({
    required this.recent,
    required this.favorites,
    required this.dataSaver,
  });

  final List<Track> recent;
  final List<Track> favorites;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = OrbituneDesignTokens.of(context);

    if (recent.isEmpty && favorites.isEmpty) {
      return OrbituneEmptyState(
        title: l10n.localRecentEmptyTitle,
        subtitle: l10n.localRecentEmptySubtitle,
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            if (favorites.isNotEmpty) ...<Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  12,
                  tokens.pagePadding,
                  4,
                ),
                child: Text(
                  l10n.localFavoriteSongsHeading,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              for (var i = 0; i < favorites.length; i++)
                _LocalTrackTile(
                  track: favorites[i],
                  dataSaver: dataSaver,
                  onTap: () => YtmItemActions.playQueueWithFeedback(
                    context,
                    ref,
                    favorites,
                    initialIndex: i,
                  ),
                ),
            ],
            if (recent.isNotEmpty) ...<Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  16,
                  tokens.pagePadding,
                  4,
                ),
                child: Text(
                  l10n.homeSectionRecentlyPlayed,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              for (var i = 0; i < recent.length; i++)
                _LocalTrackTile(
                  track: recent[i],
                  dataSaver: dataSaver,
                  onTap: () => YtmItemActions.playQueueWithFeedback(
                    context,
                    ref,
                    recent,
                    initialIndex: i,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LocalTrackTile extends ConsumerWidget {
  const _LocalTrackTile({
    required this.track,
    required this.dataSaver,
    required this.onTap,
  });

  final Track track;
  final bool dataSaver;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = track.durationMs > 0
        ? _formatDuration(Duration(milliseconds: track.durationMs))
        : '--:--';

    return ListTile(
      key: ValueKey<String>('local_track_${track.id}'),
      leading: ArtworkImage(
        artworkUrl: track.artworkUrl,
        localPath: track.localPath,
        size: 48,
        borderRadius: 10,
        dataSaver: dataSaver,
      ),
      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        track.album != null && track.album!.isNotEmpty
            ? '${track.artist} · ${track.album}'
            : track.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            duration,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () {
              HapticFeedback.lightImpact();
              YtmItemActions.showTrackContextSheet(context, ref, track);
            },
          ),
        ],
      ),
      onTap: onTap,
    );
  }

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
