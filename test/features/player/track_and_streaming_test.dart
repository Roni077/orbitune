import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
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
  });
}
