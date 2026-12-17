import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/backup_service.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('BackupService', () {
    late DatabaseHelper dbHelper;
    late BackupService backupService;

    setUp(() {
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      backupService = BackupService(databaseHelper: dbHelper, logger: logger);
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test(
      'exports and restores database tables and settings via compute()',
      () async {
        const now = 1700000000000;
        await dbHelper.upsertTrack(<String, Object?>{
          'id': 't_100',
          'source_type': 'local',
          'title': 'Solar Drift',
          'artist': 'Astra',
          'duration_ms': 185000,
          'is_downloadable': 0,
          'created_at_ms': now,
          'updated_at_ms': now,
        });

        final db = await dbHelper.database;
        await db.insert('playlists', <String, Object?>{
          'id': 'p_100',
          'name': 'Late Night',
          'created_at_ms': now,
          'updated_at_ms': now,
        });
        await db.insert('playlist_tracks', <String, Object?>{
          'playlist_id': 'p_100',
          'track_id': 't_100',
          'position': 0,
          'added_at_ms': now,
        });

        final exportResult = await backupService.exportToJson(
          settingsSnapshot: <String, Object?>{'themeMode': 'amoled'},
        );
        expect(exportResult.isSuccess, isTrue);
        final jsonText = exportResult.valueOrNull!;

        // Wipe database before restoring.
        await db.delete('playlist_tracks');
        await db.delete('playlists');
        await db.delete('tracks');

        final restoreResult = await backupService.restoreFromJson(jsonText);
        expect(restoreResult.isSuccess, isTrue);
        expect(restoreResult.valueOrNull!.settings?['themeMode'], 'amoled');

        final restoredTracks = await db.query('tracks');
        final restoredPlaylistTracks = await db.query('playlist_tracks');
        expect(restoredTracks.single['title'], 'Solar Drift');
        expect(restoredPlaylistTracks.single['playlist_id'], 'p_100');
      },
    );

    test(
      'fails fast with ValidationFailure on malformed backup JSON',
      () async {
        final invalidJson = await backupService.restoreFromJson('{not json');
        expect(invalidJson.failureOrNull, isA<ValidationFailure>());

        final missingFields = await backupService.restoreFromJson(
          '{"formatVersion": 1}',
        );
        expect(missingFields.failureOrNull, isA<ValidationFailure>());

        final unsupportedVersion = await backupService.restoreFromJson(
          '{"formatVersion": 99, "exportedAtMs": 1, "tables": {}}',
        );
        expect(unsupportedVersion.failureOrNull, isA<ValidationFailure>());
      },
    );
  });
}
