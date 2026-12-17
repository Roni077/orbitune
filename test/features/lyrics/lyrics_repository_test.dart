import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/lyrics/data/lyrics_repository.dart';
import 'package:orbitune/features/lyrics/domain/lyrics_models.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _MockYtmRepo extends Mock implements YouTubeMusicRepository {}

void main() {
  sqfliteFfiInit();

  group('LyricsRepository', () {
    late DatabaseHelper dbHelper;
    late _MockYtmRepo ytmRepo;
    late Directory tempDir;

    setUp(() async {
      dbHelper = DatabaseHelper(
        logger: AppLogger(),
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      ytmRepo = _MockYtmRepo();
      tempDir = await Directory.systemTemp.createTemp('orbitune_lyrics_test_');
    });

    tearDown(() async {
      await dbHelper.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'loads co-located .lrc sidecar before remote lookup and caches it',
      () async {
        final audioPath = PathUtils.join(tempDir.path, 'nebula.mp3');
        final lrcPath = PathUtils.join(tempDir.path, 'nebula.lrc');
        await File(audioPath).writeAsBytes(const <int>[0, 1, 2]);
        await File(lrcPath).writeAsString('[00:05.00]Orbiting stars\n');

        final repo = LyricsRepository(
          databaseHelper: dbHelper,
          youTubeMusicRepository: ytmRepo,
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.none,
            ],
          ),
          logger: AppLogger(),
        );

        final track = Track(
          id: 'local_1',
          sourceType: TrackSourceType.local,
          title: 'Nebula',
          artist: 'Orbitune',
          localPath: audioPath,
        );

        final res = await repo.loadLyricsForTrack(track);
        expect(res.isSuccess, isTrue);
        final entry = res.valueOrNull;
        expect(entry, isNotNull);
        expect(entry!.source, LyricsSource.lrcSidecar);
        expect(entry.hasSynced, isTrue);
        expect(entry.syncedLrc, contains('Orbiting stars'));
      },
    );

    test(
      'fetches synced LRCLIB lyrics online and falls back to YTM plain text',
      () async {
        final mockClient = MockClient((http.Request req) async {
          if (req.url.path.endsWith('/get') &&
              req.url.queryParameters['track_name'] == 'Synced Song') {
            return http.Response(
              jsonEncode(<String, Object?>{
                'syncedLyrics': '[00:01.00]Hello LRCLIB\n[00:04.00]Line two',
                'plainLyrics': 'Hello LRCLIB\nLine two',
              }),
              200,
            );
          }
          return http.Response('Not found', 404);
        });

        when(
          () => ytmRepo.getLyricsText('yt_plain'),
        ).thenAnswer((_) async => const Result.success('Plain YTM verse'));

        final repo = LyricsRepository(
          databaseHelper: dbHelper,
          youTubeMusicRepository: ytmRepo,
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.wifi,
            ],
          ),
          logger: AppLogger(),
          httpClient: mockClient,
        );

        const syncedTrack = Track(
          id: 'yt_synced',
          sourceType: TrackSourceType.youtubeMusic,
          externalId: 'yt_synced',
          title: 'Synced Song',
          artist: 'Artist',
          durationMs: 180000,
        );

        final lrclibRes = await repo.loadLyricsForTrack(syncedTrack);
        expect(lrclibRes.valueOrNull?.source, LyricsSource.lrclib);
        expect(lrclibRes.valueOrNull?.hasSynced, isTrue);

        const plainTrack = Track(
          id: 'yt_plain',
          sourceType: TrackSourceType.youtubeMusic,
          externalId: 'yt_plain',
          title: 'Plain Song',
          artist: 'Artist',
        );

        final ytmRes = await repo.loadLyricsForTrack(plainTrack);
        expect(ytmRes.valueOrNull?.source, LyricsSource.ytMusic);
        expect(ytmRes.valueOrNull?.hasSynced, isFalse);
        expect(ytmRes.valueOrNull?.plainLyrics, 'Plain YTM verse');
      },
    );

    test('imports custom lyrics and persists clamped sync offset', () async {
      final repo = LyricsRepository(
        databaseHelper: dbHelper,
        youTubeMusicRepository: ytmRepo,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => <ConnectivityResult>[
            ConnectivityResult.none,
          ],
        ),
        logger: AppLogger(),
      );

      const track = Track(
        id: 't_custom',
        sourceType: TrackSourceType.download,
        title: 'Custom',
        artist: 'Artist',
      );

      final imported = await repo.importCustomLyrics(
        track,
        '[00:10.50]Synced line',
      );
      expect(imported.isSuccess, isTrue);
      expect(imported.valueOrNull?.source, LyricsSource.imported);
      expect(imported.valueOrNull?.hasSynced, isTrue);

      final offsetRes = await repo.updateOffsetMs(track.id, 350);
      expect(offsetRes.valueOrNull, 350);

      final reloaded = await repo.loadLyricsForTrack(track);
      expect(reloaded.valueOrNull?.offsetMs, 350);

      final clamped = await repo.updateOffsetMs(track.id, 99999);
      expect(clamped.valueOrNull, 10000);
    });
  });
}
