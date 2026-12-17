import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/details/presentation/details_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#9` — Album Details with artwork, artist link, year, description,
/// favorite toggle, Play/Shuffle/Queue controls, and ordered tracklist.
class AlbumDetailsScreen extends ConsumerWidget {
  /// Creates an [AlbumDetailsScreen].
  const AlbumDetailsScreen({required this.albumId, super.key});

  /// YouTube Music album browse ID.
  final String albumId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncAlbum = ref.watch(albumDetailsProvider(albumId));
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return Scaffold(
      key: const ValueKey<String>('album_details_screen'),
      appBar: AppBar(title: Text(l10n.screenAlbumDetails)),
      body: asyncAlbum.when(
        loading: () => ListView.builder(
          itemCount: 6,
          itemBuilder: (_, _) => const OrbituneShimmerTile(),
        ),
        error: (Object error, _) => OrbituneErrorState(
          failure: error is AppFailure
              ? error
              : UnexpectedFailure(error.toString()),
          actionLabel: l10n.errorRetry,
          onRetry: () => ref.invalidate(albumDetailsProvider(albumId)),
        ),
        data: (Result<YtmAlbumDetails> res) => switch (res) {
          FailureResult<YtmAlbumDetails>(:final failure) => OrbituneErrorState(
            failure: failure,
            actionLabel: l10n.errorRetry,
            onRetry: () => ref.invalidate(albumDetailsProvider(albumId)),
          ),
          Success<YtmAlbumDetails>(value: final album) => _AlbumDetailsBody(
            album: album,
            dataSaver: dataSaver,
          ),
        },
      ),
    );
  }
}

class _AlbumDetailsBody extends ConsumerWidget {
  const _AlbumDetailsBody({required this.album, required this.dataSaver});

  final YtmAlbumDetails album;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isFav =
        ref
            .watch(
              entityFavoriteProvider((entityType: 'album', entityId: album.id)),
            )
            .asData
            ?.value ??
        false;
    final tracks = album.tracks
        .map(
          (YtmDiscoveryItem item) => item.toTrack().copyWith(
            album: album.title,
            albumId: album.id,
            artworkUrl: item.artworkUrl ?? album.artworkUrl,
          ),
        )
        .toList(growable: false);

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
                      artworkUrl: album.artworkUrl,
                      size: 200,
                      borderRadius: 18,
                      dataSaver: dataSaver,
                      iconSize: 72,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      album.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: <Widget>[
                        ActionChip(
                          avatar: const Icon(
                            Icons.person_outline_rounded,
                            size: 18,
                          ),
                          label: Text(album.artistName),
                          onPressed:
                              album.artistId != null &&
                                  album.artistId!.isNotEmpty
                              ? () => context.push(
                                  AppRoutes.artistDetails(album.artistId!),
                                )
                              : null,
                        ),
                        if (album.year != null)
                          Chip(label: Text('${album.year}')),
                        Chip(
                          label: Text(l10n.detailsTracksCount(tracks.length)),
                        ),
                      ],
                    ),
                    if (album.description != null &&
                        album.description!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        album.description!,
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
                            key: const ValueKey<String>('album_play_all_btn'),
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
                          key: const ValueKey<String>('album_favorite_btn'),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: l10n.playerFavorite,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            toggleEntityFavorite(
                              ref,
                              entityType: 'album',
                              entityId: album.id,
                              title: album.title,
                              subtitle: album.artistName,
                              artworkUrl: album.artworkUrl,
                            );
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
                                        l10n.detailsAddedToQueue(album.title),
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
              ...List<Widget>.generate(album.tracks.length, (int index) {
                final item = album.tracks[index];
                final track = tracks[index];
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
                  onMorePressed: () =>
                      YtmItemActions.showTrackContextSheet(context, ref, track),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
