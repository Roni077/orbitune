import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/home/presentation/home_providers.dart';
import 'package:orbitune/features/library/domain/library_models.dart';
import 'package:orbitune/features/library/presentation/library_providers.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/playlists/domain/playlist_models.dart';
import 'package:orbitune/features/playlists/presentation/playlist_providers.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';

/// Loads Song Details (`#7`) from local SQLite or YouTube Music.
final songDetailsProvider =
    FutureProvider.family<Result<YtmSongDetails>, String>((
      Ref ref,
      String songId,
    ) async {
      final db = ref.watch(databaseHelperProvider);
      final localRow = await db.getTrackById(songId);
      if (localRow != null) {
        final localTrack = Track.fromSqliteRow(localRow);
        if (localTrack.sourceType != TrackSourceType.youtubeMusic) {
          return Result.success(YtmSongDetails(track: localTrack));
        }
      }

      final repo = ref.watch(youtubeMusicRepositoryProvider);
      final remoteRes = await repo.getSong(songId);
      if (remoteRes.isSuccess) {
        return remoteRes;
      }

      if (localRow != null) {
        return Result.success(
          YtmSongDetails(track: Track.fromSqliteRow(localRow)),
        );
      }
      return remoteRes;
    });

/// Loads Artist Details (`#8`) from YouTube Music.
final artistDetailsProvider =
    FutureProvider.family<Result<YtmArtistDetails>, String>((
      Ref ref,
      String artistId,
    ) {
      return ref.watch(youtubeMusicRepositoryProvider).getArtist(artistId);
    });

/// Loads Album Details (`#9`) from YouTube Music.
final albumDetailsProvider =
    FutureProvider.family<Result<YtmAlbumDetails>, String>((
      Ref ref,
      String albumId,
    ) {
      return ref.watch(youtubeMusicRepositoryProvider).getAlbum(albumId);
    });

/// Loads Playlist Details (`#10`) checking local/smart SQLite playlists first
/// and falling back to YouTube Music playlists.
final playlistDetailsProvider =
    FutureProvider.family<Result<YtmPlaylistDetails>, String>((
      Ref ref,
      String playlistId,
    ) async {
      final playlistRepo = ref.watch(playlistRepositoryProvider);
      final localRes = await playlistRepo.getPlaylistDetail(playlistId);
      if (localRes case Success(:final value) when value != null) {
        final summary = value.summary;
        return Result.success(
          YtmPlaylistDetails(
            id: summary.id,
            title: summary.name,
            authorName: summary.isSmart ? 'Smart Playlist' : 'Orbitune',
            description: summary.description,
            artworkUrl: summary.artworkPath,
            trackCount: value.tracks.length,
            isLocal: true,
            tracks: value.tracks,
          ),
        );
      }

      return ref.watch(youtubeMusicRepositoryProvider).getPlaylist(playlistId);
    });

/// Loads the extended local [PlaylistSummary] for `#10` editing controls.
final playlistLocalSummaryProvider =
    FutureProvider.family<PlaylistSummary?, String>((
      Ref ref,
      String playlistId,
    ) async {
      final res = await ref
          .watch(playlistRepositoryProvider)
          .getPlaylistDetail(playlistId);
      return res.valueOrNull?.summary;
    });

/// Reactive favorite status lookup for songs, artists, albums, and playlists.
final entityFavoriteProvider =
    FutureProvider.family<bool, ({String entityType, String entityId})>((
      Ref ref,
      ({String entityType, String entityId}) key,
    ) {
      return ref
          .watch(databaseHelperProvider)
          .isEntityFavorite(entityType: key.entityType, entityId: key.entityId);
    });

/// Toggles favorite status for an entity and refreshes dependent providers.
Future<Result<bool>> toggleEntityFavorite(
  WidgetRef ref, {
  required String entityType,
  required String entityId,
  required String title,
  String? subtitle,
  String? artworkUrl,
}) async {
  final res = await ref
      .read(databaseHelperProvider)
      .toggleFavoriteEntity(
        entityType: entityType,
        entityId: entityId,
        title: title,
        subtitle: subtitle,
        artworkUrl: artworkUrl,
      );
  ref.invalidate(
    entityFavoriteProvider((entityType: entityType, entityId: entityId)),
  );
  if (entityType == 'song') {
    ref.invalidate(isTrackFavoriteProvider(entityId));
  }
  if (entityType == 'playlist') {
    ref.invalidate(playlistsProvider);
    ref.invalidate(favoritesByCategoryProvider(FavoriteCategory.playlists));
  }
  ref.invalidate(homeNotifierProvider);
  return res;
}
