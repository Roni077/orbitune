import 'dart:convert';

import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/library/domain/library_models.dart';
import 'package:orbitune/features/player/domain/track.dart';

/// Repository backing Favorites (`#13`), Music Library (`#14`), and Listening
/// History (`#16`) via indexed SQLite queries.
final class LibraryRepository {
  /// Creates a [LibraryRepository].
  const LibraryRepository({
    required this._databaseHelper,
    required this._logger,
  });

  final DatabaseHelper _databaseHelper;
  final AppLogger _logger;

  /// Loads favorite entries for [category].
  Future<Result<List<FavoriteEntry>>> getFavorites(
    FavoriteCategory category,
  ) async {
    try {
      final db = await _databaseHelper.database;
      final entityType = switch (category) {
        FavoriteCategory.songs => 'song',
        FavoriteCategory.localSongs => 'local_song',
        FavoriteCategory.artists => 'artist',
        FavoriteCategory.albums => 'album',
        FavoriteCategory.playlists => 'playlist',
      };

      final rows = await db.query(
        'favorites',
        where: 'entity_type = ?',
        whereArgs: <Object?>[entityType],
        orderBy: 'created_at_ms DESC',
      );

      final entries = <FavoriteEntry>[];
      for (final row in rows) {
        Track? decodedTrack;
        final metaJson = row['metadata_json'] as String?;
        if (metaJson != null && metaJson.isNotEmpty) {
          try {
            final decoded = jsonDecode(metaJson);
            if (decoded is Map<String, Object?>) {
              decodedTrack = Track.fromJson(decoded);
            }
          } catch (_) {
            decodedTrack = null;
          }
        }
        if (decodedTrack == null &&
            (entityType == 'song' || entityType == 'local_song')) {
          final id = row['entity_id'] as String?;
          if (id != null) {
            final trackRow = await _databaseHelper.getTrackById(id);
            if (trackRow != null) {
              decodedTrack = Track.fromSqliteRow(trackRow);
            }
          }
        }
        entries.add(
          FavoriteEntry(
            entityType: entityType,
            entityId: row['entity_id'] as String,
            title: row['title'] as String? ?? 'Unknown',
            subtitle: row['subtitle'] as String?,
            artworkUrl: row['artwork_url'] as String?,
            track: decodedTrack,
            createdAtMs: (row['created_at_ms'] as num?)?.toInt() ?? 0,
          ),
        );
      }

      if (category == FavoriteCategory.playlists) {
        final seenIds = entries.map((FavoriteEntry e) => e.entityId).toSet();
        final favPlaylists = await db.query(
          'playlists',
          where: 'is_favorite = 1',
          orderBy: 'updated_at_ms DESC',
        );
        for (final pl in favPlaylists) {
          final id = pl['id'] as String;
          if (seenIds.contains(id)) continue;
          entries.add(
            FavoriteEntry(
              entityType: 'playlist',
              entityId: id,
              title: pl['name'] as String? ?? 'Playlist',
              subtitle: pl['description'] as String?,
              artworkUrl: pl['artwork_path'] as String?,
              createdAtMs: (pl['updated_at_ms'] as num?)?.toInt() ?? 0,
            ),
          );
        }
      }

      return Result.success(entries);
    } catch (error, stack) {
      _logger.error(
        'Library',
        'Failed to load favorites ($category)',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load favorites.', cause: error),
      );
    }
  }

  /// Removes a favorite entry from SQLite `favorites` (and unflags
  /// `playlists.is_favorite` when [entityType] is `'playlist'`).
  Future<Result<void>> removeFavorite({
    required String entityType,
    required String entityId,
  }) async {
    try {
      final db = await _databaseHelper.database;
      await db.transaction((txn) async {
        await txn.delete(
          'favorites',
          where: 'entity_type = ? AND entity_id = ?',
          whereArgs: <Object?>[entityType, entityId],
        );
        if (entityType == 'playlist') {
          await txn.update(
            'playlists',
            <String, Object?>{'is_favorite': 0},
            where: 'id = ?',
            whereArgs: <Object?>[entityId],
          );
        }
      });
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Library',
        'Failed to remove favorite $entityType/$entityId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not remove favorite.', cause: error),
      );
    }
  }

  /// Queries tracks in SQLite `tracks` filtered by [filter] and [query],
  /// sorted by [sort], and paginated via [limit] and [offset].
  Future<Result<List<Track>>> getLibraryTracks({
    LibrarySourceFilter filter = LibrarySourceFilter.all,
    LibraryTrackSort sort = LibraryTrackSort.dateAdded,
    String query = '',
    int limit = 100,
    int offset = 0,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final clauses = <String>[];
      final args = <Object?>[];

      switch (filter) {
        case LibrarySourceFilter.all:
          break;
        case LibrarySourceFilter.online:
          clauses.add('source_type IN (?, ?, ?)');
          args.addAll(<Object?>[
            TrackSourceType.youtubeMusic.name,
            TrackSourceType.directUrl.name,
            TrackSourceType.radio.name,
          ]);
        case LibrarySourceFilter.downloaded:
          clauses.add('source_type = ?');
          args.add(TrackSourceType.download.name);
        case LibrarySourceFilter.local:
          clauses.add('source_type = ?');
          args.add(TrackSourceType.local.name);
      }

      final trimmed = query.trim().toLowerCase();
      if (trimmed.isNotEmpty) {
        clauses.add(
          '(LOWER(title) LIKE ? OR LOWER(artist) LIKE ? OR LOWER(COALESCE(album, \'\')) LIKE ?)',
        );
        final pattern = '%$trimmed%';
        args.addAll(<Object?>[pattern, pattern, pattern]);
      }

      final orderBy = switch (sort) {
        LibraryTrackSort.dateAdded => 'created_at_ms DESC',
        LibraryTrackSort.title => 'LOWER(title) ASC',
        LibraryTrackSort.artist => 'LOWER(artist) ASC, LOWER(title) ASC',
        LibraryTrackSort.playCount => 'play_count DESC, last_played_at_ms DESC',
        LibraryTrackSort.duration => 'duration_ms DESC',
      };

      final rows = await db.query(
        'tracks',
        where: clauses.isEmpty ? null : clauses.join(' AND '),
        whereArgs: args.isEmpty ? null : args,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
      );
      return Result.success(
        rows.map(Track.fromSqliteRow).toList(growable: false),
      );
    } catch (error, stack) {
      _logger.error(
        'Library',
        'Failed to query library tracks',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load library tracks.', cause: error),
      );
    }
  }

  /// Queries most played songs ordered by `play_count DESC`.
  Future<Result<List<Track>>> getMostPlayedTracks({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'tracks',
        where: 'play_count > 0',
        orderBy: 'play_count DESC, last_played_at_ms DESC',
        limit: limit,
        offset: offset,
      );
      return Result.success(
        rows.map(Track.fromSqliteRow).toList(growable: false),
      );
    } catch (error, stack) {
      _logger.error(
        'Library',
        'Failed to query most played tracks',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load most played tracks.', cause: error),
      );
    }
  }

  /// Loads chronological listening history from `playback_history` joined with
  /// `tracks`, paginated via [limit] and [offset].
  Future<Result<List<PlaybackHistoryEntry>>> getListeningHistory({
    int limit = 100,
    int offset = 0,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.rawQuery(
        '''
        SELECT ph.id AS history_id,
               ph.played_at_ms,
               ph.duration_played_ms,
               ph.completed,
               t.*
        FROM playback_history ph
        INNER JOIN tracks t ON t.id = ph.track_id
        ORDER BY ph.played_at_ms DESC, ph.id DESC
        LIMIT ? OFFSET ?
        ''',
        <Object?>[limit, offset],
      );
      final entries = rows
          .map(
            (Map<String, Object?> row) => PlaybackHistoryEntry(
              historyId: (row['history_id'] as num).toInt(),
              track: Track.fromSqliteRow(row),
              playedAtMs: (row['played_at_ms'] as num?)?.toInt() ?? 0,
              durationPlayedMs:
                  (row['duration_played_ms'] as num?)?.toInt() ?? 0,
              completed: ((row['completed'] as num?)?.toInt() ?? 0) == 1,
            ),
          )
          .toList(growable: false);
      return Result.success(entries);
    } catch (error, stack) {
      _logger.error(
        'Library',
        'Failed to load listening history',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load listening history.', cause: error),
      );
    }
  }

  /// Deletes a single listening history row by [historyId].
  Future<Result<void>> deleteHistoryEntry(int historyId) async {
    try {
      final db = await _databaseHelper.database;
      await db.delete(
        'playback_history',
        where: 'id = ?',
        whereArgs: <Object?>[historyId],
      );
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Library',
        'Failed to delete history entry $historyId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not delete history entry.', cause: error),
      );
    }
  }

  /// Clears all listening history and resets track play counts.
  Future<Result<int>> clearListeningHistory() =>
      _databaseHelper.clearPlaybackHistory();
}
