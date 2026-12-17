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
import 'package:orbitune/features/downloads/domain/download_models.dart';
import 'package:orbitune/features/downloads/presentation/downloads_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/playlists/presentation/widgets/add_to_playlist_sheet.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:share_plus/share_plus.dart';

/// Screen `#7` — Song Details with metadata, description, related songs,
/// queue/favorite actions, and explicit streaming-only ToS download guard.
class SongDetailsScreen extends ConsumerWidget {
  /// Creates a [SongDetailsScreen].
  const SongDetailsScreen({required this.songId, super.key});

  /// Video or track identifier passed in the route.
  final String songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final asyncDetails = ref.watch(songDetailsProvider(songId));
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );

    return Scaffold(
      key: const ValueKey<String>('song_details_screen'),
      appBar: AppBar(title: Text(l10n.screenSongDetails)),
      body: asyncDetails.when(
        loading: () => ListView.builder(
          itemCount: 5,
          itemBuilder: (_, _) => const OrbituneShimmerTile(),
        ),
        error: (Object error, _) => OrbituneErrorState(
          failure: error is AppFailure
              ? error
              : UnexpectedFailure(error.toString()),
          actionLabel: l10n.errorRetry,
          onRetry: () => ref.invalidate(songDetailsProvider(songId)),
        ),
        data: (Result<YtmSongDetails> res) => switch (res) {
          FailureResult<YtmSongDetails>(:final failure) => OrbituneErrorState(
            failure: failure,
            actionLabel: l10n.errorRetry,
            onRetry: () => ref.invalidate(songDetailsProvider(songId)),
          ),
          Success<YtmSongDetails>(value: final details) => _SongDetailsBody(
            details: details,
            dataSaver: dataSaver,
            scheme: scheme,
            theme: theme,
            tokens: tokens,
            l10n: l10n,
          ),
        },
      ),
    );
  }
}

class _SongDetailsBody extends ConsumerWidget {
  const _SongDetailsBody({
    required this.details,
    required this.dataSaver,
    required this.scheme,
    required this.theme,
    required this.tokens,
    required this.l10n,
  });

  final YtmSongDetails details;
  final bool dataSaver;
  final ColorScheme scheme;
  final ThemeData theme;
  final OrbituneDesignTokens tokens;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = details.track;
    final isFav =
        ref.watch(isTrackFavoriteProvider(track.id)).asData?.value ?? false;
    final isYouTube = track.sourceType == TrackSourceType.youtubeMusic;
    final durationLabel = track.durationMs > 0
        ? _formatDuration(Duration(milliseconds: track.durationMs))
        : '--:--';

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32, top: 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: ArtworkImage(
                  artworkUrl: track.artworkUrl,
                  localPath: track.localPath,
                  size: 208,
                  borderRadius: 20,
                  dataSaver: dataSaver,
                  iconSize: 72,
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                child: Column(
                  children: <Widget>[
                    Text(
                      track.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: <Widget>[
                        ActionChip(
                          avatar: const Icon(
                            Icons.person_outline_rounded,
                            size: 18,
                          ),
                          label: Text(track.artist),
                          onPressed:
                              track.artistId != null &&
                                  track.artistId!.isNotEmpty
                              ? () => context.push(
                                  AppRoutes.artistDetails(track.artistId!),
                                )
                              : null,
                        ),
                        if (track.album != null && track.album!.isNotEmpty)
                          ActionChip(
                            avatar: const Icon(Icons.album_outlined, size: 18),
                            label: Text(track.album!),
                            onPressed:
                                track.albumId != null &&
                                    track.albumId!.isNotEmpty
                                ? () => context.push(
                                    AppRoutes.albumDetails(track.albumId!),
                                  )
                                : null,
                          ),
                        Chip(
                          avatar: const Icon(Icons.schedule_rounded, size: 16),
                          label: Text(durationLabel),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: <Widget>[
                        FilledButton.icon(
                          key: const ValueKey<String>('song_details_play_btn'),
                          onPressed: () => YtmItemActions.playTrackWithFeedback(
                            context,
                            ref,
                            track,
                          ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(l10n.playerPlay),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            final res = await ref
                                .read(playerNotifierProvider.notifier)
                                .playNext(track);
                            if (!context.mounted) return;
                            final msg = res.fold(
                              onSuccess: (_) =>
                                  l10n.detailsPlayingNext(track.title),
                              onFailure: (AppFailure f) => f.message,
                            );
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(SnackBar(content: Text(msg)));
                          },
                          icon: const Icon(Icons.playlist_play_rounded),
                          label: Text(l10n.queuePlayNextAction),
                        ),
                        IconButton.filledTonal(
                          key: const ValueKey<String>(
                            'song_details_favorite_btn',
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: l10n.playerFavorite,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(playerNotifierProvider.notifier)
                                .toggleFavorite(track);
                          },
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFav ? scheme.error : null,
                          ),
                        ),
                        IconButton.filledTonal(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: l10n.playerLyrics,
                          onPressed: () => context.push(AppRoutes.lyrics),
                          icon: const Icon(Icons.lyrics_outlined),
                        ),
                        IconButton.filledTonal(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: l10n.playlistAddToTitle,
                          onPressed: () => showAddToPlaylistSheet(
                            context,
                            ref,
                            <Track>[track],
                          ),
                          icon: const Icon(Icons.playlist_add_rounded),
                        ),
                        if (track.canDownload)
                          FilledButton.tonalIcon(
                            key: const ValueKey<String>(
                              'song_details_download_btn',
                            ),
                            onPressed: () async {
                              final res = await ref
                                  .read(downloadManagerProvider)
                                  .enqueueTrack(track);
                              if (!context.mounted) return;
                              final msg = res.fold(
                                onSuccess: (DownloadTaskRecord r) =>
                                    l10n.downloadsQueuedFeedback(r.title),
                                onFailure: (AppFailure f) => f.message,
                              );
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(SnackBar(content: Text(msg)));
                            },
                            icon: const Icon(Icons.download_rounded),
                            label: Text(l10n.drawerDownloads),
                          ),
                        IconButton.filledTonal(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: l10n.detailsShare,
                          onPressed: () {
                            final text = isYouTube
                                ? 'https://music.youtube.com/watch?v=${track.id}'
                                : '${track.title} — ${track.artist}';
                            SharePlus.instance.share(ShareParams(text: text));
                          },
                          icon: const Icon(Icons.share_outlined),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isYouTube)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.pagePadding,
                    16,
                    tokens.pagePadding,
                    0,
                  ),
                  child: Card(
                    key: const ValueKey<String>(
                      'song_details_download_disabled_card',
                    ),
                    color: scheme.surfaceContainer,
                    child: ListTile(
                      enabled: false,
                      leading: Icon(
                        Icons.download_for_offline_outlined,
                        color: scheme.onSurfaceVariant,
                      ),
                      title: Text(l10n.detailsStreamingOnlyDownloadLabel),
                      subtitle: Text(l10n.detailsStreamingOnlyPolicy),
                    ),
                  ),
                ),
              if (details.description != null &&
                  details.description!.isNotEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.pagePadding,
                    16,
                    tokens.pagePadding,
                    0,
                  ),
                  child: Card(
                    color: scheme.surfaceContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        details.description!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              if (details.relatedSongs.isNotEmpty) ...<Widget>[
                OrbituneSectionHeader(title: l10n.detailsRelatedSongs),
                ...details.relatedSongs.map(
                  (YtmDiscoveryItem item) => YtmMediaTile(
                    item: item,
                    dataSaver: dataSaver,
                    onTap: () => YtmItemActions.openItem(context, ref, item),
                    onMorePressed: () => YtmItemActions.showTrackContextSheet(
                      context,
                      ref,
                      item.toTrack(),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDuration(Duration duration) {
    final m = duration.inMinutes;
    final s = duration.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
