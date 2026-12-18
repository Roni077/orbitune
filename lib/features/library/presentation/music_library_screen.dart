import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_animated_card.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/details/presentation/details_providers.dart';
import 'package:orbitune/features/library/domain/library_models.dart';
import 'package:orbitune/features/library/presentation/library_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/playlists/domain/playlist_models.dart';
import 'package:orbitune/features/playlists/presentation/playlist_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Screen `#14` — Personal Music Library (`FEAT-08`, `FEAT-09`).
class MusicLibraryScreen extends ConsumerStatefulWidget {
  /// Creates a [MusicLibraryScreen].
  const MusicLibraryScreen({super.key});

  @override
  ConsumerState<MusicLibraryScreen> createState() => _MusicLibraryScreenState();
}

class _MusicLibraryScreenState extends ConsumerState<MusicLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();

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
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    final asyncPlaylists = ref.watch(playlistsProvider);
    final asyncCollections = ref.watch(playlistCollectionsProvider);
    final selectedCollection = ref.watch(selectedCollectionTagProvider);
    final playlistSort = ref.watch(playlistSortOptionProvider);
    final sourceFilter = ref.watch(librarySourceFilterProvider);
    final trackSort = ref.watch(libraryTrackSortProvider);
    final trackLimit = ref.watch(libraryTrackLimitProvider);
    final asyncTracks = ref.watch(libraryTracksProvider);

    return Scaffold(
      key: const ValueKey<String>('music_library_screen'),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            pinned: true,
            titleSpacing: tokens.pagePadding,
            title: Text(l10n.navLibrary),
            actions: <Widget>[
              IconButton(
                key: const ValueKey<String>('library_create_playlist_btn'),
                tooltip: l10n.playlistCreateAction,
                onPressed: () => _showCreatePlaylistDialog(context, l10n),
                icon: const Icon(Icons.playlist_add_rounded),
              ),
              PopupMenuButton<String>(
                key: const ValueKey<String>('library_more_menu'),
                onSelected: (String action) {
                  switch (action) {
                    case 'smart':
                      _showCreateSmartPlaylistDialog(context, l10n);
                    case 'import':
                      _importPlaylist(context, l10n);
                    case 'backup':
                      _exportPlaylistsBackup(context, l10n);
                    case 'restore':
                      _restorePlaylistsBackup(context, l10n);
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'smart',
                    child: ListTile(
                      leading: const Icon(Icons.auto_awesome_rounded),
                      title: Text(l10n.playlistCreateSmartAction),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'import',
                    child: ListTile(
                      leading: const Icon(Icons.file_open_outlined),
                      title: Text(l10n.playlistImportAction),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'backup',
                    child: ListTile(
                      leading: const Icon(Icons.backup_outlined),
                      title: Text(l10n.playlistBackupAction),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'restore',
                    child: ListTile(
                      leading: const Icon(Icons.restore_rounded),
                      title: Text(l10n.playlistRestoreAction),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                OrbituneSpacing.sm,
                tokens.pagePadding,
                OrbituneSpacing.md,
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _LibraryShortcutTile(
                          tileKey: const ValueKey<String>(
                            'library_shortcut_favorites',
                          ),
                          icon: Icons.favorite_rounded,
                          label: l10n.drawerFavorites,
                          onTap: () => context.push(AppRoutes.favorites),
                        ),
                      ),
                      const SizedBox(width: OrbituneSpacing.sm),
                      Expanded(
                        child: _LibraryShortcutTile(
                          tileKey: const ValueKey<String>(
                            'library_shortcut_local',
                          ),
                          icon: Icons.audio_file_rounded,
                          label: l10n.drawerLocalMusic,
                          onTap: () => context.push(AppRoutes.localMusic),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbituneSpacing.sm),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _LibraryShortcutTile(
                          tileKey: const ValueKey<String>(
                            'library_shortcut_downloads',
                          ),
                          icon: Icons.download_done_rounded,
                          label: l10n.drawerDownloads,
                          onTap: () => context.push(AppRoutes.downloads),
                        ),
                      ),
                      const SizedBox(width: OrbituneSpacing.sm),
                      Expanded(
                        child: _LibraryShortcutTile(
                          tileKey: const ValueKey<String>(
                            'library_shortcut_history',
                          ),
                          icon: Icons.history_rounded,
                          label: l10n.drawerHistory,
                          onTap: () => context.push(AppRoutes.history),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.pagePadding,
                vertical: 4,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.libraryPlaylistsSection,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  DropdownButton<PlaylistSortOption>(
                    key: const ValueKey<String>('library_playlist_sort'),
                    value: playlistSort,
                    borderRadius: BorderRadius.circular(tokens.popupRadius),
                    dropdownColor: scheme.surfaceContainerHigh,
                    underline: const SizedBox.shrink(),
                    onChanged: (PlaylistSortOption? opt) {
                      if (opt != null) {
                        ref
                            .read(playlistSortOptionProvider.notifier)
                            .setSort(opt);
                      }
                    },
                    items: <DropdownMenuItem<PlaylistSortOption>>[
                      DropdownMenuItem(
                        value: PlaylistSortOption.pinnedFirst,
                        child: Text(l10n.playlistSortPinned),
                      ),
                      DropdownMenuItem(
                        value: PlaylistSortOption.recentlyCreated,
                        child: Text(l10n.playlistSortRecent),
                      ),
                      DropdownMenuItem(
                        value: PlaylistSortOption.nameAsc,
                        child: Text(l10n.playlistSortName),
                      ),
                      DropdownMenuItem(
                        value: PlaylistSortOption.recentlyUpdated,
                        child: Text(l10n.playlistSortUpdated),
                      ),
                      DropdownMenuItem(
                        value: PlaylistSortOption.trackCountDesc,
                        child: Text(l10n.playlistSortTrackCount),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: asyncCollections.maybeWhen(
              data: (List<String> tags) => tags.isEmpty
                  ? const SizedBox.shrink()
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.pagePadding,
                        vertical: 4,
                      ),
                      child: Row(
                        children: <Widget>[
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(l10n.libraryCollectionsAll),
                              selected: selectedCollection == null,
                              onSelected: (_) => ref
                                  .read(selectedCollectionTagProvider.notifier)
                                  .select(null),
                            ),
                          ),
                          for (final tag in tags)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                key: ValueKey<String>('collection_chip_$tag'),
                                label: Text(tag),
                                selected: selectedCollection == tag,
                                onSelected: (_) => ref
                                    .read(
                                      selectedCollectionTagProvider.notifier,
                                    )
                                    .select(
                                      selectedCollection == tag ? null : tag,
                                    ),
                              ),
                            ),
                        ],
                      ),
                    ),
              orElse: () => const SizedBox.shrink(),
            ),
          ),
          asyncPlaylists.when(
            loading: () => SliverList.builder(
              itemCount: 3,
              itemBuilder: (_, _) => const OrbituneShimmerTile(),
            ),
            error: (Object err, _) => SliverToBoxAdapter(
              child: OrbituneErrorState(
                failure: err is AppFailure
                    ? err
                    : UnexpectedFailure(err.toString()),
                actionLabel: l10n.errorRetry,
                onRetry: () => ref.invalidate(playlistsProvider),
              ),
            ),
            data: (Result<List<PlaylistSummary>> res) => switch (res) {
              FailureResult<List<PlaylistSummary>>(:final failure) =>
                SliverToBoxAdapter(
                  child: OrbituneErrorState(
                    failure: failure,
                    actionLabel: l10n.errorRetry,
                    onRetry: () => ref.invalidate(playlistsProvider),
                  ),
                ),
              Success<List<PlaylistSummary>>(value: final playlists) =>
                playlists.isEmpty
                    ? SliverToBoxAdapter(
                        child: OrbituneEmptyState(
                          title: l10n.playlistNoneEditableTitle,
                          subtitle: l10n.playlistNoneEditableSubtitle,
                          actionLabel: l10n.playlistCreateAction,
                          onAction: () =>
                              _showCreatePlaylistDialog(context, l10n),
                        ),
                      )
                    : SliverLayoutBuilder(
                        builder:
                            (
                              BuildContext context,
                              SliverConstraints constraints,
                            ) {
                              final isWide =
                                  constraints.crossAxisExtent >=
                                  OrbituneBreakpoints.medium;
                              if (isWide) {
                                return SliverPadding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: tokens.pagePadding,
                                    vertical: 4,
                                  ),
                                  sliver: SliverGrid(
                                    gridDelegate:
                                        const SliverGridDelegateWithMaxCrossAxisExtent(
                                          maxCrossAxisExtent: 340,
                                          mainAxisExtent: 84,
                                          crossAxisSpacing: 12,
                                          mainAxisSpacing: 8,
                                        ),
                                    delegate: SliverChildBuilderDelegate(
                                      (BuildContext context, int index) =>
                                          _PlaylistTile(
                                            playlist: playlists[index],
                                            dataSaver: dataSaver,
                                            onActionComplete: () {
                                              ref.invalidate(playlistsProvider);
                                              ref.invalidate(
                                                playlistCollectionsProvider,
                                              );
                                            },
                                          ),
                                      childCount: playlists.length,
                                    ),
                                  ),
                                );
                              }
                              return SliverList.builder(
                                itemCount: playlists.length,
                                itemBuilder:
                                    (BuildContext context, int index) =>
                                        _PlaylistTile(
                                          playlist: playlists[index],
                                          dataSaver: dataSaver,
                                          onActionComplete: () {
                                            ref.invalidate(playlistsProvider);
                                            ref.invalidate(
                                              playlistCollectionsProvider,
                                            );
                                          },
                                        ),
                              );
                            },
                      ),
            },
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                20,
                tokens.pagePadding,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.libraryTracksSection,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      DropdownButton<LibraryTrackSort>(
                        key: const ValueKey<String>('library_track_sort'),
                        value: trackSort,
                        borderRadius: BorderRadius.circular(tokens.popupRadius),
                        dropdownColor: scheme.surfaceContainerHigh,
                        underline: const SizedBox.shrink(),
                        onChanged: (LibraryTrackSort? sort) {
                          if (sort != null) {
                            ref
                                .read(libraryTrackSortProvider.notifier)
                                .setSort(sort);
                          }
                        },
                        items: <DropdownMenuItem<LibraryTrackSort>>[
                          DropdownMenuItem(
                            value: LibraryTrackSort.dateAdded,
                            child: Text(l10n.localSortDateAdded),
                          ),
                          DropdownMenuItem(
                            value: LibraryTrackSort.title,
                            child: Text(l10n.localSortTitle),
                          ),
                          DropdownMenuItem(
                            value: LibraryTrackSort.artist,
                            child: Text(l10n.localSortArtist),
                          ),
                          DropdownMenuItem(
                            value: LibraryTrackSort.playCount,
                            child: Text(l10n.librarySortPlayCount),
                          ),
                          DropdownMenuItem(
                            value: LibraryTrackSort.duration,
                            child: Text(l10n.localSortDuration),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const ValueKey<String>('library_search_field'),
                    controller: _searchController,
                    onChanged: (String value) {
                      setState(() {});
                      ref
                          .read(librarySearchQueryProvider.notifier)
                          .setQuery(value);
                    },
                    decoration: InputDecoration(
                      hintText: l10n.librarySearchHint,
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
                                ref
                                    .read(librarySearchQueryProvider.notifier)
                                    .setQuery('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (final f in LibrarySourceFilter.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              key: ValueKey<String>('library_filter_${f.name}'),
                              label: Text(_filterLabel(l10n, f)),
                              selected: sourceFilter == f,
                              onSelected: (_) => ref
                                  .read(librarySourceFilterProvider.notifier)
                                  .setFilter(f),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          asyncTracks.when(
            loading: () => SliverList.builder(
              itemCount: 4,
              itemBuilder: (_, _) => const OrbituneShimmerTile(),
            ),
            error: (Object err, _) => SliverToBoxAdapter(
              child: OrbituneErrorState(
                failure: err is AppFailure
                    ? err
                    : UnexpectedFailure(err.toString()),
                actionLabel: l10n.errorRetry,
                onRetry: () => ref.invalidate(libraryTracksProvider),
              ),
            ),
            data: (Result<List<Track>> res) => switch (res) {
              FailureResult<List<Track>>(:final failure) => SliverToBoxAdapter(
                child: OrbituneErrorState(
                  failure: failure,
                  actionLabel: l10n.errorRetry,
                  onRetry: () => ref.invalidate(libraryTracksProvider),
                ),
              ),
              Success<List<Track>>(value: final tracks) =>
                tracks.isEmpty
                    ? SliverToBoxAdapter(
                        child: OrbituneEmptyState(
                          title: l10n.libraryTracksEmptyTitle,
                          subtitle: l10n.libraryTracksEmptySubtitle,
                          actionLabel: l10n.drawerLocalMusic,
                          onAction: () => context.push(AppRoutes.localMusic),
                        ),
                      )
                    : SliverList.builder(
                        itemCount:
                            tracks.length +
                            (tracks.length >= trackLimit ? 1 : 0),
                        itemBuilder: (BuildContext context, int index) {
                          if (index >= tracks.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: TextButton.icon(
                                  key: const ValueKey<String>(
                                    'library_load_more_btn',
                                  ),
                                  onPressed: () => ref
                                      .read(libraryTrackLimitProvider.notifier)
                                      .loadMore(),
                                  icon: const Icon(Icons.expand_more_rounded),
                                  label: Text(l10n.commonLoadMore),
                                ),
                              ),
                            );
                          }
                          final track = tracks[index];
                          return ListTile(
                            key: ValueKey<String>('library_track_${track.id}'),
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
                              '${track.artist} · ${track.sourceType.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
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
                            onTap: () => YtmItemActions.playQueueWithFeedback(
                              context,
                              ref,
                              tracks,
                              initialIndex: index,
                            ),
                          );
                        },
                      ),
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  String _filterLabel(AppLocalizations l10n, LibrarySourceFilter f) =>
      switch (f) {
        LibrarySourceFilter.all => l10n.searchFilterAll,
        LibrarySourceFilter.online => l10n.libraryFilterOnline,
        LibrarySourceFilter.downloaded => l10n.libraryFilterDownloaded,
        LibrarySourceFilter.local => l10n.libraryFilterLocal,
      };

  Future<void> _showCreatePlaylistDialog(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final result = await showDialog<({String name, String desc, String tag})>(
      context: context,
      builder: (_) => _CreatePlaylistDialog(l10n: l10n),
    );
    if (result == null || result.name.isEmpty || !context.mounted) return;
    final res = await ref
        .read(playlistRepositoryProvider)
        .createPlaylist(
          name: result.name,
          description: result.desc.isEmpty ? null : result.desc,
          collectionTag: result.tag.isEmpty ? null : result.tag,
        );
    ref.invalidate(playlistsProvider);
    ref.invalidate(playlistCollectionsProvider);
    if (!context.mounted) return;
    if (res case FailureResult<PlaylistSummary>(:final failure)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Future<void> _showCreateSmartPlaylistDialog(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final result =
        await showDialog<({String name, SmartPlaylistKind kind, int minPlays})>(
          context: context,
          builder: (_) => _CreateSmartPlaylistDialog(l10n: l10n),
        );
    if (result == null || result.name.isEmpty || !context.mounted) return;

    await ref
        .read(playlistRepositoryProvider)
        .createPlaylist(
          name: result.name,
          smartRule: SmartPlaylistRule(
            kind: result.kind,
            minPlayCount: result.minPlays,
          ),
        );
    ref.invalidate(playlistsProvider);
  }

  Future<void> _importPlaylist(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const <String>['m3u8', 'm3u', 'json'],
    );
    if (picked == null || !context.mounted) return;
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    final content = utf8.decode(bytes);
    final res = await ref
        .read(playlistRepositoryProvider)
        .importPlaylistContent(content: content, fileName: picked.name);
    ref.invalidate(playlistsProvider);
    if (!context.mounted) return;
    final msg = res.fold(
      onSuccess: (PlaylistSummary pl) => l10n.playlistImportedFeedback(pl.name),
      onFailure: (AppFailure f) => f.message,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _exportPlaylistsBackup(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final res = await ref
        .read(playlistRepositoryProvider)
        .exportPlaylistsBackupJson();
    if (!context.mounted) return;
    switch (res) {
      case FailureResult<String>(:final failure):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failure.message)));
      case Success<String>(value: final json):
        await SharePlus.instance.share(
          ShareParams(text: json, subject: 'Orbitune Playlists Backup'),
        );
    }
  }

  Future<void> _restorePlaylistsBackup(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
    );
    if (picked == null || !context.mounted) return;
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    final res = await ref
        .read(playlistRepositoryProvider)
        .restorePlaylistsBackupJson(utf8.decode(bytes));
    ref.invalidate(playlistsProvider);
    ref.invalidate(playlistCollectionsProvider);
    if (!context.mounted) return;
    final msg = res.fold(
      onSuccess: (int count) => l10n.playlistRestoredFeedback(count),
      onFailure: (AppFailure f) => f.message,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _PlaylistTile extends ConsumerWidget {
  const _PlaylistTile({
    required this.playlist,
    required this.dataSaver,
    required this.onActionComplete,
  });

  final PlaylistSummary playlist;
  final bool dataSaver;
  final VoidCallback onActionComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    return OrbituneAnimatedCard(
      onTap: () => context.push(AppRoutes.playlistDetails(playlist.id)),
      child: ListTile(
        key: ValueKey<String>('library_playlist_${playlist.id}'),
        leading: ArtworkImage(
          artworkUrl: playlist.artworkPath,
          size: 52,
          borderRadius: 12,
          dataSaver: dataSaver,
          iconSize: 28,
        ),
        title: Row(
          children: <Widget>[
            if (playlist.isPinned)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(
                  Icons.push_pin_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
              ),
            if (playlist.isSmart)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: scheme.secondary,
                ),
              ),
            Expanded(
              child: Text(
                playlist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        subtitle: Text(
          playlist.collectionTag != null && playlist.collectionTag!.isNotEmpty
              ? '${l10n.detailsTracksCount(playlist.trackCount)} · ${playlist.collectionTag}'
              : l10n.detailsTracksCount(playlist.trackCount),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: PopupMenuButton<String>(
          key: ValueKey<String>('playlist_menu_${playlist.id}'),
          padding: const EdgeInsets.all(12),
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
          onSelected: (String action) async {
            final repo = ref.read(playlistRepositoryProvider);
            switch (action) {
              case 'pin':
                HapticFeedback.lightImpact();
                await repo.togglePinned(playlist.id);
                onActionComplete();
              case 'dup':
                await repo.duplicatePlaylist(playlist.id);
                onActionComplete();
              case 'export_m3u':
                final res = await repo.exportPlaylistM3u8(playlist.id);
                if (res case Success<String>(value: final m3u8)) {
                  await SharePlus.instance.share(
                    ShareParams(text: m3u8, subject: '${playlist.name}.m3u8'),
                  );
                }
              case 'export_json':
                final res = await repo.exportPlaylistJson(playlist.id);
                if (res case Success<String>(value: final json)) {
                  await SharePlus.instance.share(
                    ShareParams(text: json, subject: '${playlist.name}.json'),
                  );
                }
              case 'delete':
                await repo.deletePlaylist(playlist.id);
                ref.invalidate(playlistDetailsProvider(playlist.id));
                onActionComplete();
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              value: 'pin',
              child: Text(
                playlist.isPinned
                    ? l10n.playlistUnpinAction
                    : l10n.playlistPinAction,
              ),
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
      ),
    );
  }
}

class _CreatePlaylistDialog extends StatefulWidget {
  const _CreatePlaylistDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_CreatePlaylistDialog> createState() => _CreatePlaylistDialogState();
}

class _CreatePlaylistDialogState extends State<_CreatePlaylistDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _collectionController = TextEditingController();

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
      title: Text(l10n.playlistCreateTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              key: const ValueKey<String>('create_playlist_name_input'),
              controller: _nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.queuePlaylistNameHint,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey<String>('create_playlist_desc_input'),
              controller: _descController,
              decoration: InputDecoration(
                labelText: l10n.playlistDescriptionHint,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey<String>('create_playlist_collection_input'),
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
          key: const ValueKey<String>('create_playlist_confirm_btn'),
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

class _CreateSmartPlaylistDialog extends StatefulWidget {
  const _CreateSmartPlaylistDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_CreateSmartPlaylistDialog> createState() =>
      _CreateSmartPlaylistDialogState();
}

class _CreateSmartPlaylistDialogState
    extends State<_CreateSmartPlaylistDialog> {
  final TextEditingController _nameController = TextEditingController();
  SmartPlaylistKind _selectedKind = SmartPlaylistKind.mostPlayed;
  int _minPlays = 1;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.playlistCreateSmartAction),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.queuePlaylistNameHint,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SmartPlaylistKind>(
              initialValue: _selectedKind,
              borderRadius: BorderRadius.circular(16),
              decoration: InputDecoration(
                labelText: l10n.playlistSmartRuleLabel,
              ),
              onChanged: (SmartPlaylistKind? next) {
                if (next != null) {
                  setState(() => _selectedKind = next);
                }
              },
              items: const <DropdownMenuItem<SmartPlaylistKind>>[
                DropdownMenuItem(
                  value: SmartPlaylistKind.mostPlayed,
                  child: Text('Most Played'),
                ),
                DropdownMenuItem(
                  value: SmartPlaylistKind.recentlyAdded,
                  child: Text('Recently Added'),
                ),
                DropdownMenuItem(
                  value: SmartPlaylistKind.favorites,
                  child: Text('Favorites'),
                ),
                DropdownMenuItem(
                  value: SmartPlaylistKind.localOnly,
                  child: Text('Local Tracks Only'),
                ),
                DropdownMenuItem(
                  value: SmartPlaylistKind.downloadedOffline,
                  child: Text('Offline & Downloaded'),
                ),
              ],
            ),
            if (_selectedKind == SmartPlaylistKind.mostPlayed) ...<Widget>[
              const SizedBox(height: 8),
              Slider(
                value: _minPlays.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: '$_minPlays+',
                onChanged: (double v) => setState(() => _minPlays = v.round()),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((
            name: _nameController.text.trim(),
            kind: _selectedKind,
            minPlays: _minPlays,
          )),
          child: Text(l10n.dialogConfirm),
        ),
      ],
    );
  }
}

class _LibraryShortcutTile extends StatelessWidget {
  const _LibraryShortcutTile({
    required this.tileKey,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Key tileKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    return Material(
      key: tileKey,
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbituneSpacing.md,
              vertical: OrbituneSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: OrbituneSpacing.sm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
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
