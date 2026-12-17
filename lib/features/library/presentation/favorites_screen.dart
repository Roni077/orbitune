import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/details/presentation/details_providers.dart';
import 'package:orbitune/features/home/presentation/home_providers.dart';
import 'package:orbitune/features/library/domain/library_models.dart';
import 'package:orbitune/features/library/presentation/library_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/playlists/presentation/playlist_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#13` — Favorites across songs, local tracks, artists, albums, and
/// playlists (`FEAT-09-01..04`, `FEAT-16-14`).
class FavoritesScreen extends ConsumerWidget {
  /// Creates a [FavoritesScreen].
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        key: const ValueKey<String>('favorites_screen'),
        appBar: AppBar(
          title: Text(l10n.drawerFavorites),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: <Tab>[
              Tab(
                key: const ValueKey<String>('fav_tab_songs'),
                text: l10n.searchFilterSongs,
              ),
              Tab(
                key: const ValueKey<String>('fav_tab_local'),
                text: l10n.favoritesTabLocal,
              ),
              Tab(
                key: const ValueKey<String>('fav_tab_artists'),
                text: l10n.searchFilterArtists,
              ),
              Tab(
                key: const ValueKey<String>('fav_tab_albums'),
                text: l10n.searchFilterAlbums,
              ),
              Tab(
                key: const ValueKey<String>('fav_tab_playlists'),
                text: l10n.searchFilterPlaylists,
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _FavoritesTabBody(
              category: FavoriteCategory.songs,
              dataSaver: dataSaver,
            ),
            _FavoritesTabBody(
              category: FavoriteCategory.localSongs,
              dataSaver: dataSaver,
            ),
            _FavoritesTabBody(
              category: FavoriteCategory.artists,
              dataSaver: dataSaver,
            ),
            _FavoritesTabBody(
              category: FavoriteCategory.albums,
              dataSaver: dataSaver,
            ),
            _FavoritesTabBody(
              category: FavoriteCategory.playlists,
              dataSaver: dataSaver,
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoritesTabBody extends ConsumerWidget {
  const _FavoritesTabBody({required this.category, required this.dataSaver});

  final FavoriteCategory category;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = OrbituneDesignTokens.of(context);
    final asyncFavs = ref.watch(favoritesByCategoryProvider(category));

    return asyncFavs.when(
      loading: () => ListView.builder(
        itemCount: 6,
        itemBuilder: (_, _) => const OrbituneShimmerTile(),
      ),
      error: (Object err, _) => OrbituneErrorState(
        failure: err is AppFailure ? err : UnexpectedFailure(err.toString()),
        actionLabel: l10n.errorRetry,
        onRetry: () => ref.invalidate(favoritesByCategoryProvider(category)),
      ),
      data: (Result<List<FavoriteEntry>> res) => switch (res) {
        FailureResult<List<FavoriteEntry>>(:final failure) =>
          OrbituneErrorState(
            failure: failure,
            actionLabel: l10n.errorRetry,
            onRetry: () =>
                ref.invalidate(favoritesByCategoryProvider(category)),
          ),
        Success<List<FavoriteEntry>>(value: final entries) =>
          entries.isEmpty
              ? OrbituneEmptyState(
                  title: l10n.favoritesEmptyTitle,
                  subtitle: l10n.favoritesEmptySubtitle,
                  actionLabel: category == FavoriteCategory.localSongs
                      ? l10n.drawerLocalMusic
                      : l10n.homeOpenExplore,
                  onAction: () => context.push(
                    category == FavoriteCategory.localSongs
                        ? AppRoutes.localMusic
                        : AppRoutes.explore,
                  ),
                )
              : _FavoritesList(
                  category: category,
                  entries: entries,
                  dataSaver: dataSaver,
                  tokens: tokens,
                  l10n: l10n,
                ),
      },
    );
  }
}

class _FavoritesList extends ConsumerWidget {
  const _FavoritesList({
    required this.category,
    required this.entries,
    required this.dataSaver,
    required this.tokens,
    required this.l10n,
  });

  final FavoriteCategory category;
  final List<FavoriteEntry> entries;
  final bool dataSaver;
  final OrbituneDesignTokens tokens;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playableTracks = entries
        .map((FavoriteEntry e) => e.track)
        .whereType<Track>()
        .toList(growable: false);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final isWide = constraints.maxWidth >= OrbituneBreakpoints.medium;

        return Column(
          children: <Widget>[
            if (playableTracks.isNotEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  12,
                  tokens.pagePadding,
                  4,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Row(
                    children: <Widget>[
                      FilledButton.icon(
                        key: ValueKey<String>('fav_play_all_${category.name}'),
                        onPressed: () => YtmItemActions.playQueueWithFeedback(
                          context,
                          ref,
                          playableTracks,
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(l10n.detailsPlayAll),
                      ),
                      const SizedBox(width: 8),
                      if (playableTracks.length > 1)
                        FilledButton.tonalIcon(
                          onPressed: () {
                            final shuffled = List<Track>.of(playableTracks)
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
                    ],
                  ),
                ),
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 1040 : 800),
                  child: isWide
                      ? GridView.builder(
                          padding: EdgeInsets.all(tokens.pagePadding),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 340,
                                mainAxisExtent: 82,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 8,
                              ),
                          itemCount: entries.length,
                          itemBuilder: (BuildContext context, int index) =>
                              _buildTile(context, ref, entries[index]),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: entries.length,
                          itemBuilder: (BuildContext context, int index) =>
                              _buildTile(context, ref, entries[index]),
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTile(BuildContext context, WidgetRef ref, FavoriteEntry entry) {
    final scheme = Theme.of(context).colorScheme;
    final track = entry.track;

    return ListTile(
      key: ValueKey<String>('fav_entry_${entry.entityType}_${entry.entityId}'),
      leading: ArtworkImage(
        artworkUrl: entry.artworkUrl ?? track?.artworkUrl,
        localPath: track?.localPath,
        size: 52,
        borderRadius: 10,
        dataSaver: dataSaver,
      ),
      title: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: entry.subtitle != null && entry.subtitle!.isNotEmpty
          ? Text(entry.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis)
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            key: ValueKey<String>('fav_remove_${entry.entityId}'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: l10n.favoritesRemoveTooltip,
            icon: Icon(Icons.favorite_rounded, color: scheme.error),
            onPressed: () async {
              HapticFeedback.lightImpact();
              await ref
                  .read(libraryRepositoryProvider)
                  .removeFavorite(
                    entityType: entry.entityType,
                    entityId: entry.entityId,
                  );
              ref.invalidate(favoritesByCategoryProvider(category));
              ref.invalidate(isTrackFavoriteProvider(entry.entityId));
              ref.invalidate(
                entityFavoriteProvider((
                  entityType: entry.entityType,
                  entityId: entry.entityId,
                )),
              );
              ref.invalidate(playlistsProvider);
              ref.invalidate(homeNotifierProvider);
            },
          ),
          if (track != null)
            IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: l10n.playerSongDetailsAction,
              icon: const Icon(Icons.more_vert_rounded),
              onPressed: () =>
                  YtmItemActions.showTrackContextSheet(context, ref, track),
            ),
        ],
      ),
      onTap: () {
        switch (entry.entityType) {
          case 'artist':
            context.push(AppRoutes.artistDetails(entry.entityId));
          case 'album':
            context.push(AppRoutes.albumDetails(entry.entityId));
          case 'playlist':
            context.push(AppRoutes.playlistDetails(entry.entityId));
          default:
            if (track != null) {
              YtmItemActions.playTrackWithFeedback(context, ref, track);
            } else {
              context.push(AppRoutes.songDetails(entry.entityId));
            }
        }
      },
    );
  }
}
