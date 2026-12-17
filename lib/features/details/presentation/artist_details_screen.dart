import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/details/presentation/details_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#8` — Artist Details displaying profile header, follow toggle,
/// top songs, albums & singles discography, videos, and similar artists.
class ArtistDetailsScreen extends ConsumerWidget {
  /// Creates an [ArtistDetailsScreen].
  const ArtistDetailsScreen({required this.artistId, super.key});

  /// YouTube Music artist/channel ID.
  final String artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncArtist = ref.watch(artistDetailsProvider(artistId));
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return Scaffold(
      key: const ValueKey<String>('artist_details_screen'),
      appBar: AppBar(title: Text(l10n.screenArtistDetails)),
      body: asyncArtist.when(
        loading: () => ListView.builder(
          itemCount: 6,
          itemBuilder: (_, _) => const OrbituneShimmerTile(),
        ),
        error: (Object error, _) => OrbituneErrorState(
          failure: error is AppFailure
              ? error
              : UnexpectedFailure(error.toString()),
          actionLabel: l10n.errorRetry,
          onRetry: () => ref.invalidate(artistDetailsProvider(artistId)),
        ),
        data: (Result<YtmArtistDetails> res) => switch (res) {
          FailureResult<YtmArtistDetails>(:final failure) => OrbituneErrorState(
            failure: failure,
            actionLabel: l10n.errorRetry,
            onRetry: () => ref.invalidate(artistDetailsProvider(artistId)),
          ),
          Success<YtmArtistDetails>(value: final artist) => _ArtistDetailsBody(
            artist: artist,
            dataSaver: dataSaver,
          ),
        },
      ),
    );
  }
}

class _ArtistDetailsBody extends ConsumerWidget {
  const _ArtistDetailsBody({required this.artist, required this.dataSaver});

  final YtmArtistDetails artist;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isFollowing =
        ref
            .watch(
              entityFavoriteProvider((
                entityType: 'artist',
                entityId: artist.id,
              )),
            )
            .asData
            ?.value ??
        false;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32, top: 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                child: Column(
                  children: <Widget>[
                    ArtworkImage(
                      artworkUrl: artist.artworkUrl,
                      size: 168,
                      borderRadius: 84,
                      dataSaver: dataSaver,
                      iconSize: 64,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      artist.name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displaySmall,
                    ),
                    if (artist.description != null &&
                        artist.description!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        artist.description!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: <Widget>[
                        if (artist.topSongs.isNotEmpty)
                          FilledButton.icon(
                            key: const ValueKey<String>(
                              'artist_play_top_songs_btn',
                            ),
                            onPressed: () {
                              final tracks = artist.topSongs
                                  .map((YtmDiscoveryItem s) => s.toTrack())
                                  .toList(growable: false);
                              YtmItemActions.playQueueWithFeedback(
                                context,
                                ref,
                                tracks,
                              );
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(l10n.detailsPlayAll),
                          ),
                        FilledButton.tonalIcon(
                          key: const ValueKey<String>('artist_follow_btn'),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            toggleEntityFavorite(
                              ref,
                              entityType: 'artist',
                              entityId: artist.id,
                              title: artist.name,
                              subtitle: 'Artist',
                              artworkUrl: artist.artworkUrl,
                            );
                          },
                          icon: Icon(
                            isFollowing
                                ? Icons.check_rounded
                                : Icons.person_add_alt_1_rounded,
                          ),
                          label: Text(
                            isFollowing
                                ? l10n.detailsFollowingArtist
                                : l10n.detailsFollowArtist,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (artist.topSongs.isNotEmpty) ...<Widget>[
                OrbituneSectionHeader(title: l10n.detailsTopSongs),
                ...artist.topSongs
                    .take(10)
                    .map(
                      (YtmDiscoveryItem item) => YtmMediaTile(
                        item: item,
                        dataSaver: dataSaver,
                        onTap: () =>
                            YtmItemActions.openItem(context, ref, item),
                        onMorePressed: () =>
                            YtmItemActions.showTrackContextSheet(
                              context,
                              ref,
                              item.toTrack(),
                            ),
                      ),
                    ),
              ],
              if (artist.albums.isNotEmpty)
                _ArtistCarousel(
                  title: l10n.detailsAlbums,
                  items: artist.albums,
                  dataSaver: dataSaver,
                ),
              if (artist.singles.isNotEmpty)
                _ArtistCarousel(
                  title: l10n.detailsSingles,
                  items: artist.singles,
                  dataSaver: dataSaver,
                ),
              if (artist.videos.isNotEmpty)
                _ArtistCarousel(
                  title: l10n.detailsVideos,
                  items: artist.videos,
                  dataSaver: dataSaver,
                ),
              if (artist.featuredPlaylists.isNotEmpty)
                _ArtistCarousel(
                  title: l10n.detailsFeaturedOn,
                  items: artist.featuredPlaylists,
                  dataSaver: dataSaver,
                ),
              if (artist.similarArtists.isNotEmpty)
                _ArtistCarousel(
                  title: l10n.detailsSimilarArtists,
                  items: artist.similarArtists,
                  dataSaver: dataSaver,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArtistCarousel extends ConsumerWidget {
  const _ArtistCarousel({
    required this.title,
    required this.items,
    required this.dataSaver,
  });

  final String title;
  final List<YtmDiscoveryItem> items;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = OrbituneDesignTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        OrbituneSectionHeader(title: title),
        SizedBox(
          height: 204,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (BuildContext context, int index) {
              final item = items[index];
              return YtmSquareCard(
                item: item,
                index: index,
                dataSaver: dataSaver,
                onTap: () => YtmItemActions.openItem(context, ref, item),
                onLongPress: item.isPlayable
                    ? () => YtmItemActions.showTrackContextSheet(
                        context,
                        ref,
                        item.toTrack(),
                      )
                    : () => YtmItemActions.openDetails(context, item),
              );
            },
          ),
        ),
      ],
    );
  }
}
