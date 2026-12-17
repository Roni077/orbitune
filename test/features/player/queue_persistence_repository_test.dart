import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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
  });
}
