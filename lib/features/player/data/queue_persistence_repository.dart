import 'dart:convert';

import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:sqflite/sqflite.dart';

/// Restored queue snapshot read from SQLite `queue_state`.
final class RestoredQueueState {
  /// Creates a [RestoredQueueState].
  const RestoredQueueState({
    required this.queue,
    required this.currentIndex,
    required this.position,
  });

  /// Persisted track queue in playback order.
  final List<Track> queue;

  /// Index of the active track (`-1` if empty).
  final int currentIndex;

  /// Last persisted playback offset for the active track.
  final Duration position;
}

/// Persists active playback queues, play counts, history, favorites, and
/// queue-derived playlists in SQLite.
final class QueuePersistenceRepository {
  /// Creates a [QueuePersistenceRepository].
  const QueuePersistenceRepository({
    required this._databaseHelper,
    required this._logger,
  });

  final DatabaseHelper _databaseHelper;
  final AppLogger _logger;

  /// Atomically saves [queue], [currentIndex], and [position] into SQLite
  /// `queue_state`.
  Future<Result<void>> saveQueueState({
    required List<Track> queue,
    required int currentIndex,
    required Duration position,
  }) async {
    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await db.transaction((Transaction txn) async {
        await txn.delete('queue_state');
        for (var i = 0; i < queue.length; i++) {
          final track = queue[i];
          final isCurrent = i == currentIndex;
          await txn.insert('queue_state', <String, Object?>{
            'position': i,
            'track_id': track.id,
            'source_json': jsonEncode(track.toJson()),
            'is_current': isCurrent ? 1 : 0,
            'position_ms': isCurrent ? position.inMilliseconds : 0,
            'updated_at_ms': nowMs,
          });
        }
      });
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'QueuePersistence',
        'Failed to save queue state',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save playback queue state.', cause: error),
      );
    }
  }

  /// Restores the last persisted queue, active index, and playback position.
  Future<Result<RestoredQueueState>> restoreQueueState() async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query('queue_state', orderBy: 'position ASC');
      if (rows.isEmpty) {
        return const Result.success(
          RestoredQueueState(
            queue: <Track>[],
            currentIndex: -1,
            position: Duration.zero,
          ),
        );
      }

      final tracks = <Track>[];
      var savedCurrentIndex = 0;
      String? savedCurrentTrackId;
      var positionMs = 0;

      for (final row in rows) {
        final isCurrentRow = (row['is_current'] as num?)?.toInt() == 1;
        if (isCurrentRow) {
          savedCurrentTrackId = row['track_id'] as String?;
          positionMs = (row['position_ms'] as num?)?.toInt() ?? 0;
        }
        final rawJson = row['source_json'] as String?;
        if (rawJson == null || rawJson.isEmpty) {
          continue;
        }
        final decoded = jsonDecode(rawJson);
        if (decoded is! Map<String, Object?>) {
          continue;
        }
        final track = Track.fromJson(decoded);
        if (isCurrentRow) {
          savedCurrentIndex = tracks.length;
          savedCurrentTrackId ??= track.id;
        }
        tracks.add(track);
      }

      if (tracks.isEmpty) {
        return const Result.success(
          RestoredQueueState(
            queue: <Track>[],
            currentIndex: -1,
            position: Duration.zero,
          ),
        );
      }

      final idMatch = savedCurrentTrackId == null
          ? -1
          : tracks.indexWhere((Track t) => t.id == savedCurrentTrackId);
      final resolvedIndex = idMatch != -1
          ? idMatch
          : savedCurrentIndex.clamp(0, tracks.length - 1);

      return Result.success(
        RestoredQueueState(
          queue: List<Track>.unmodifiable(tracks),
          currentIndex: resolvedIndex,
          position: Duration(milliseconds: positionMs < 0 ? 0 : positionMs),
        ),
      );
    } catch (error, stack) {
      _logger.error(
        'QueuePersistence',
        'Failed to restore queue state',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not restore playback queue.', cause: error),
      );
    }
  }

  /// Persists backfilled track metadata (such as normalized `artist`,
  /// `durationMs`, and `codec`) into SQLite `tracks` via
  /// `ON CONFLICT(id) DO UPDATE` without logging a new play event.
  Future<Result<void>> updateTrackMetadata(Track track) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final res = await _databaseHelper.upsertTrack(
      track.toSqliteRow(nowMs: nowMs),
    );
    if (res case FailureResult<void>(:final failure)) {
      _logger.warning(
        'QueuePersistence',
        'Failed to persist backfilled metadata for ${track.id}: '
            '${failure.message}',
      );
    }
    return res;
  }

  /// Upserts [track] metadata and logs a play event in `playback_history`.
  Future<Result<void>> recordTrackPlay(
    Track track, {
    required int durationPlayedMs,
    required bool completed,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final upsertRes = await _databaseHelper.upsertTrack(
      track.toSqliteRow(nowMs: nowMs),
    );
    if (upsertRes.isFailure) {
      return upsertRes;
    }
    return _databaseHelper.recordTrackPlay(
      trackId: track.id,
      playedAtMs: nowMs,
      durationPlayedMs: durationPlayedMs,
      trackDurationMs: track.durationMs,
      completed: completed,
    );
  }

  /// Increments `play_count` once a listen session crosses the `>= 30s` or
  /// `>= 50%` threshold (or completes).
  Future<Result<void>> markTrackPlayQualified(
    Track track, {
    required int durationPlayedMs,
    required bool completed,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final upsertRes = await _databaseHelper.upsertTrack(
      track.toSqliteRow(nowMs: nowMs),
    );
    if (upsertRes.isFailure) {
      return upsertRes;
    }
    if (!DatabaseHelper.qualifiesForPlayCount(
      durationPlayedMs: durationPlayedMs,
      trackDurationMs: track.durationMs,
      completed: completed,
    )) {
      return const Result.success(null);
    }
    return _databaseHelper.markTrackPlayQualified(
      trackId: track.id,
      playedAtMs: nowMs,
      durationPlayedMs: durationPlayedMs,
      completed: completed,
    );
  }

  /// Returns `true` if [trackId] is currently favorited in SQLite `favorites`
  /// as either `'song'` or `'local_song'`.
  Future<bool> isFavoriteSong(String trackId) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'favorites',
        columns: const <String>['entity_id'],
        where:
            "(entity_type = 'song' OR entity_type = 'local_song') AND entity_id = ?",
        whereArgs: <Object?>[trackId],
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Toggles favorite status for [track] and returns the updated state.
  ///
  /// Uses `entity_type = 'local_song'` for [TrackSourceType.local] items and
  /// `'song'` for all other tracks.
  Future<Result<bool>> toggleFavoriteSong(Track track) async {
    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final currentlyFavorite = await isFavoriteSong(track.id);
      if (currentlyFavorite) {
        await db.delete(
          'favorites',
          where:
              "(entity_type = 'song' OR entity_type = 'local_song') AND entity_id = ?",
          whereArgs: <Object?>[track.id],
        );
        return const Result.success(false);
      }

      final entityType = track.sourceType == TrackSourceType.local
          ? 'local_song'
          : 'song';
      await _databaseHelper.upsertTrack(track.toSqliteRow(nowMs: nowMs));
      await db.insert('favorites', <String, Object?>{
        'entity_type': entityType,
        'entity_id': track.id,
        'title': track.title,
        'subtitle': track.artist,
        'artwork_url': track.artworkUrl,
        'metadata_json': jsonEncode(track.toJson()),
        'created_at_ms': nowMs,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return const Result.success(true);
    } catch (error, stack) {
      _logger.error(
        'QueuePersistence',
        'Failed to toggle favorite song',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not update favorites.', cause: error),
      );
    }
  }

  /// Saves [tracks] as a new playlist named [name] inside an SQLite
  /// transaction.
  Future<Result<String>> saveQueueAsPlaylist({
    required String name,
    required List<Track> tracks,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Result.failure(
        ValidationFailure('Playlist name cannot be empty.'),
      );
    }
    if (tracks.isEmpty) {
      return const Result.failure(
        ValidationFailure('Cannot save an empty queue as a playlist.'),
      );
    }

    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final playlistId = 'pl_$nowMs';

      await db.transaction((Transaction txn) async {
        await txn.insert('playlists', <String, Object?>{
          'id': playlistId,
          'name': trimmed,
          'description': 'Saved from playback queue',
          'is_smart': 0,
          'is_favorite': 0,
          'created_at_ms': nowMs,
          'updated_at_ms': nowMs,
        });

        for (var i = 0; i < tracks.length; i++) {
          final track = tracks[i];
          await DatabaseHelper.upsertTrackOnExecutor(
            txn,
            track.toSqliteRow(nowMs: nowMs),
          );
          await txn.insert('playlist_tracks', <String, Object?>{
            'playlist_id': playlistId,
            'track_id': track.id,
            'position': i,
            'added_at_ms': nowMs,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      });
      return Result.success(playlistId);
    } catch (error, stack) {
      _logger.error(
        'QueuePersistence',
        'Failed to save queue as playlist',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save queue as playlist.', cause: error),
      );
    }
  }
}
