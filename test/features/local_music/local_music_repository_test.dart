import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/local_music/data/local_music_repository.dart';
import 'package:orbitune/features/local_music/data/local_music_scanner.dart';
import 'package:orbitune/features/local_music/domain/local_music_models.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeLocalMediaScanner implements LocalMediaScanner {
  _FakeLocalMediaScanner({required this.mediaStoreResult});

  Result<List<LocalAudioCandidate>> mediaStoreResult;

  @override
  Future<Result<List<LocalAudioCandidate>>> scanDirectory(
    String directoryPath,
  ) => MethodChannelLocalMediaScanner().scanDirectory(directoryPath);

  @override
  Future<Result<List<LocalAudioCandidate>>> scanMediaStore() async =>
      mediaStoreResult;
}

/// Builds a valid minimal ID3v2.3 MP3 file with TIT2, TPE1, TALB, USLT, and
/// TXXX (REPLAYGAIN_TRACK_GAIN) frames plus a dummy MPEG frame header.
Uint8List _buildTaggedMp3Bytes({
  required String title,
  required String artist,
  required String album,
  required String lyrics,
  required String replayGain,
  int frameRepeat = 1,
}) {
  Uint8List textFrame(String frameId, String value) {
    final textBytes = utf8.encode(value);
    final payload = <int>[3, ...textBytes]; // UTF-8 encoding byte (3)
    final size = payload.length;
    return Uint8List.fromList(<int>[
      ...ascii.encode(frameId),
      (size >> 24) & 0xFF,
      (size >> 16) & 0xFF,
      (size >> 8) & 0xFF,
      size & 0xFF,
      0,
      0,
      ...payload,
    ]);
  }

  Uint8List usltFrame(String text) {
    final textBytes = utf8.encode(text);
    final payload = <int>[3, ...ascii.encode('eng'), 0, ...textBytes];
    final size = payload.length;
    return Uint8List.fromList(<int>[
      ...ascii.encode('USLT'),
      (size >> 24) & 0xFF,
      (size >> 16) & 0xFF,
      (size >> 8) & 0xFF,
      size & 0xFF,
      0,
      0,
      ...payload,
    ]);
  }

  Uint8List txxxFrame(String key, String value) {
    final payload = <int>[3, ...utf8.encode(key), 0, ...utf8.encode(value)];
    final size = payload.length;
    return Uint8List.fromList(<int>[
      ...ascii.encode('TXXX'),
      (size >> 24) & 0xFF,
      (size >> 16) & 0xFF,
      (size >> 8) & 0xFF,
      size & 0xFF,
      0,
      0,
      ...payload,
    ]);
  }

  final frames = <int>[
    ...textFrame('TIT2', title),
    ...textFrame('TPE1', artist),
    ...textFrame('TALB', album),
    ...usltFrame(lyrics),
    ...txxxFrame('REPLAYGAIN_TRACK_GAIN', replayGain),
  ];

  // Synchsafe 28-bit integer size for ID3v2 header.
  final tagSize = frames.length;
  final header = <int>[
    ...ascii.encode('ID3'),
    3,
    0,
    0,
    (tagSize >> 21) & 0x7F,
    (tagSize >> 14) & 0x7F,
    (tagSize >> 7) & 0x7F,
    tagSize & 0x7F,
  ];

  final mpegDummy = <int>[];
  for (var i = 0; i < frameRepeat; i++) {
    final frame = List<int>.filled(418, 0)
      ..[0] = 0xFF
      ..[1] = 0xFB
      ..[2] = 0x90
      ..[3] = 0x00;
    mpegDummy.addAll(frame);
  }

  return Uint8List.fromList(<int>[...header, ...frames, ...mpegDummy]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('LocalMusicRepository', () {
    late Directory tempDir;
    late DatabaseHelper dbHelper;
    late _FakeLocalMediaScanner scanner;
    late LocalMusicRepository repo;
    late QueuePersistenceRepository persistence;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('orbitune_local_test_');
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      scanner = _FakeLocalMediaScanner(
        mediaStoreResult: const Result.success(<LocalAudioCandidate>[]),
      );
      repo = LocalMusicRepository(
        databaseHelper: dbHelper,
        scanner: scanner,
        logger: logger,
        cacheDirectoryProvider: () async => tempDir,
      );
      persistence = QueuePersistenceRepository(
        databaseHelper: dbHelper,
        logger: logger,
      );
    });

    tearDown(() async {
      await dbHelper.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'scans MediaStore, extracts ID3/lyrics/ReplayGain tags, groups folders via package:path, and sorts all 5 modes',
      () async {
        final rockDir = Directory(PathUtils.join(tempDir.path, 'Rock'))
          ..createSync(recursive: true);
        final chillDir = Directory(PathUtils.join(tempDir.path, 'Chill'))
          ..createSync(recursive: true);

        final mp3One = File(PathUtils.join(rockDir.path, 'horizon.mp3'))
          ..writeAsBytesSync(
            _buildTaggedMp3Bytes(
              title: 'Horizon Drift',
              artist: 'Zeta Band',
              album: 'Beta Album',
              lyrics: '[00:01.00] Into the sky',
              replayGain: '-4.2 dB',
              frameRepeat: 20,
            ),
          );
        final mp3Two = File(PathUtils.join(chillDir.path, 'amber.mp3'))
          ..writeAsBytesSync(
            _buildTaggedMp3Bytes(
              title: 'Amber Glow',
              artist: 'Alpha Artist',
              album: 'Alpha Album',
              lyrics: 'Plain acoustic verse',
              replayGain: '-1.5 dB',
            ),
          );

        scanner.mediaStoreResult = Result.success(<LocalAudioCandidate>[
          LocalAudioCandidate(
            id: 'local_1',
            uri: PathUtils.toUri(mp3One.path).toString(),
            filePath: mp3One.path,
            durationMs: 210000,
            dateAddedMs: 1000,
          ),
          LocalAudioCandidate(
            id: 'local_2',
            uri: PathUtils.toUri(mp3Two.path).toString(),
            filePath: mp3Two.path,
            durationMs: 120000,
            dateAddedMs: 2000,
          ),
        ]);

        final scanRes = await repo.scanAndIndexMediaStore();
        expect(scanRes.isSuccess, isTrue);
        expect(scanRes.valueOrNull!.length, 2);

        // Verify extracted tags and cached embedded lyrics.
        final db = await dbHelper.database;
        final cachedLyrics = await db.query('lyrics_cache');
        expect(cachedLyrics.length, 2);
        expect(
          cachedLyrics.any(
            (row) =>
                (row['synced_lrc'] as String?)?.contains('[00:01.00]') == true,
          ),
          isTrue,
        );

        // Verify folder grouping via package:path.
        final byTitle = (await repo.getLocalTracks(
          sort: LocalTrackSort.title,
        )).valueOrNull!;
        expect(byTitle.map((t) => t.title).toList(), <String>[
          'Amber Glow',
          'Horizon Drift',
        ]);

        final folders = LocalMusicRepository.groupByFolders(byTitle);
        expect(folders.map((f) => f.folderName).toList(), <String>[
          'Chill',
          'Rock',
        ]);

        // Verify remaining 4 sort orders.
        final byArtist = (await repo.getLocalTracks(
          sort: LocalTrackSort.artist,
        )).valueOrNull!;
        expect(byArtist.first.artist, 'Alpha Artist');

        final byAlbum = (await repo.getLocalTracks(
          sort: LocalTrackSort.album,
        )).valueOrNull!;
        expect(byAlbum.first.album, 'Alpha Album');

        final byDuration = (await repo.getLocalTracks(
          sort: LocalTrackSort.duration,
        )).valueOrNull!;
        expect(byDuration.first.id, 'local_1');
        expect(
          byDuration.first.durationMs,
          greaterThan(byDuration.last.durationMs),
        );

        final byDate = (await repo.getLocalTracks(
          sort: LocalTrackSort.dateAdded,
        )).valueOrNull!;
        expect(byDate.first.id, 'local_2');

        // Recently played local & favorite local (`FEAT-16-13`, `FEAT-16-14`).
        await persistence.recordTrackPlay(
          byTitle.first,
          durationPlayedMs: 35000,
          completed: true,
        );
        final recentLocals =
            (await repo.getRecentlyPlayedLocalTracks()).valueOrNull!;
        expect(recentLocals.map((t) => t.id), contains('local_2'));

        await persistence.toggleFavoriteSong(byTitle.first);
        final favLocals = (await repo.getFavoriteLocalTracks()).valueOrNull!;
        expect(favLocals.map((t) => t.id), contains('local_2'));
      },
    );

    test('propagates PermissionFailure and scans custom directories', () async {
      scanner.mediaStoreResult = const Result.failure(
        PermissionFailure(
          'Denied',
          permissionName: 'READ_MEDIA_AUDIO',
          isPermanentlyDenied: true,
        ),
      );
      final denied = await repo.scanAndIndexMediaStore();
      expect(denied.failureOrNull, isA<PermissionFailure>());

      final sub = Directory(PathUtils.join(tempDir.path, 'Custom'))
        ..createSync();
      File(
        PathUtils.join(sub.path, 'sample.flac'),
      ).writeAsBytesSync(<int>[1, 2]);
      final dirRes = await repo.scanAndIndexDirectory(sub.path);
      expect(dirRes.isSuccess, isTrue);
      expect(dirRes.valueOrNull!.length, 1);
      expect(dirRes.valueOrNull!.first.codec, AudioCodec.flac);
    });
  });
}
