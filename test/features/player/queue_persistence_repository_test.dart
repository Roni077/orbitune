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

    test(
      'updateTrackMetadata backfills artist/duration/codec without adding history and preserves real values',
      () async {
        const initialTrack = Track(
          id: 'yt_backfill_1',
          sourceType: TrackSourceType.youtubeMusic,
          externalId: 'yt_backfill_1',
          title: 'Aaro Ekbar',
          artist: 'Unknown Artist',
          durationMs: 0,
          codec: AudioCodec.unknown,
        );
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        await dbHelper.upsertTrack(initialTrack.toSqliteRow(nowMs: nowMs));

        // Link track into a playlist to verify ON CONFLICT DO UPDATE does not
        // cascade-delete playlist_tracks.
        final db = await dbHelper.database;
        await db.insert('playlists', <String, Object?>{
          'id': 'pl_keep',
          'name': 'Keep Me',
          'description': '',
          'is_smart': 0,
          'is_favorite': 0,
          'created_at_ms': nowMs,
          'updated_at_ms': nowMs,
        });
        await db.insert('playlist_tracks', <String, Object?>{
          'playlist_id': 'pl_keep',
          'track_id': 'yt_backfill_1',
          'position': 0,
          'added_at_ms': nowMs,
        });

        final enriched = initialTrack.copyWith(
          artist: 'Rupam Islam & Fossils',
          durationMs: 405000,
          codec: AudioCodec.ogg,
        );
        final updateRes = await repo.updateTrackMetadata(enriched);
        expect(updateRes.isSuccess, isTrue);

        var rows = await db.query(
          'tracks',
          where: 'id = ?',
          whereArgs: <Object?>['yt_backfill_1'],
        );
        expect(rows.single['artist'], 'Rupam Islam & Fossils');
        expect(rows.single['duration_ms'], 405000);
        expect(rows.single['codec'], 'ogg');
        expect(rows.single['play_count'], 0);

        // No playback_history event was recorded.
        expect(await db.query('playback_history'), isEmpty);
        // Foreign key playlist_tracks row survived.
        expect(await db.query('playlist_tracks'), hasLength(1));

        // Regression guard: later upsert with Unknown Artist/0/unknown keeps
        // previously recovered values.
        final regressed = await repo.updateTrackMetadata(initialTrack);
        expect(regressed.isSuccess, isTrue);

        rows = await db.query(
          'tracks',
          where: 'id = ?',
          whereArgs: <Object?>['yt_backfill_1'],
        );
        expect(rows.single['artist'], 'Rupam Islam & Fossils');
        expect(rows.single['duration_ms'], 405000);
        expect(rows.single['codec'], 'ogg');

        // Normalizing '- Topic' replaces old '- Topic' value cleanly.
        await repo.updateTrackMetadata(
          enriched.copyWith(artist: 'Anupam Roy - Topic'),
        );
        await repo.updateTrackMetadata(enriched.copyWith(artist: 'Anupam Roy'));
        rows = await db.query(
          'tracks',
          where: 'id = ?',
          whereArgs: <Object?>['yt_backfill_1'],
        );
        expect(rows.single['artist'], 'Anupam Roy');
      },
    );
  });
}
