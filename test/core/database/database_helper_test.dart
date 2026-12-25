import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('DatabaseHelper', () {
    late DatabaseHelper helper;

    setUp(() {
      helper = DatabaseHelper(
        logger: AppLogger(),
        databaseFactory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await helper.close();
    });

    test('creates all 11 tables and required indexes', () async {
      final db = await helper.database;
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final names = tables.map((row) => row['name'] as String).toSet();

      for (final expected in DatabaseHelper.tableNames) {
        expect(names, contains(expected));
      }

      final indexes = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE 'idx_%'",
      );
      expect(indexes.length, greaterThanOrEqualTo(10));
    });

    test(
      'tracks play count, cascades foreign keys, and clears histories',
      () async {
        final db = await helper.database;
        const now = 1700000000000;

        await helper.upsertTrack(<String, Object?>{
          'id': 'track_1',
          'source_type': 'local',
          'title': 'Midnight Orbit',
          'artist': 'Orbitune',
          'duration_ms': 210000,
          'is_downloadable': 0,
          'created_at_ms': now,
          'updated_at_ms': now,
        });

        await db.insert('playlists', <String, Object?>{
          'id': 'pl_1',
          'name': 'Favorites Mix',
          'created_at_ms': now,
          'updated_at_ms': now,
        });
        await db.insert('playlist_tracks', <String, Object?>{
          'playlist_id': 'pl_1',
          'track_id': 'track_1',
          'position': 0,
          'added_at_ms': now,
        });

        await helper.recordTrackPlay(
          trackId: 'track_1',
          playedAtMs: now + 1000,
          durationPlayedMs: 120000,
          completed: true,
        );

        final trackRows = await db.query(
          'tracks',
          where: 'id = ?',
          whereArgs: <Object?>['track_1'],
        );
        expect(trackRows.single['play_count'], 1);
        expect(trackRows.single['last_played_at_ms'], now + 1000);

        await db.insert('search_history', <String, Object?>{
          'query': 'ambient synth',
          'filter_type': 'songs',
          'searched_at_ms': now,
        });

        final clearedPlayback = await helper.clearPlaybackHistory();
        expect(clearedPlayback.valueOrNull, 1);
        final updatedTrack = await db.query(
          'tracks',
          where: 'id = ?',
          whereArgs: <Object?>['track_1'],
        );
        expect(updatedTrack.single['play_count'], 0);
        expect(updatedTrack.single['last_played_at_ms'], isNull);

        final clearedSearch = await helper.clearSearchHistory();
        expect(clearedSearch.valueOrNull, 1);

        // Deleting parent playlist must cascade to playlist_tracks.
        await db.delete(
          'playlists',
          where: 'id = ?',
          whereArgs: <Object?>['pl_1'],
        );
        final remainingPlaylistTracks = await db.query('playlist_tracks');
        expect(remainingPlaylistTracks, isEmpty);
      },
    );

    test('executes onUpgrade migrations sequentially from v1 to v2', () async {
      final tempDir = Directory.systemTemp.createTempSync('orbitune_db_mig_');
      final dbPath = PathUtils.join(tempDir.path, 'mig_test.db');

      try {
        final v1 = DatabaseHelper(
          logger: AppLogger(),
          databaseFactory: databaseFactoryFfi,
          databasePath: dbPath,
          schemaVersion: 1,
        );
        await v1.database;
        await v1.close();

        var migratedTo2 = false;
        final v2 = DatabaseHelper(
          logger: AppLogger(),
          databaseFactory: databaseFactoryFfi,
          databasePath: dbPath,
          schemaVersion: 2,
          migrations: <int, DatabaseMigrationStep>{
            2: (Database db) async {
              migratedTo2 = true;
              await db.execute(
                'ALTER TABLE playlists ADD COLUMN custom_note TEXT',
              );
            },
          },
        );
        final upgradedDb = await v2.database;
        expect(migratedTo2, isTrue);

        final cols = await upgradedDb.rawQuery('PRAGMA table_info(playlists)');
        final colNames = cols.map((c) => c['name'] as String).toSet();
        expect(colNames, contains('custom_note'));
        await v2.close();
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'fresh v2 creation omits upgrade log while v1-to-v2 migration logs upgrade',
      () async {
        final freshLogger = AppLogger(debugPrinter: (_) {});
        final freshHelper = DatabaseHelper(
          logger: freshLogger,
          databaseFactory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
          schemaVersion: 2,
        );
        await freshHelper.database;
        await freshHelper.close();

        final freshMessages = freshLogger.entries
            .map((LogEntry e) => e.message)
            .toList();
        expect(freshMessages, contains('Creating Orbitune schema v2'));
        expect(
          freshMessages.any((String m) => m.contains('Upgrading Orbitune')),
          isFalse,
        );

        final tempDir = Directory.systemTemp.createTempSync(
          'orbitune_db_log_mig_',
        );
        final dbPath = PathUtils.join(tempDir.path, 'log_mig_test.db');
        try {
          final v1 = DatabaseHelper(
            logger: AppLogger(debugPrinter: (_) {}),
            databaseFactory: databaseFactoryFfi,
            databasePath: dbPath,
            schemaVersion: 1,
          );
          await v1.database;
          await v1.close();

          final upgradeLogger = AppLogger(debugPrinter: (_) {});
          final v2 = DatabaseHelper(
            logger: upgradeLogger,
            databaseFactory: databaseFactoryFfi,
            databasePath: dbPath,
            schemaVersion: 2,
          );
          await v2.database;
          await v2.close();

          expect(
            upgradeLogger.entries.map((LogEntry e) => e.message),
            contains('Upgrading Orbitune schema from v1 to v2'),
          );
        } finally {
          tempDir.deleteSync(recursive: true);
        }
      },
    );
  });
}
