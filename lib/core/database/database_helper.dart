import 'dart:async';

import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:sqflite/sqflite.dart';

/// Callback describing an incremental SQLite schema migration step.
typedef DatabaseMigrationStep = Future<void> Function(Database db);

/// Versioned SQLite database manager for Orbitune.
///
/// Supports injectable [databaseFactory] and [databasePath] so unit tests can
/// run against `sqflite_common_ffi` in memory or temporary directories.
final class DatabaseHelper {
  /// Creates a [DatabaseHelper].
  DatabaseHelper({
    required this._logger,
    this._databaseFactory,
    this._databasePath,
    this._schemaVersion = AppConstants.databaseSchemaVersion,
    Map<int, DatabaseMigrationStep>? migrations,
  }) : _migrations = migrations ?? defaultMigrations;

  /// Built-in incremental migrations executed during `onUpgrade`.
  static final Map<int, DatabaseMigrationStep> defaultMigrations =
      <int, DatabaseMigrationStep>{2: _migrateV1ToV2};

  static Future<void> _migrateV1ToV2(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(playlists)');
    final colNames = cols.map((row) => row['name'] as String?).toSet();
    if (!colNames.contains('is_pinned')) {
      await db.execute(
        'ALTER TABLE playlists ADD COLUMN is_pinned INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!colNames.contains('collection_tag')) {
      await db.execute('ALTER TABLE playlists ADD COLUMN collection_tag TEXT');
    }
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_playlists_pinned '
      'ON playlists(is_pinned DESC, updated_at_ms DESC)',
    );
  }

  final AppLogger _logger;
  final DatabaseFactory? _databaseFactory;
  final String? _databasePath;
  final int _schemaVersion;
  final Map<int, DatabaseMigrationStep> _migrations;

  Database? _database;
  Future<Database>? _openingDatabase;

  /// Names of all 11 core SQLite tables owned by Orbitune.
  static const List<String> tableNames = <String>[
    'tracks',
    'favorites',
    'playlists',
    'playlist_tracks',
    'playback_history',
    'queue_state',
    'search_history',
    'downloads',
    'radio_stations',
    'lyrics_cache',
    'equalizer_profiles',
  ];

  /// Returns an open, migrated [Database] instance.
  Future<Database> get database {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return Future<Database>.value(existing);
    }
    return _openingDatabase ??= _openDatabase();
  }

  Future<Database> _openDatabase() async {
    try {
      final factory = _databaseFactory ?? databaseFactory;
      final path = _databasePath ?? await _resolveDefaultPath(factory);

      final opened = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: _schemaVersion,
          onConfigure: _onConfigure,
          onCreate: _onCreate,
          onUpgrade: (Database db, int oldVersion, int newVersion) =>
              _onUpgrade(db, oldVersion, newVersion),
        ),
      );
      _database = opened;
      return opened;
    } finally {
      _openingDatabase = null;
    }
  }

  Future<String> _resolveDefaultPath(DatabaseFactory factory) async {
    final dir = await factory.getDatabasesPath();
    return PathUtils.join(dir, AppConstants.databaseFileName);
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    _logger.info('Database', 'Creating Orbitune schema v$version');
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE tracks (
        id TEXT PRIMARY KEY,
        source_type TEXT NOT NULL,
        external_id TEXT,
        title TEXT NOT NULL,
        artist TEXT NOT NULL,
        album TEXT,
        album_id TEXT,
        artist_id TEXT,
        duration_ms INTEGER NOT NULL DEFAULT 0,
        artwork_url TEXT,
        local_path TEXT,
        file_size_bytes INTEGER,
        codec TEXT,
        bitrate_kbps INTEGER,
        replay_gain_db REAL,
        is_downloadable INTEGER NOT NULL DEFAULT 0,
        play_count INTEGER NOT NULL DEFAULT 0,
        last_played_at_ms INTEGER,
        created_at_ms INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE favorites (
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        title TEXT NOT NULL,
        subtitle TEXT,
        artwork_url TEXT,
        metadata_json TEXT,
        created_at_ms INTEGER NOT NULL,
        PRIMARY KEY (entity_type, entity_id)
      )
    ''');

    batch.execute('''
      CREATE TABLE playlists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        artwork_path TEXT,
        is_smart INTEGER NOT NULL DEFAULT 0,
        smart_rule_json TEXT,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        collection_tag TEXT,
        created_at_ms INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE playlist_tracks (
        playlist_id TEXT NOT NULL,
        track_id TEXT NOT NULL,
        position INTEGER NOT NULL,
        added_at_ms INTEGER NOT NULL,
        PRIMARY KEY (playlist_id, track_id),
        FOREIGN KEY (playlist_id) REFERENCES playlists(id) ON DELETE CASCADE,
        FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE playback_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        track_id TEXT NOT NULL,
        played_at_ms INTEGER NOT NULL,
        duration_played_ms INTEGER NOT NULL DEFAULT 0,
        completed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE queue_state (
        position INTEGER PRIMARY KEY,
        track_id TEXT NOT NULL,
        source_json TEXT NOT NULL,
        is_current INTEGER NOT NULL DEFAULT 0,
        position_ms INTEGER NOT NULL DEFAULT 0,
        updated_at_ms INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE search_history (
        query TEXT PRIMARY KEY,
        filter_type TEXT NOT NULL DEFAULT 'all',
        searched_at_ms INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE downloads (
        id TEXT PRIMARY KEY,
        track_id TEXT NOT NULL,
        source_url TEXT NOT NULL,
        local_path TEXT NOT NULL,
        status TEXT NOT NULL,
        bytes_received INTEGER NOT NULL DEFAULT 0,
        total_bytes INTEGER NOT NULL DEFAULT 0,
        sha256 TEXT,
        error_message TEXT,
        created_at_ms INTEGER NOT NULL,
        updated_at_ms INTEGER NOT NULL,
        FOREIGN KEY (track_id) REFERENCES tracks(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE radio_stations (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        stream_url TEXT NOT NULL,
        category TEXT,
        artwork_url TEXT,
        country TEXT,
        codec TEXT,
        bitrate_kbps INTEGER,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        is_custom INTEGER NOT NULL DEFAULT 1,
        created_at_ms INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE lyrics_cache (
        track_key TEXT PRIMARY KEY,
        synced_lrc TEXT,
        plain_lyrics TEXT,
        source TEXT NOT NULL,
        offset_ms INTEGER NOT NULL DEFAULT 0,
        updated_at_ms INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE equalizer_profiles (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        is_preset INTEGER NOT NULL DEFAULT 0,
        bands_json TEXT NOT NULL,
        bass_boost INTEGER NOT NULL DEFAULT 0,
        virtualizer INTEGER NOT NULL DEFAULT 0,
        treble_db REAL NOT NULL DEFAULT 0.0,
        balance REAL NOT NULL DEFAULT 0.0,
        loudness_gain_mb INTEGER NOT NULL DEFAULT 0,
        updated_at_ms INTEGER NOT NULL
      )
    ''');

    batch.execute('CREATE INDEX idx_tracks_source_type ON tracks(source_type)');
    batch.execute(
      'CREATE INDEX idx_tracks_last_played ON tracks(last_played_at_ms DESC)',
    );
    batch.execute(
      'CREATE INDEX idx_tracks_play_count ON tracks(play_count DESC)',
    );
    batch.execute(
      'CREATE INDEX idx_favorites_type ON favorites(entity_type, created_at_ms DESC)',
    );
    batch.execute(
      'CREATE INDEX idx_playlist_tracks_order ON playlist_tracks(playlist_id, position)',
    );
    batch.execute(
      'CREATE INDEX idx_playlists_pinned ON playlists(is_pinned DESC, updated_at_ms DESC)',
    );
    batch.execute(
      'CREATE INDEX idx_playback_history_played ON playback_history(played_at_ms DESC)',
    );
    batch.execute(
      'CREATE INDEX idx_playback_history_track ON playback_history(track_id)',
    );
    batch.execute(
      'CREATE INDEX idx_search_history_time ON search_history(searched_at_ms DESC)',
    );
    batch.execute('CREATE INDEX idx_downloads_status ON downloads(status)');
    batch.execute(
      'CREATE INDEX idx_radio_category ON radio_stations(category)',
    );

    await batch.commit(noResult: true);

    if (version > 1) {
      await _onUpgrade(db, 1, version, logUpgrade: false);
    }
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion, {
    bool logUpgrade = true,
  }) async {
    if (logUpgrade) {
      _logger.info(
        'Database',
        'Upgrading Orbitune schema from v$oldVersion to v$newVersion',
      );
    }
    for (var target = oldVersion + 1; target <= newVersion; target++) {
      final step = _migrations[target];
      if (step != null) {
        await step(db);
      }
    }
  }

  /// Inserts or updates a track row in `tracks` without triggering `ON DELETE
  /// CASCADE` on referencing tables (`playlist_tracks`, `playback_history`,
  /// `downloads`).
  Future<Result<void>> upsertTrack(Map<String, Object?> trackRow) async {
    try {
      final db = await database;
      await upsertTrackOnExecutor(db, trackRow);
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to upsert track',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save track metadata.', cause: error),
      );
    }
  }

  /// Inserts or updates a track row inside an existing [DatabaseExecutor]
  /// (`Database` or `Transaction`) using `ON CONFLICT(id) DO UPDATE` so foreign
  /// keys never cascade-delete existing playlist or history rows.
  static Future<void> upsertTrackOnExecutor(
    DatabaseExecutor executor,
    Map<String, Object?> trackRow,
  ) async {
    await executor.rawInsert(
      '''
      INSERT INTO tracks (
        id, source_type, external_id, title, artist, album, album_id, artist_id,
        duration_ms, artwork_url, local_path, file_size_bytes, codec,
        bitrate_kbps, replay_gain_db, is_downloadable, play_count,
        last_played_at_ms, created_at_ms, updated_at_ms
      ) VALUES (
        ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
      )
      ON CONFLICT(id) DO UPDATE SET
        source_type = excluded.source_type,
        external_id = COALESCE(excluded.external_id, tracks.external_id),
        title = excluded.title,
        artist = CASE
          WHEN TRIM(excluded.artist) != ''
            AND LOWER(TRIM(excluded.artist)) != 'unknown artist'
            THEN excluded.artist
          WHEN TRIM(tracks.artist) != ''
            AND LOWER(TRIM(tracks.artist)) != 'unknown artist'
            THEN tracks.artist
          ELSE excluded.artist
        END,
        album = COALESCE(excluded.album, tracks.album),
        album_id = COALESCE(excluded.album_id, tracks.album_id),
        artist_id = COALESCE(excluded.artist_id, tracks.artist_id),
        duration_ms = CASE
          WHEN excluded.duration_ms > 0 THEN excluded.duration_ms
          ELSE tracks.duration_ms
        END,
        artwork_url = COALESCE(excluded.artwork_url, tracks.artwork_url),
        local_path = COALESCE(excluded.local_path, tracks.local_path),
        file_size_bytes = COALESCE(excluded.file_size_bytes, tracks.file_size_bytes),
        codec = CASE
          WHEN excluded.codec != 'unknown' THEN excluded.codec
          ELSE tracks.codec
        END,
        bitrate_kbps = COALESCE(excluded.bitrate_kbps, tracks.bitrate_kbps),
        replay_gain_db = COALESCE(excluded.replay_gain_db, tracks.replay_gain_db),
        is_downloadable = excluded.is_downloadable,
        play_count = MAX(tracks.play_count, excluded.play_count),
        last_played_at_ms = COALESCE(
          excluded.last_played_at_ms,
          tracks.last_played_at_ms
        ),
        updated_at_ms = excluded.updated_at_ms
      ''',
      <Object?>[
        trackRow['id'],
        trackRow['source_type'],
        trackRow['external_id'],
        trackRow['title'],
        trackRow['artist'],
        trackRow['album'],
        trackRow['album_id'],
        trackRow['artist_id'],
        trackRow['duration_ms'] ?? 0,
        trackRow['artwork_url'],
        trackRow['local_path'],
        trackRow['file_size_bytes'],
        trackRow['codec'],
        trackRow['bitrate_kbps'],
        trackRow['replay_gain_db'],
        trackRow['is_downloadable'] ?? 0,
        trackRow['play_count'] ?? 0,
        trackRow['last_played_at_ms'],
        trackRow['created_at_ms'] ?? 0,
        trackRow['updated_at_ms'] ?? 0,
      ],
    );
  }

  /// Returns whether a listen session qualifies to increment `play_count`
  /// (`completed` or `>= 30s` or `>= 50%` of [trackDurationMs]).
  static bool qualifiesForPlayCount({
    required int durationPlayedMs,
    required int trackDurationMs,
    required bool completed,
  }) {
    if (completed) {
      return true;
    }
    if (durationPlayedMs >= AppConstants.playCountMinListenMs) {
      return true;
    }
    if (trackDurationMs > 0 && durationPlayedMs * 2 >= trackDurationMs) {
      return true;
    }
    return false;
  }

  /// Records a playback event and increments the track's play count atomically
  /// when the listen threshold (`>= 30s`, `>= 50%`, or completed) is met.
  Future<Result<void>> recordTrackPlay({
    required String trackId,
    required int playedAtMs,
    int durationPlayedMs = 0,
    int? trackDurationMs,
    bool completed = false,
  }) async {
    try {
      final db = await database;
      await db.transaction((txn) async {
        var effectiveDurationMs = trackDurationMs ?? 0;
        if (effectiveDurationMs <= 0) {
          final rows = await txn.query(
            'tracks',
            columns: const <String>['duration_ms'],
            where: 'id = ?',
            whereArgs: <Object?>[trackId],
            limit: 1,
          );
          if (rows.isNotEmpty) {
            effectiveDurationMs =
                (rows.first['duration_ms'] as num?)?.toInt() ?? 0;
          }
        }
        final incrementCount = qualifiesForPlayCount(
          durationPlayedMs: durationPlayedMs,
          trackDurationMs: effectiveDurationMs,
          completed: completed,
        );

        await txn.insert('playback_history', <String, Object?>{
          'track_id': trackId,
          'played_at_ms': playedAtMs,
          'duration_played_ms': durationPlayedMs,
          'completed': completed ? 1 : 0,
        });
        await txn.rawUpdate(
          '''
          UPDATE tracks
          SET play_count = play_count + ?,
              last_played_at_ms = ?,
              updated_at_ms = ?
          WHERE id = ?
          ''',
          <Object?>[incrementCount ? 1 : 0, playedAtMs, playedAtMs, trackId],
        );
      });
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to record track play',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not record playback history.', cause: error),
      );
    }
  }

  /// Increments `play_count` for [trackId] and updates the latest history row
  /// when the listen threshold (`>= 30s` or `>= 50%`) is reached mid-play.
  Future<Result<void>> markTrackPlayQualified({
    required String trackId,
    required int playedAtMs,
    required int durationPlayedMs,
    required bool completed,
  }) async {
    try {
      final db = await database;
      await db.transaction((txn) async {
        await txn.rawUpdate(
          '''
          UPDATE tracks
          SET play_count = play_count + 1,
              last_played_at_ms = ?,
              updated_at_ms = ?
          WHERE id = ?
          ''',
          <Object?>[playedAtMs, playedAtMs, trackId],
        );
        await txn.rawUpdate(
          '''
          UPDATE playback_history
          SET duration_played_ms = MAX(duration_played_ms, ?),
              completed = MAX(completed, ?)
          WHERE id = (
            SELECT id FROM playback_history
            WHERE track_id = ?
            ORDER BY played_at_ms DESC, id DESC
            LIMIT 1
          )
          ''',
          <Object?>[durationPlayedMs, completed ? 1 : 0, trackId],
        );
      });
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to update qualified play count',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not update play count.', cause: error),
      );
    }
  }

  /// Clears all rows from `playback_history` and resets track play timestamps.
  Future<Result<int>> clearPlaybackHistory() async {
    try {
      final db = await database;
      final deleted = await db.transaction((txn) async {
        final count = await txn.delete('playback_history');
        await txn.rawUpdate(
          'UPDATE tracks SET last_played_at_ms = NULL, play_count = 0',
        );
        return count;
      });
      _logger.info('Database', 'Cleared $deleted playback history entries');
      return Result.success(deleted);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to clear playback history',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not clear playback history.', cause: error),
      );
    }
  }

  /// Clears all entries from `search_history`.
  Future<Result<int>> clearSearchHistory() async {
    try {
      final db = await database;
      final deleted = await db.delete('search_history');
      _logger.info('Database', 'Cleared $deleted search history entries');
      return Result.success(deleted);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to clear search history',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not clear search history.', cause: error),
      );
    }
  }

  /// Records or refreshes a search [query] in `search_history`.
  Future<Result<void>> recordSearchQuery(
    String query, {
    String filterType = 'all',
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const Result.success(null);
    }
    try {
      final db = await database;
      await db.insert('search_history', <String, Object?>{
        'query': trimmed,
        'filter_type': filterType,
        'searched_at_ms': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to save search query',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save search history.', cause: error),
      );
    }
  }

  /// Returns recent search queries ordered from newest to oldest.
  Future<Result<List<String>>> getRecentSearchQueries({int limit = 20}) async {
    try {
      final db = await database;
      final rows = await db.query(
        'search_history',
        columns: const <String>['query'],
        orderBy: 'searched_at_ms DESC',
        limit: limit,
      );
      final queries = rows
          .map((Map<String, Object?> row) => row['query'])
          .whereType<String>()
          .toList(growable: false);
      return Result.success(queries);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to load search history',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load search history.', cause: error),
      );
    }
  }

  /// Deletes a single [query] entry from `search_history`.
  Future<Result<void>> deleteSearchQuery(String query) async {
    try {
      final db = await database;
      await db.delete(
        'search_history',
        where: 'query = ?',
        whereArgs: <Object?>[query],
      );
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to delete search query',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not remove search query.', cause: error),
      );
    }
  }

  /// Returns a track row from `tracks` matching [trackId], if stored locally.
  Future<Map<String, Object?>?> getTrackById(String trackId) async {
    try {
      final db = await database;
      final rows = await db.query(
        'tracks',
        where: 'id = ?',
        whereArgs: <Object?>[trackId],
        limit: 1,
      );
      return rows.isEmpty ? null : rows.first;
    } catch (_) {
      return null;
    }
  }

  /// Queries recently played track rows ordered by `last_played_at_ms DESC`.
  Future<List<Map<String, Object?>>> getRecentlyPlayedTracks({
    int limit = 20,
  }) async {
    try {
      final db = await database;
      return await db.query(
        'tracks',
        where: 'last_played_at_ms IS NOT NULL',
        orderBy: 'last_played_at_ms DESC',
        limit: limit,
      );
    } catch (_) {
      return const <Map<String, Object?>>[];
    }
  }

  /// Queries recently added track rows ordered by `created_at_ms DESC`.
  Future<List<Map<String, Object?>>> getRecentlyAddedTracks({
    int limit = 20,
  }) async {
    try {
      final db = await database;
      return await db.query(
        'tracks',
        orderBy: 'created_at_ms DESC',
        limit: limit,
      );
    } catch (_) {
      return const <Map<String, Object?>>[];
    }
  }

  /// Queries favorite items optionally filtered by [entityType].
  Future<List<Map<String, Object?>>> getFavoritesByType({
    String? entityType,
    int limit = 30,
  }) async {
    try {
      final db = await database;
      return await db.query(
        'favorites',
        where: entityType == null ? null : 'entity_type = ?',
        whereArgs: entityType == null ? null : <Object?>[entityType],
        orderBy: 'created_at_ms DESC',
        limit: limit,
      );
    } catch (_) {
      return const <Map<String, Object?>>[];
    }
  }

  /// Returns `true` when `(entityType, entityId)` is stored in `favorites`.
  Future<bool> isEntityFavorite({
    required String entityType,
    required String entityId,
  }) async {
    try {
      final db = await database;
      final rows = await db.query(
        'favorites',
        columns: const <String>['entity_id'],
        where: 'entity_type = ? AND entity_id = ?',
        whereArgs: <Object?>[entityType, entityId],
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Toggles favorite status for a song, artist, album, or playlist entity.
  Future<Result<bool>> toggleFavoriteEntity({
    required String entityType,
    required String entityId,
    required String title,
    String? subtitle,
    String? artworkUrl,
    String? metadataJson,
  }) async {
    try {
      final db = await database;
      final exists = await isEntityFavorite(
        entityType: entityType,
        entityId: entityId,
      );
      if (exists) {
        await db.delete(
          'favorites',
          where: 'entity_type = ? AND entity_id = ?',
          whereArgs: <Object?>[entityType, entityId],
        );
        return const Result.success(false);
      }

      await db.insert('favorites', <String, Object?>{
        'entity_type': entityType,
        'entity_id': entityId,
        'title': title,
        'subtitle': subtitle,
        'artwork_url': artworkUrl,
        'metadata_json': metadataJson,
        'created_at_ms': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return const Result.success(true);
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to toggle favorite $entityType/$entityId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not update favorites.', cause: error),
      );
    }
  }

  /// Loads a local SQLite playlist and its ordered track rows, or `null` if
  /// not found.
  Future<
    Result<
      ({Map<String, Object?> playlist, List<Map<String, Object?>> tracks})?
    >
  >
  getLocalPlaylistWithTracks(String playlistId) async {
    try {
      final db = await database;
      final playlists = await db.query(
        'playlists',
        where: 'id = ?',
        whereArgs: <Object?>[playlistId],
        limit: 1,
      );
      if (playlists.isEmpty) {
        return const Result.success(null);
      }
      final trackRows = await db.rawQuery(
        '''
        SELECT t.*
        FROM playlist_tracks pt
        INNER JOIN tracks t ON t.id = pt.track_id
        WHERE pt.playlist_id = ?
        ORDER BY pt.position ASC
        ''',
        <Object?>[playlistId],
      );
      return Result.success((playlist: playlists.first, tracks: trackRows));
    } catch (error, stack) {
      _logger.error(
        'Database',
        'Failed to load local playlist $playlistId',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load local playlist.', cause: error),
      );
    }
  }

  /// Closes the active database connection if open.
  Future<void> close() async {
    final opening = _openingDatabase;
    if (opening != null) {
      try {
        await opening;
      } catch (_) {}
    }
    final existing = _database;
    _database = null;
    if (existing != null && existing.isOpen) {
      await existing.close();
    }
  }
}
