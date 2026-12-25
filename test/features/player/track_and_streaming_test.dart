import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/player/data/bounded_range_audio_source.dart';
import 'package:orbitune/features/player/data/streaming_cache_manager.dart';
import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/data/streaming_source_builder.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';

void main() {
  group('Track Domain Model & YouTube Invariants', () {
    test('enforces non-downloadable invariant on youtubeMusic tracks', () {
      const ytTrack = Track(
        id: 'yt_1',
        sourceType: TrackSourceType.youtubeMusic,
        externalId: 'dQw4w9WgXcQ',
        title: 'Test Track',
        artist: 'Test Artist',
        isDownloadable: true,
      );

      expect(ytTrack.canDownload, isFalse);
      expect(ytTrack.toSqliteRow()['is_downloadable'], 0);
    });

    test('round-trips SQLite rows and MediaItem extras cleanly', () {
      const track = Track(
        id: 'trk_1',
        sourceType: TrackSourceType.directUrl,
        title: 'Orbiting Stars',
        artist: 'Lumen',
        album: 'Night Skies',
        albumId: 'alb_1',
        artistId: 'art_1',
        durationMs: 215000,
        artworkUrl: 'https://example.com/art.jpg',
        codec: AudioCodec.flac,
        bitrateKbps: 960,
        isDownloadable: true,
        streamUri: 'https://example.com/track.flac',
      );

      final sqliteRow = track.toSqliteRow(nowMs: 1000);
      final fromDb = Track.fromSqliteRow(sqliteRow);
      expect(fromDb.id, track.id);
      expect(fromDb.sourceType, TrackSourceType.directUrl);
      expect(fromDb.codec, AudioCodec.flac);
      expect(fromDb.canDownload, isTrue);

      final mediaItem = track.toMediaItem();
      final fromMedia = Track.fromMediaItem(mediaItem);
      expect(fromMedia.id, track.id);
      expect(fromMedia.streamUri, track.streamUri);
      expect(fromMedia.albumId, 'alb_1');
      expect(fromMedia.artistId, 'art_1');
    });
  });

  group('StreamingFormatDetector & Buffer Configuration', () {
    test('detects HTTP, HTTPS, HLS, M3U8, MP3, AAC, FLAC, OGG, WAV', () {
      expect(StreamingFormatDetector.isSupportedRemoteScheme('http'), isTrue);
      expect(StreamingFormatDetector.isSupportedRemoteScheme('https'), isTrue);
      expect(StreamingFormatDetector.isSupportedRemoteScheme('ftp'), isFalse);

      expect(
        StreamingFormatDetector.detectFromUri(
          Uri.parse('https://cdn.example.com/live/master.m3u8'),
        ),
        AudioCodec.m3u8,
      );
      expect(
        StreamingFormatDetector.detectFromUri(
          Uri.parse('http://cdn.example.com/audio/song.mp3'),
        ),
        AudioCodec.mp3,
      );
      expect(
        StreamingFormatDetector.detectFromUri(
          Uri.parse('https://cdn.example.com/audio/song.m4a'),
        ),
        AudioCodec.aac,
      );
      expect(
        StreamingFormatDetector.detectFromUri(
          Uri.parse('https://cdn.example.com/audio/song.flac'),
        ),
        AudioCodec.flac,
      );
      expect(
        StreamingFormatDetector.detectFromUri(
          Uri.parse('https://cdn.example.com/audio/song.ogg'),
        ),
        AudioCodec.ogg,
      );
      expect(
        StreamingFormatDetector.detectFromUri(
          Uri.parse('https://cdn.example.com/audio/song.wav'),
        ),
        AudioCodec.wav,
      );
      expect(
        StreamingFormatDetector.detectFromMimeType(
          'application/vnd.apple.mpegurl',
        ),
        AudioCodec.m3u8,
      );
      expect(
        StreamingFormatDetector.detectFromMimeType('application/x-hls'),
        AudioCodec.hls,
      );
    });

    test('maps BufferProfile presets to AudioLoadConfiguration', () {
      final low = StreamingSourceBuilder.buildLoadConfiguration(
        BufferProfile.lowLatency,
      );
      final balanced = StreamingSourceBuilder.buildLoadConfiguration(
        BufferProfile.balanced,
      );
      final high = StreamingSourceBuilder.buildLoadConfiguration(
        BufferProfile.highStability,
      );

      expect(
        low.androidLoadControl!.minBufferDuration,
        const Duration(seconds: 15),
      );
      expect(
        balanced.androidLoadControl!.minBufferDuration,
        const Duration(seconds: 30),
      );
      expect(
        high.androidLoadControl!.maxBufferDuration,
        const Duration(seconds: 90),
      );
    });
  });

  group('NetworkConnectivityService & TrackStreamResolver', () {
    test(
      'blocks remote streaming in wifiOnly mode when on cellular or offline',
      () async {
        final cellularService = NetworkConnectivityService(
          checkOverride: () async => <ConnectivityResult>[
            ConnectivityResult.mobile,
          ],
        );
        final wifiBlocked = await cellularService.checkStreamingAllowed(
          StreamingNetworkMode.wifiOnly,
          isRemote: true,
        );
        expect(wifiBlocked.isFailure, isTrue);
        expect(wifiBlocked.failureOrNull, isA<NetworkFailure>());

        final cellularAllowed = await cellularService.checkStreamingAllowed(
          StreamingNetworkMode.all,
          isRemote: true,
        );
        expect(cellularAllowed.isSuccess, isTrue);

        final offlineService = NetworkConnectivityService(
          checkOverride: () async => <ConnectivityResult>[
            ConnectivityResult.none,
          ],
        );
        final offlineRemote = await offlineService.checkStreamingAllowed(
          StreamingNetworkMode.all,
          isRemote: true,
        );
        expect(offlineRemote.failureOrNull, isA<NetworkFailure>());
        expect(
          (offlineRemote.failureOrNull! as NetworkFailure).isOffline,
          isTrue,
        );

        final offlineLocal = await offlineService.checkStreamingAllowed(
          StreamingNetworkMode.wifiOnly,
          isRemote: false,
        );
        expect(offlineLocal.isSuccess, isTrue);
      },
    );

    test(
      'resolves existing local audio file and forces low quality in dataSaver',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'orbitune_track_',
        );
        addTearDown(() => tempDir.delete(recursive: true));
        final audioFile = File(PathUtils.join(tempDir.path, 'sample.flac'));
        await audioFile.writeAsBytes(<int>[1, 2, 3, 4]);

        AudioQualityPreference? capturedQuality;
        final resolver = DefaultTrackStreamResolver(
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.wifi,
            ],
          ),
          youTubeDelegate:
              (
                Track track,
                AudioQualityPreference quality, {
                bool forceRefresh = false,
                bool Function()? isCancelled,
              }) async {
                capturedQuality = quality;
                return Result.success(
                  ResolvedTrackSource(
                    uri: Uri.parse('https://cdn.example.com/stream.m4a'),
                    codec: AudioCodec.aac,
                    isCacheable: true,
                  ),
                );
              },
        );

        final localRes = await resolver.resolve(
          Track(
            id: 'loc_1',
            sourceType: TrackSourceType.local,
            title: 'Local FLAC',
            artist: 'Artist',
            localPath: audioFile.path,
          ),
          quality: AudioQualityPreference.high,
          networkMode: StreamingNetworkMode.wifiOnly,
        );
        expect(localRes.isSuccess, isTrue);
        expect(localRes.valueOrNull!.codec, AudioCodec.flac);

        final ytRes = await resolver.resolve(
          const Track(
            id: 'yt_2',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'Remote Song',
            artist: 'Artist',
          ),
          quality: AudioQualityPreference.lossless,
          networkMode: StreamingNetworkMode.dataSaver,
        );
        expect(ytRes.isSuccess, isTrue);
        expect(capturedQuality, AudioQualityPreference.low);
      },
    );
  });

  group('StreamingCacheManager', () {
    test(
      'evicts oldest files when exceeding maxCacheSizeMb and clears cache',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'orbitune_cache_',
        );
        addTearDown(() => tempDir.delete(recursive: true));

        final manager = StreamingCacheManager(
          logger: AppLogger(),
          baseDirectoryProvider: () async => tempDir,
        );

        final f1 = await manager.cacheFileFor(
          'track_old',
          Uri.parse('https://example.com/old.mp3'),
        );
        await f1.writeAsBytes(List<int>.filled(700 * 1024, 1));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        final f2 = await manager.cacheFileFor(
          'track_new',
          Uri.parse('https://example.com/new.mp3'),
        );
        await f2.writeAsBytes(List<int>.filled(700 * 1024, 2));

        // Total ~1.4MB exceeds 1MB cap -> oldest file evicted
        await manager.enforceLimit(1);
        expect(await f1.exists(), isFalse);
        expect(await f2.exists(), isTrue);

        await manager.clearCache();
        expect(await f2.exists(), isFalse);
      },
    );
  });

  group('BoundedRangeAudioSource', () {
    test(
      'streams in bounded Range chunks and refreshes transparently on HTTP 403',
      () async {
        final payload = Uint8List.fromList(
          List<int>.generate(150, (int i) => i % 251),
        );
        final recordedRanges = <String>[];
        var rejectInitialPath = true;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));

        server.listen((HttpRequest req) async {
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader);
          if (rangeHeader == null || rangeHeader.endsWith('-')) {
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }
          recordedRanges.add('${req.uri.path}:$rangeHeader');
          if (req.uri.path == '/initial' && rejectInitialPath) {
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }

          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = payload.sublist(start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/mp4');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final baseUrl = 'http://${server.address.host}:${server.port}';
        final builder = StreamingSourceBuilder(
          cacheManager: StreamingCacheManager(logger: AppLogger()),
        );
        final built = await builder.buildAudioSource(
          track: const Track(
            id: 'yt_range_1',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'Bariye Dao',
            artist: 'Anupam Roy',
          ),
          resolved: ResolvedTrackSource(
            uri: Uri.parse('$baseUrl/initial'),
            codec: AudioCodec.aac,
            requiresBoundedRanges: true,
            contentLength: payload.length,
            mimeType: 'audio/mp4',
            clientName: 'androidSdkless',
            onRefreshStream: ({String? failedClientName}) async {
              expect(failedClientName, 'androidSdkless');
              rejectInitialPath = false;
              return ResolvedTrackSource(
                uri: Uri.parse('$baseUrl/refreshed'),
                codec: AudioCodec.aac,
                requiresBoundedRanges: true,
                contentLength: payload.length,
                mimeType: 'audio/mp4',
                clientName: 'webViewEmbed',
              );
            },
          ),
          maxCacheSizeMb: 256,
        );

        expect(built, isA<BoundedRangeAudioSource>());
        final source = BoundedRangeAudioSource(
          uri: Uri.parse('$baseUrl/initial'),
          contentLength: payload.length,
          mimeType: 'audio/mp4',
          clientName: 'androidSdkless',
          chunkSizeBytes: 64,
          onRefreshStream: ({String? failedClientName}) async {
            return ResolvedTrackSource(
              uri: Uri.parse('$baseUrl/refreshed'),
              codec: AudioCodec.aac,
              requiresBoundedRanges: true,
              contentLength: payload.length,
              mimeType: 'audio/mp4',
              clientName: 'webViewEmbed',
            );
          },
        );

        // ignore: experimental_member_use
        final response = await source.request();
        expect(response.contentType, 'audio/mp4');
        expect(response.contentLength, payload.length);
        final received = <int>[];
        await for (final chunk in response.stream) {
          received.addAll(chunk);
        }
        expect(received, equals(payload));
        expect(
          recordedRanges,
          containsAllInOrder(<String>[
            '/initial:bytes=0-63',
            '/refreshed:bytes=0-63',
            '/refreshed:bytes=64-127',
            '/refreshed:bytes=128-149',
          ]),
        );
      },
    );

    test(
      'reuses a single HttpClient across multiple bounded Range chunks',
      () async {
        final payload = Uint8List.fromList(
          List<int>.generate(150, (int i) => i % 251),
        );
        var clientFactoryCalls = 0;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = payload.sublist(start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/mp4');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final source = BoundedRangeAudioSource(
          uri: Uri.parse('http://${server.address.host}:${server.port}/audio'),
          contentLength: payload.length,
          mimeType: 'audio/mp4',
          chunkSizeBytes: 64,
          httpClientFactory: () {
            clientFactoryCalls++;
            return HttpClient();
          },
        );

        // ignore: experimental_member_use
        final response = await source.request();
        final received = <int>[];
        await for (final chunk in response.stream) {
          received.addAll(chunk);
        }

        expect(received, equals(payload));
        expect(clientFactoryCalls, 1);
      },
    );

    test(
      'logs redacted chunk Range, HTTP status, Content-Range, and refresh outcomes',
      () async {
        final payload = Uint8List.fromList(
          List<int>.generate(96, (int i) => i % 251),
        );
        final logger = AppLogger();
        var rejectFirst = true;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          if (req.uri.path == '/initial' && rejectFirst) {
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = payload.sublist(start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/mp4');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final baseUrl = 'http://${server.address.host}:${server.port}';
        final source = BoundedRangeAudioSource(
          uri: Uri.parse(
            '$baseUrl/initial?itag=140&sig=SECRET_SIG&pot=SECRET_POT&ip=1.2.3.4',
          ),
          contentLength: payload.length,
          mimeType: 'audio/mp4',
          clientName: 'visionOs',
          chunkSizeBytes: 64,
          logger: logger,
          onRefreshStream: ({String? failedClientName}) async {
            rejectFirst = false;
            return ResolvedTrackSource(
              uri: Uri.parse('$baseUrl/refreshed?itag=140&n=SECRET_N'),
              codec: AudioCodec.aac,
              requiresBoundedRanges: true,
              contentLength: payload.length,
              mimeType: 'audio/mp4',
              clientName: 'webViewEmbed',
            );
          },
        );

        // ignore: experimental_member_use
        final response = await source.request();
        final received = <int>[];
        await for (final chunk in response.stream) {
          received.addAll(chunk);
        }

        expect(received, equals(payload));
        final exported = logger.exportText();
        expect(exported, contains('Chunk HTTP 403'));
        expect(exported, contains('onRefreshStream succeeded'));
        expect(exported, contains('Chunk HTTP 206'));
        expect(exported, contains('contentRange=bytes 0-63/96'));
        expect(exported, contains('itag=140'));
        expect(exported, isNot(contains('SECRET_SIG')));
        expect(exported, isNot(contains('SECRET_POT')));
        expect(exported, isNot(contains('SECRET_N')));
        expect(exported, isNot(contains('1.2.3.4')));
      },
    );

    test(
      'selects direct AudioSource.uri by default and overrides with forceBoundedRanges',
      () async {
        final logger = AppLogger();
        final builder = StreamingSourceBuilder(
          cacheManager: StreamingCacheManager(logger: logger),
          logger: logger,
        );
        const track = Track(
          id: 'yt_direct_1',
          sourceType: TrackSourceType.youtubeMusic,
          title: 'Direct First',
          artist: 'Test Artist',
        );
        final resolved = ResolvedTrackSource(
          uri: Uri.parse('https://example.com/audio.webm?itag=251'),
          codec: AudioCodec.ogg,
          requiresBoundedRanges: false,
          isCacheable: false,
          mimeType: 'audio/webm',
          clientName: 'visionOs',
        );

        final direct = await builder.buildAudioSource(
          track: track,
          resolved: resolved,
          maxCacheSizeMb: 256,
        );
        expect(direct, isA<UriAudioSource>());
        expect(direct, isNot(isA<BoundedRangeAudioSource>()));

        final forced = await builder.buildAudioSource(
          track: track,
          resolved: resolved,
          maxCacheSizeMb: 256,
          forceBoundedRanges: true,
        );
        expect(forced, isA<BoundedRangeAudioSource>());

        final logs = logger.exportText();
        expect(logs, contains('Selected transport=directUri'));
        expect(logs, contains('Selected transport=boundedRange'));
      },
    );

    test(
      'createYouTubeStreamDelegate uses direct URI initially and preserves codec on refresh without blacklisting',
      () async {
        final reported = <({String id, String? client, AudioCodec? codec})>[];
        final calls =
            <
              ({
                bool forceRefresh,
                String? preferredMime,
                AudioCodec? preferredCodec,
                bool preserveCodec,
                bool excludeFailedClients,
              })
            >[];
        final repo = _RecordingYtmRepo((
          String videoId, {
          required AudioQualityPreference quality,
          bool forceRefresh = false,
          String? preferredMimeType,
          AudioCodec? preferredCodec,
          bool preserveCodec = false,
          bool excludeFailedClients = false,
          bool Function()? isCancelled,
        }) async {
          calls.add((
            forceRefresh: forceRefresh,
            preferredMime: preferredMimeType,
            preferredCodec: preferredCodec,
            preserveCodec: preserveCodec,
            excludeFailedClients: excludeFailedClients,
          ));
          return Result.success(
            YtmPlayableStream(
              uri: Uri.parse(
                forceRefresh
                    ? 'https://example.com/refreshed.webm'
                    : 'https://example.com/initial.webm',
              ),
              codec: AudioCodec.ogg,
              bitrateKbps: 160,
              clientName: forceRefresh ? 'android' : 'visionOs',
              mimeType: 'audio/webm',
              contentLength: 1024,
            ),
          );
        });

        final delegate = createYouTubeStreamDelegate(
          repo,
          onReportFailure:
              (String id, {String? clientName, AudioCodec? codec}) {
                reported.add((id: id, client: clientName, codec: codec));
              },
        );
        final res = await delegate(
          const Track(
            id: 'vid_1',
            sourceType: TrackSourceType.youtubeMusic,
            externalId: 'vid_1',
            title: 'Song',
            artist: 'Artist',
          ),
          AudioQualityPreference.high,
        );
        expect(res.isSuccess, isTrue);
        final initial = (res as Success<ResolvedTrackSource>).value;
        expect(initial.requiresBoundedRanges, isFalse);
        expect(initial.isCacheable, isFalse);

        final refreshed = await initial.onRefreshStream!(
          failedClientName: 'visionOs',
        );
        expect(refreshed, isNotNull);
        expect(refreshed!.requiresBoundedRanges, isTrue);
        expect(reported, hasLength(1));
        expect(reported.first.client, 'visionOs');
        expect(reported.first.codec, isNull);
        expect(calls, hasLength(2));
        expect(calls.first.excludeFailedClients, isFalse);
        expect(calls.last.forceRefresh, isTrue);
        expect(calls.last.preserveCodec, isTrue);
        expect(calls.last.excludeFailedClients, isTrue);
        expect(calls.last.preferredMime, 'audio/webm');
        expect(calls.last.preferredCodec, AudioCodec.ogg);
      },
    );

    test(
      'refuses incompatible mid-stream refresh (MIME or length mismatch) without splicing bytes',
      () async {
        final payload = Uint8List.fromList(
          List<int>.generate(128, (int i) => i % 251),
        );
        final logger = AppLogger();
        var hitMismatchedPath = false;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          if (req.uri.path == '/mismatched') {
            hitMismatchedPath = true;
            req.response.statusCode = HttpStatus.partialContent;
            await req.response.close();
            return;
          }
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          if (start >= 64) {
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = payload.sublist(start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final baseUrl = 'http://${server.address.host}:${server.port}';
        final source = BoundedRangeAudioSource(
          uri: Uri.parse('$baseUrl/initial'),
          contentLength: payload.length,
          mimeType: 'audio/webm',
          clientName: 'visionOs',
          chunkSizeBytes: 64,
          logger: logger,
          onRefreshStream: ({String? failedClientName}) async {
            return ResolvedTrackSource(
              uri: Uri.parse('$baseUrl/mismatched'),
              codec: AudioCodec.aac,
              requiresBoundedRanges: true,
              contentLength: payload.length,
              mimeType: 'audio/mp4',
              clientName: 'android',
            );
          },
        );

        // ignore: experimental_member_use
        final response = await source.request();
        await expectLater(
          response.stream.drain<void>(),
          throwsA(isA<HttpException>()),
        );
        expect(hitMismatchedPath, isFalse);
        expect(
          logger.exportText(),
          contains('Refusing incompatible mid-stream refresh'),
        );
      },
    );

    test(
      'retries short HTTP 206 read and completes exact payload without premature EOF',
      () async {
        final payload = Uint8List.fromList(
          List<int>.generate(128, (int i) => (i * 7) % 256),
        );
        final logger = AppLogger();
        var truncatedSecondChunkOnce = true;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final fullSlice = payload.sublist(start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          if (start == 64 && truncatedSecondChunkOnce) {
            truncatedSecondChunkOnce = false;
            final shortSlice = fullSlice.sublist(0, 20);
            req.response.contentLength = shortSlice.length;
            req.response.add(shortSlice);
            await req.response.close();
            return;
          }
          req.response.contentLength = fullSlice.length;
          req.response.add(fullSlice);
          await req.response.close();
        });

        final source = BoundedRangeAudioSource(
          uri: Uri.parse('http://${server.address.host}:${server.port}/audio'),
          contentLength: payload.length,
          mimeType: 'audio/webm',
          chunkSizeBytes: 64,
          logger: logger,
        );

        // ignore: experimental_member_use
        final response = await source.request();
        final received = <int>[];
        await for (final chunk in response.stream) {
          received.addAll(chunk);
        }

        expect(received, equals(payload));
        expect(logger.exportText(), contains('retrying 1/2'));
      },
    );

    test(
      'throws HttpException after exhausting short HTTP 206 read retries',
      () async {
        final payload = Uint8List.fromList(
          List<int>.generate(128, (int i) => i % 251),
        );
        var shortAttempts = 0;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          if (start >= 64) {
            shortAttempts++;
            final shortSlice = payload.sublist(start, start + 10);
            req.response.contentLength = shortSlice.length;
            req.response.add(shortSlice);
            await req.response.close();
            return;
          }
          final slice = payload.sublist(start, end + 1);
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final source = BoundedRangeAudioSource(
          uri: Uri.parse('http://${server.address.host}:${server.port}/audio'),
          contentLength: payload.length,
          mimeType: 'audio/webm',
          chunkSizeBytes: 64,
        );

        // ignore: experimental_member_use
        final response = await source.request();
        await expectLater(
          response.stream.drain<void>(),
          throwsA(isA<HttpException>()),
        );
        expect(shortAttempts, 3); // 1 initial + 2 retries
      },
    );
  });

  group('BoundedRangeAudioSource — Full-Stream (> 5 MB)', () {
    Uint8List buildPayload(int length) => Uint8List.fromList(
      List<int>.generate(length, (int i) => (i * 31 + (i >> 8) * 17) & 0xFF),
    );

    const chunkBytes = BoundedRangeAudioSource.defaultChunkSizeBytes;
    const totalBytes = 11 * chunkBytes; // 5.5 MiB (5,767,168 bytes)
    const oneMbOffset = 2 * chunkBytes; // 1,048,576 bytes

    test(
      'delivers byte-exact 5.5 MB payload across 11 x 512 KB chunks past 1 MB boundary with redacted logs',
      () async {
        final payload = buildPayload(totalBytes);
        final expectedHash = sha256.convert(payload).toString();
        final recordedRanges = <String>[];
        final logger = AppLogger();

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader);
          if (rangeHeader == null || rangeHeader.endsWith('-')) {
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }
          recordedRanges.add(rangeHeader);
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = Uint8List.sublistView(payload, start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final baseUrl = 'http://${server.address.host}:${server.port}';
        final source = BoundedRangeAudioSource(
          uri: Uri.parse(
            '$baseUrl/full?itag=251&sig=SECRET_SIG&signature=SECRET_SIGN'
            '&lsig=SECRET_LSIG&pot=SECRET_POT&n=SECRET_N&ip=1.2.3.4',
          ),
          contentLength: payload.length,
          mimeType: 'audio/webm',
          clientName: 'visionOs',
          logger: logger,
        );

        // ignore: experimental_member_use
        final response = await source.request();
        expect(response.contentType, 'audio/webm');
        expect(response.contentLength, totalBytes);

        final builder = BytesBuilder(copy: false);
        await for (final chunk in response.stream) {
          builder.add(chunk);
        }
        final received = builder.takeBytes();

        expect(received.length, totalBytes);
        expect(sha256.convert(received).toString(), expectedHash);
        expect(recordedRanges, hasLength(11));
        expect(recordedRanges.first, 'bytes=0-${chunkBytes - 1}');
        expect(
          recordedRanges[2],
          'bytes=$oneMbOffset-${oneMbOffset + chunkBytes - 1}',
        );
        expect(
          recordedRanges.last,
          'bytes=${10 * chunkBytes}-${totalBytes - 1}',
        );

        final logs = logger.exportText();
        expect(logs, contains('itag=251'));
        expect(logs, contains('Chunk HTTP 206'));
        expect(logs, contains('Stream completed'));
        expect(logs, isNot(contains('SECRET_SIG')));
        expect(logs, isNot(contains('SECRET_SIGN')));
        expect(logs, isNot(contains('SECRET_LSIG')));
        expect(logs, isNot(contains('SECRET_POT')));
        expect(logs, isNot(contains('SECRET_N')));
        expect(logs, isNot(contains('1.2.3.4')));
      },
    );

    test(
      'recovers from short HTTP 206 read at 1 MB boundary without premature EOF',
      () async {
        final payload = buildPayload(totalBytes);
        final expectedHash = sha256.convert(payload).toString();
        final logger = AppLogger();
        var truncateAtOneMbOnce = true;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          if (start == oneMbOffset && truncateAtOneMbOnce) {
            truncateAtOneMbOnce = false;
            const shortLen = 128 * 1024;
            final shortSlice = Uint8List.sublistView(
              payload,
              start,
              start + shortLen,
            );
            req.response.contentLength = shortSlice.length;
            req.response.add(shortSlice);
            await req.response.close();
            return;
          }
          final slice = Uint8List.sublistView(payload, start, end + 1);
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final source = BoundedRangeAudioSource(
          uri: Uri.parse('http://${server.address.host}:${server.port}/audio'),
          contentLength: payload.length,
          mimeType: 'audio/webm',
          clientName: 'visionOs',
          logger: logger,
        );

        // ignore: experimental_member_use
        final response = await source.request();
        final builder = BytesBuilder(copy: false);
        await for (final chunk in response.stream) {
          builder.add(chunk);
        }
        final received = builder.takeBytes();

        expect(received.length, totalBytes);
        expect(sha256.convert(received).toString(), expectedHash);
        final logs = logger.exportText();
        expect(
          logs,
          contains('Short HTTP 206 read at cursor=${oneMbOffset + 128 * 1024}'),
        );
        expect(logs, contains('retrying 1/2'));
      },
    );

    test(
      'refuses incompatible mid-stream refresh at 1 MB boundary without splicing',
      () async {
        final payload = buildPayload(totalBytes);
        final logger = AppLogger();
        var hitMismatchedPath = false;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          if (req.uri.path == '/mismatched') {
            hitMismatchedPath = true;
            req.response.statusCode = HttpStatus.partialContent;
            await req.response.close();
            return;
          }
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          if (start >= oneMbOffset) {
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = Uint8List.sublistView(payload, start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final baseUrl = 'http://${server.address.host}:${server.port}';
        final source = BoundedRangeAudioSource(
          uri: Uri.parse('$baseUrl/initial'),
          contentLength: payload.length,
          mimeType: 'audio/webm',
          clientName: 'visionOs',
          logger: logger,
          onRefreshStream: ({String? failedClientName}) async {
            return ResolvedTrackSource(
              uri: Uri.parse('$baseUrl/mismatched'),
              codec: AudioCodec.aac,
              requiresBoundedRanges: true,
              contentLength: payload.length,
              mimeType: 'audio/mp4',
              clientName: 'android',
            );
          },
        );

        // ignore: experimental_member_use
        final response = await source.request();
        await expectLater(
          response.stream.drain<void>(),
          throwsA(isA<HttpException>()),
        );
        expect(hitMismatchedPath, isFalse);
        expect(
          logger.exportText(),
          contains('Refusing incompatible mid-stream refresh'),
        );
      },
    );

    test(
      'retries same URI on TimeoutException then falls back to onRefreshStream',
      () async {
        final payload = buildPayload(128);
        final expectedHash = sha256.convert(payload).toString();
        final logger = AppLogger();
        var initialAttempts = 0;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          if (req.uri.path == '/initial') {
            initialAttempts++;
            await Future<void>.delayed(const Duration(milliseconds: 250));
            try {
              req.response.statusCode = HttpStatus.partialContent;
              await req.response.close();
            } catch (_) {
              // Client already timed out and closed socket.
            }
            return;
          }
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = Uint8List.sublistView(payload, start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final baseUrl = 'http://${server.address.host}:${server.port}';
        final source = BoundedRangeAudioSource(
          uri: Uri.parse('$baseUrl/initial'),
          contentLength: payload.length,
          mimeType: 'audio/webm',
          clientName: 'visionOs',
          chunkSizeBytes: 64,
          chunkTimeout: const Duration(milliseconds: 80),
          logger: logger,
          onRefreshStream: ({String? failedClientName}) async {
            return ResolvedTrackSource(
              uri: Uri.parse('$baseUrl/refreshed'),
              codec: AudioCodec.ogg,
              requiresBoundedRanges: true,
              contentLength: payload.length,
              mimeType: 'audio/webm',
              clientName: 'android',
            );
          },
        );

        // ignore: experimental_member_use
        final response = await source.request();
        final builder = BytesBuilder(copy: false);
        await for (final chunk in response.stream) {
          builder.add(chunk);
        }
        final received = builder.takeBytes();

        expect(initialAttempts, 3); // 1 initial + 2 same-URI retries
        expect(sha256.convert(received).toString(), expectedHash);
        final logs = logger.exportText();
        expect(logs, contains('TimeoutException'));
        expect(logs, contains('retrying same URI 1/2'));
        expect(logs, contains('retrying same URI 2/2'));
        expect(logs, contains('onRefreshStream succeeded'));
      },
    );

    test(
      'recovers from mid-stream SocketException at exact byte offset (SHA-256 exact)',
      () async {
        final payload = buildPayload(192);
        final expectedHash = sha256.convert(payload).toString();
        final logger = AppLogger();
        var dropSecondChunkOnce = true;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = Uint8List.sublistView(payload, start, end + 1);
          if (start == 64 && dropSecondChunkOnce) {
            dropSecondChunkOnce = false;
            final socket = await req.response.detachSocket(writeHeaders: false);
            socket.write(
              'HTTP/1.1 206 Partial Content\r\n'
              'Content-Type: audio/webm\r\n'
              'Content-Range: bytes $start-$end/${payload.length}\r\n'
              'Content-Length: ${slice.length}\r\n'
              'Connection: close\r\n'
              '\r\n',
            );
            socket.add(slice.sublist(0, 20));
            await socket.flush();
            socket.destroy();
            return;
          }
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final source = BoundedRangeAudioSource(
          uri: Uri.parse('http://${server.address.host}:${server.port}/audio'),
          contentLength: payload.length,
          mimeType: 'audio/webm',
          chunkSizeBytes: 64,
          logger: logger,
        );

        // ignore: experimental_member_use
        final response = await source.request();
        final builder = BytesBuilder(copy: false);
        await for (final chunk in response.stream) {
          builder.add(chunk);
        }
        final received = builder.takeBytes();

        expect(received.length, payload.length);
        expect(sha256.convert(received).toString(), expectedHash);
        expect(logger.exportText(), contains('retrying 1/2'));
      },
    );

    test(
      'restores previous URI and metadata when refreshed chunk open throws',
      () async {
        final payload = buildPayload(128);
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          if (req.uri.path == '/broken') {
            req.response.statusCode = HttpStatus.internalServerError;
            await req.response.close();
            return;
          }
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          if (start >= 64) {
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = Uint8List.sublistView(payload, start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final baseUrl = 'http://${server.address.host}:${server.port}';
        final initialUri = Uri.parse('$baseUrl/initial');
        final source = BoundedRangeAudioSource(
          uri: initialUri,
          contentLength: payload.length,
          mimeType: 'audio/webm',
          clientName: 'visionOs',
          chunkSizeBytes: 64,
          onRefreshStream: ({String? failedClientName}) async {
            return ResolvedTrackSource(
              uri: Uri.parse('$baseUrl/broken'),
              codec: AudioCodec.ogg,
              requiresBoundedRanges: true,
              contentLength: payload.length,
              mimeType: 'audio/webm',
              clientName: 'android',
            );
          },
        );

        // ignore: experimental_member_use
        final response = await source.request();
        await expectLater(
          response.stream.drain<void>(),
          throwsA(isA<HttpException>()),
        );
        expect(source.activeUri, initialUri);
      },
    );

    test(
      'refuses duplicate already-failed clientName returned by onRefreshStream',
      () async {
        final payload = Uint8List.fromList(
          List<int>.generate(128, (int i) => i % 251),
        );
        final logger = AppLogger();
        var hitRefreshedUri = false;
        var refreshCalls = 0;

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((HttpRequest req) async {
          if (req.uri.path == '/refreshed') {
            hitRefreshedUri = true;
            req.response.statusCode = HttpStatus.partialContent;
            await req.response.close();
            return;
          }
          final rangeHeader = req.headers.value(HttpHeaders.rangeHeader)!;
          final spec = rangeHeader.replaceFirst('bytes=', '').split('-');
          final start = int.parse(spec[0]);
          if (start >= 64) {
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }
          final end = int.parse(spec[1]).clamp(0, payload.length - 1);
          final slice = Uint8List.sublistView(payload, start, end + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/webm');
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$end/${payload.length}',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
        });

        final baseUrl = 'http://${server.address.host}:${server.port}';
        final initialUri = Uri.parse('$baseUrl/initial');
        final source = BoundedRangeAudioSource(
          uri: initialUri,
          contentLength: payload.length,
          mimeType: 'audio/webm',
          clientName: 'visionOs',
          chunkSizeBytes: 64,
          logger: logger,
          onRefreshStream: ({String? failedClientName}) async {
            refreshCalls++;
            return ResolvedTrackSource(
              uri: Uri.parse('$baseUrl/refreshed'),
              codec: AudioCodec.ogg,
              requiresBoundedRanges: true,
              contentLength: payload.length,
              mimeType: 'audio/webm',
              clientName: 'visionOs',
            );
          },
        );

        // ignore: experimental_member_use
        final response = await source.request();
        await expectLater(
          response.stream.drain<void>(),
          throwsA(isA<HttpException>()),
        );
        expect(refreshCalls, 1);
        expect(hitRefreshedUri, isFalse);
        expect(source.activeUri, initialUri);
        expect(
          logger.exportText(),
          contains('Refusing already-failed client=visionOs'),
        );
      },
    );
  });
}

final class _RecordingYtmRepo implements YouTubeMusicRepository {
  _RecordingYtmRepo(this._resolve);

  final Future<Result<YtmPlayableStream>> Function(
    String videoId, {
    required AudioQualityPreference quality,
    bool forceRefresh,
    String? preferredMimeType,
    AudioCodec? preferredCodec,
    bool preserveCodec,
    bool excludeFailedClients,
    bool Function()? isCancelled,
  })
  _resolve;

  @override
  Future<Result<void>> clearMetadataCache() async => const Result.success(null);

  @override
  Future<Result<YtmAlbumDetails>> getAlbum(String albumId) async =>
      const Result.failure(NetworkFailure('Unused'));

  @override
  Future<Result<YtmArtistDetails>> getArtist(String artistId) async =>
      const Result.failure(NetworkFailure('Unused'));

  @override
  Future<Result<List<YtmDiscoveryItem>>> getCategoryPlaylists(
    YtmCategoryTile category,
  ) async => const Result.success(<YtmDiscoveryItem>[]);

  @override
  Future<Result<CachedResponse<YtmChartsData>>> getCharts({
    bool forceRefresh = false,
  }) async => const Result.failure(NetworkFailure('Unused'));

  @override
  Future<Result<CachedResponse<YtmExploreData>>> getExploreData({
    bool forceRefresh = false,
  }) async => const Result.failure(NetworkFailure('Unused'));

  @override
  Future<Result<CachedResponse<List<YtmHomeSection>>>> getHomeSections({
    bool forceRefresh = false,
  }) async => const Result.failure(NetworkFailure('Unused'));

  @override
  Future<Result<String?>> getLyricsText(String videoId) async =>
      const Result.success(null);

  @override
  Future<Result<YtmPlaylistDetails>> getPlaylist(String playlistId) async =>
      const Result.failure(NetworkFailure('Unused'));

  @override
  Future<Result<List<YtmDiscoveryItem>>> getRelatedSongs(
    String videoId,
  ) async => const Result.success(<YtmDiscoveryItem>[]);

  @override
  Future<Result<List<String>>> getSearchSuggestions(String query) async =>
      const Result.success(<String>[]);

  @override
  Future<Result<YtmSongDetails>> getSong(String videoId) async =>
      const Result.failure(NetworkFailure('Unused'));

  @override
  Future<Result<YtmPlayableStream>> resolvePlayableStream(
    String videoId, {
    required AudioQualityPreference quality,
    bool forceRefresh = false,
    String? preferredMimeType,
    AudioCodec? preferredCodec,
    bool preserveCodec = false,
    bool excludeFailedClients = false,
    bool Function()? isCancelled,
  }) => _resolve(
    videoId,
    quality: quality,
    forceRefresh: forceRefresh,
    preferredMimeType: preferredMimeType,
    preferredCodec: preferredCodec,
    preserveCodec: preserveCodec,
    excludeFailedClients: excludeFailedClients,
    isCancelled: isCancelled,
  );

  @override
  Result<YtmUrlTarget> resolveUrl(Uri url) =>
      const Result.failure(ValidationFailure('Unused'));

  @override
  Future<Result<YtmSearchResults>> search(
    String query, {
    YtmSearchFilter filter = YtmSearchFilter.all,
    YtmSearchScope scope = YtmSearchScope.keyword,
  }) async => Result.success(YtmSearchResults(query: query));
}
