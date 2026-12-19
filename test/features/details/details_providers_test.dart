import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/details/presentation/details_providers.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockYouTubeMusicRepository extends Mock
    implements YouTubeMusicRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Details Providers', () {
    late DatabaseHelper dbHelper;
    late _MockYouTubeMusicRepository mockRepo;
    late ProviderContainer container;

    setUp(() {
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      mockRepo = _MockYouTubeMusicRepository();
      container = ProviderContainer(
        overrides: [
          databaseHelperProvider.overrideWithValue(dbHelper),
          youtubeMusicRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await dbHelper.close();
    });

    test(
      'playlistDetailsProvider loads local SQLite playlists and songDetailsProvider resolves local tracks first',
      () async {
        final persistence = QueuePersistenceRepository(
          databaseHelper: dbHelper,
          logger: AppLogger(),
        );
        const localTrack = Track(
          id: 'local_track_1',
          sourceType: TrackSourceType.local,
          title: 'Local Acoustic',
          artist: 'Studio Demo',
          localPath: '/music/acoustic.flac',
          durationMs: 185000,
        );
        final saved = await persistence.saveQueueAsPlaylist(
          name: 'Road Mix',
          tracks: const <Track>[localTrack],
        );
        expect(saved.isSuccess, isTrue);
        final playlistId = saved.valueOrNull!;

        final playlistRes = await container.read(
          playlistDetailsProvider(playlistId).future,
        );
        expect(playlistRes.isSuccess, isTrue);
        expect(playlistRes.valueOrNull!.isLocal, isTrue);
        expect(playlistRes.valueOrNull!.title, 'Road Mix');
        expect(playlistRes.valueOrNull!.tracks.single.id, 'local_track_1');
        verifyNever(() => mockRepo.getPlaylist(any()));

        final songRes = await container.read(
          songDetailsProvider('local_track_1').future,
        );
        expect(songRes.isSuccess, isTrue);
        expect(songRes.valueOrNull!.track.title, 'Local Acoustic');
        verifyNever(() => mockRepo.getSong(any()));
      },
    );
  });
}
