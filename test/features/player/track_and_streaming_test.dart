import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/path_utils.dart';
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
          youTubeDelegate: (Track track, AudioQualityPreference quality) async {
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
}
