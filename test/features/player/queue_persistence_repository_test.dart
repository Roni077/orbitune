import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dual_audio_playback_engine_test.dart';
import 'orbitune_audio_handler_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('QueuePersistenceRepository (SQLite)', () {
    late DatabaseHelper dbHelper;
    late QueuePersistenceRepository repo;

    setUp(() {
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      repo = QueuePersistenceRepository(
        databaseHelper: dbHelper,
        logger: logger,
      );
    });

    tearDown(() => dbHelper.close());

    const tracks = <Track>[
      Track(
        id: 'q1',
        sourceType: TrackSourceType.directUrl,
        title: 'First',
        artist: 'One',
        durationMs: 120000,
        streamUri: 'https://example.com/1.mp3',
      ),
      Track(
        id: 'q2',
        sourceType: TrackSourceType.directUrl,
        title: 'Second',
        artist: 'Two',
        durationMs: 180000,
        streamUri: 'https://example.com/2.mp3',
      ),
    ];

    test(
      'persists and restores queue state, active index, and playback position',
      () async {
        final saveRes = await repo.saveQueueState(
          queue: tracks,
          currentIndex: 1,
          position: const Duration(seconds: 42),
        );
        expect(saveRes.isSuccess, isTrue);

        final restored = await repo.restoreQueueState();
        expect(restored.isSuccess, isTrue);
        final value = restored.valueOrNull!;
        expect(value.queue.length, 2);
        expect(value.queue[1].id, 'q2');
        expect(value.currentIndex, 1);
        expect(value.position, const Duration(seconds: 42));
      },
    );

    test(
      'records play count, playback history, favorites, and saves queue as playlist',
      () async {
        await repo.recordTrackPlay(
          tracks.first,
          durationPlayedMs: 90000,
          completed: true,
        );
        final db = await dbHelper.database;
        final trackRows = await db.query(
          'tracks',
          where: 'id = ?',
          whereArgs: <Object?>['q1'],
        );
        expect(trackRows.single['play_count'], 1);

        final historyRows = await db.query('playback_history');
        expect(historyRows.length, 1);

        expect(await repo.isFavoriteSong('q1'), isFalse);
        final favOn = await repo.toggleFavoriteSong(tracks.first);
        expect(favOn.valueOrNull, isTrue);
        expect(await repo.isFavoriteSong('q1'), isTrue);

        final favOff = await repo.toggleFavoriteSong(tracks.first);
        expect(favOff.valueOrNull, isFalse);

        final playlistRes = await repo.saveQueueAsPlaylist(
          name: 'Late Night Mix',
          tracks: tracks,
        );
        expect(playlistRes.isSuccess, isTrue);
        final plTracks = await db.query(
          'playlist_tracks',
          where: 'playlist_id = ?',
          whereArgs: <Object?>[playlistRes.valueOrNull],
        );
        expect(plTracks.length, 2);
      },
    );

    test('persists queue across DB reopen after v1->v2 migration', () async {
      final tempDir = await Directory.systemTemp.createTemp('orbitune_reopen_');
      addTearDown(() => tempDir.delete(recursive: true));
      final dbPath = '${tempDir.path}/reopen.db';
      final audioFile = File('${tempDir.path}/offline.mp3');
      await audioFile.writeAsBytes(const <int>[0x49, 0x44, 0x33]);
      final logger = AppLogger();

      final v1 = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: dbPath,
        schemaVersion: 1,
      );
      await v1.database;
      await v1.close();

      final db1 = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: dbPath,
      );
      final h1 = createOrbituneAudioHandler(
        databaseHelper: db1,
        logger: logger,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => <ConnectivityResult>[
            ConnectivityResult.wifi,
          ],
        ),
        sessionAdapter: FakeAudioSessionAdapter(),
        cacheDirectoryProvider: () async => tempDir,
        playerFactory: (_) => FakeAudioEnginePlayer(),
      );
      final playRes = await h1.playTracks(<Track>[
        Track(
          id: 'offline_1',
          sourceType: TrackSourceType.local,
          title: 'Offline Synthwave',
          artist: 'Orbitune',
          durationMs: 180000,
          localPath: audioFile.path,
        ),
      ]);
      expect(playRes.isSuccess, isTrue);
      await h1.handleAppBackgrounded();
      await h1.disposeHandler();
      await db1.close();

      final db2 = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: dbPath,
      );
      addTearDown(db2.close);
      final h2 = createOrbituneAudioHandler(
        databaseHelper: db2,
        logger: logger,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => const <ConnectivityResult>[],
        ),
        sessionAdapter: FakeAudioSessionAdapter(),
        cacheDirectoryProvider: () async => tempDir,
        playerFactory: (_) => FakeAudioEnginePlayer(),
      );
      addTearDown(h2.disposeHandler);

      await h2.restorePersistedQueueIfEmpty();
      expect(h2.currentSnapshot.currentTrack?.title, 'Offline Synthwave');

      final rows = await (await db2.database).query('queue_state');
      expect(rows.length, 1);
    });

    test(
      'restores active track index by track_id even when an earlier row is invalid',
      () async {
        final saveRes = await repo.saveQueueState(
          queue: tracks,
          currentIndex: 1,
          position: const Duration(seconds: 15),
        );
        expect(saveRes.isSuccess, isTrue);

        // Corrupt the first row so its JSON is skipped on restore.
        final db = await dbHelper.database;
        await db.update(
          'queue_state',
          <String, Object?>{'source_json': ''},
          where: 'position = ?',
          whereArgs: <Object?>[0],
        );

        final restored = await repo.restoreQueueState();
        expect(restored.isSuccess, isTrue);
        final value = restored.valueOrNull!;
        expect(value.queue.length, 1);
        expect(value.queue[0].id, 'q2');
        expect(value.currentIndex, 0);
        expect(value.position, const Duration(seconds: 15));
      },
    );
  });
}
