import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/downloads/data/download_manager.dart';
import 'package:orbitune/features/downloads/domain/download_models.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('DownloadManager (Authorized-Only)', () {
    late Directory tempDir;
    late DatabaseHelper dbHelper;
    late HttpServer server;
    late List<int> payloadBytes;
    late Completer<void> gateSecondChunk;
    late bool wifiConnected;
    late bool wifiOnlySetting;
    late DownloadManager manager;

    setUp(() async {
      tempDir = Directory.systemTemp.createTempSync('orbitune_dl_test_');
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      wifiConnected = true;
      wifiOnlySetting = false;
      gateSecondChunk = Completer<void>();

      payloadBytes = List<int>.generate(4096, (int i) => i % 251);
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest req) async {
        final path = req.uri.path;
        if (path == '/slow.mp3') {
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader);
          if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
            final start = int.parse(
              rangeHeader.replaceFirst('bytes=', '').split('-').first,
            );
            final remaining = payloadBytes.sublist(start);
            req.response.statusCode = HttpStatus.partialContent;
            req.response.headers.contentLength = remaining.length;
            req.response.headers.set(
              HttpHeaders.contentRangeHeader,
              'bytes $start-${payloadBytes.length - 1}/${payloadBytes.length}',
            );
            req.response.add(remaining);
            await req.response.close();
            return;
          }
          req.response.statusCode = HttpStatus.ok;
          req.response.bufferOutput = false;
          req.response.headers.contentLength = payloadBytes.length;
          req.response.add(payloadBytes.sublist(0, 1024));
          await req.response.flush();
          await gateSecondChunk.future.timeout(
            const Duration(seconds: 10),
            onTimeout: () {},
          );
          try {
            await req.response.close();
          } catch (_) {}
          return;
        }

        if (path == '/fast.mp3' || path == '/dup.mp3') {
          req.response.statusCode = HttpStatus.ok;
          req.response.headers.contentLength = payloadBytes.length;
          req.response.add(payloadBytes);
          await req.response.close();
          return;
        }

        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      });

      manager = DownloadManager(
        databaseHelper: dbHelper,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => wifiConnected
              ? <ConnectivityResult>[ConnectivityResult.wifi]
              : <ConnectivityResult>[ConnectivityResult.mobile],
        ),
        logger: logger,
        defaultDirectoryProvider: () async => tempDir,
        cacheDirectoryProvider: () async => tempDir,
        wifiOnlyReader: () => wifiOnlySetting,
      );
      await manager.initialize();
    });

    tearDown(() async {
      if (!gateSecondChunk.isCompleted) {
        gateSecondChunk.complete();
      }
      await manager.dispose();
      await server.close(force: true);
      await dbHelper.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('blocks YouTube Music tracks and YouTube URLs strictly', () async {
      const ytmTrack = Track(
        id: 'yt_123',
        sourceType: TrackSourceType.youtubeMusic,
        title: 'Protected Stream',
        artist: 'Artist',
        streamUri: 'https://example.com/audio.mp3',
        isDownloadable: true,
      );
      final ytRes = await manager.enqueueTrack(ytmTrack);
      expect(ytRes.failureOrNull, isA<UnauthorizedDownloadFailure>());

      final urlRes = await manager.enqueueAuthorizedUrl(
        url: 'https://music.youtube.com/watch?v=dQw4w9WgXcQ',
        title: 'Blocked Link',
      );
      expect(urlRes.failureOrNull, isA<UnauthorizedDownloadFailure>());
    });

    test(
      'supports download, SHA-256 duplicate detection, storage stats, offline playback, and delete',
      () async {
        final url = 'http://127.0.0.1:${server.port}/fast.mp3';
        final enqueued = await manager.enqueueAuthorizedUrl(
          url: url,
          title: 'Public Track',
          artist: 'CC Artist',
        );
        expect(enqueued.isSuccess, isTrue);
        final taskId = enqueued.valueOrNull!.id;

        final completed = await manager.tasksStream.firstWhere(
          (List<DownloadTaskRecord> list) => list.any(
            (t) => t.id == taskId && t.status == DownloadStatus.completed,
          ),
        );
        final record = completed.firstWhere((t) => t.id == taskId);
        expect(record.bytesReceived, payloadBytes.length);
        expect(record.sha256, isNotNull);
        expect(File(record.localPath).existsSync(), isTrue);

        // Duplicate URL rejected before re-downloading.
        final dupUrlRes = await manager.enqueueAuthorizedUrl(
          url: url,
          title: 'Public Track Again',
        );
        expect(dupUrlRes.failureOrNull, isA<ValidationFailure>());

        // Different URL with identical bytes triggers SHA-256 duplicate detection.
        final dupShaRes = await manager.enqueueAuthorizedUrl(
          url: 'http://127.0.0.1:${server.port}/dup.mp3',
          title: 'Mirror Track',
        );
        expect(dupShaRes.isSuccess, isTrue);
        final dupId = dupShaRes.valueOrNull!.id;
        final failedList = await manager.tasksStream.firstWhere(
          (List<DownloadTaskRecord> list) => list.any(
            (t) => t.id == dupId && t.status == DownloadStatus.failed,
          ),
        );
        expect(
          failedList.firstWhere((t) => t.id == dupId).errorMessage,
          contains('SHA-256'),
        );

        // Offline playback resolves `TrackSourceType.download` from disk.
        final trackRow = await dbHelper.getTrackById(record.trackId);
        expect(trackRow, isNotNull);
        final offlineTrack = Track.fromSqliteRow(trackRow!);
        expect(offlineTrack.sourceType, TrackSourceType.download);
        final resolver = DefaultTrackStreamResolver(
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.none,
            ],
          ),
          youTubeDelegate: null,
        );
        final resolved = await resolver.resolve(
          offlineTrack,
          quality: AudioQualityPreference.high,
          networkMode: StreamingNetworkMode.wifiOnly,
        );
        expect(resolved.isSuccess, isTrue);

        // Storage stats & file cleanup.
        final stats = await manager.getStorageStats();
        expect(stats.fileCount, 1);
        expect(stats.totalBytes, payloadBytes.length);

        await manager.deleteDownload(taskId);
        expect(File(record.localPath).existsSync(), isFalse);
      },
    );

    test(
      'pauses active download, resumes via HTTP Range, and cancels cleanly',
      () async {
        final slowUrl = 'http://127.0.0.1:${server.port}/slow.mp3';
        final res = await manager.enqueueAuthorizedUrl(
          url: slowUrl,
          title: 'Range Resume Track',
        );
        final taskId = res.valueOrNull!.id;

        // Wait until first 1024-byte chunk is written.
        await manager.tasksStream.firstWhere(
          (List<DownloadTaskRecord> list) => list.any(
            (t) =>
                t.id == taskId &&
                t.status == DownloadStatus.downloading &&
                t.bytesReceived >= 1024,
          ),
        );

        await manager.pauseDownload(taskId);
        final paused = manager.currentTasks.firstWhere((t) => t.id == taskId);
        expect(paused.status, DownloadStatus.paused);
        expect(File('${paused.localPath}.part').existsSync(), isTrue);

        await manager.resumeDownload(taskId);
        final finished = await manager.tasksStream.firstWhere(
          (List<DownloadTaskRecord> list) => list.any(
            (t) => t.id == taskId && t.status == DownloadStatus.completed,
          ),
        );
        final done = finished.firstWhere((t) => t.id == taskId);
        expect(File(done.localPath).readAsBytesSync(), equals(payloadBytes));

        // Cancel test on Wi-Fi gated task.
        wifiOnlySetting = true;
        wifiConnected = false;
        final gated = await manager.enqueueAuthorizedUrl(
          url: 'http://127.0.0.1:${server.port}/fast.mp3',
          title: 'Wifi Gated',
        );
        final gatedId = gated.valueOrNull!.id;
        await manager.tasksStream.firstWhere(
          (List<DownloadTaskRecord> list) => list.any(
            (t) => t.id == gatedId && t.status == DownloadStatus.failed,
          ),
        );
        await manager.cancelDownload(gatedId);
        expect(
          manager.currentTasks.firstWhere((t) => t.id == gatedId).status,
          DownloadStatus.canceled,
        );
      },
    );
  });
}
