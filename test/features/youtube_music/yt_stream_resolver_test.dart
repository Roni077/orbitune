import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logging/logging.dart' as pkg_logging;
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/data/yt_session_bridge.dart';
import 'package:orbitune/features/youtube_music/data/yt_stream_resolver.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
// ignore: implementation_imports
import 'package:youtube_explode_dart/src/retry.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class _MockYtStreamManifestClient extends Mock
    implements YtStreamManifestClient {}

class _MockYouTubeMusicRepository extends Mock
    implements YouTubeMusicRepository {}

class _MockYoutubeExplode extends Mock implements YoutubeExplode {}

class _MockVideoClient extends Mock implements VideoClient {}

class _MockStreamClient extends Mock implements StreamClient {}

class _MockAudioOnlyStreamInfo extends Mock implements AudioOnlyStreamInfo {}

void main() {
  setUpAll(() {
    registerFallbackValue(YoutubeApiClient.android);
  });

  group('YtStreamResolver', () {
    late _MockYtStreamManifestClient streamClient;
    late AppLogger logger;
    late DateTime currentTime;

    setUp(() {
      streamClient = _MockYtStreamManifestClient();
      logger = AppLogger();
      currentTime = DateTime.utc(2026, 12, 16, 6, 0, 0);
    });

    test(
      'falls back across unrestricted client profiles and respects quality preference',
      () async {
        final expireSeconds = currentTime.millisecondsSinceEpoch ~/ 1000 + 3600;
        final attemptedClients = <String>[];

        when(
          () => streamClient.fetchAudioStreams(
            'vid_1234567',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final client = invocation.namedArguments[#client] as YoutubeApiClient;
          expect(client.payload['contentCheckOk'], isTrue);
          expect(client.payload['racyCheckOk'], isTrue);
          expect(
            (client.payload['context'] as Map)['user'],
            containsPair('lockedSafetyMode', false),
          );
          final name = client.payload['context']?['client']?['clientName']
              ?.toString();
          attemptedClients.add(name ?? 'unknown');

          if (name == 'VISIONOS') {
            throw YoutubeExplodeException('HTTP 403 Forbidden');
          }
          if (name == 'ANDROID') {
            return const <YtAudioCandidate>[];
          }
          if (name == 'TVHTML5') {
            return <YtAudioCandidate>[
              YtAudioCandidate(
                uri: Uri.parse(
                  'https://audio.example.com/low.m4a?expire=$expireSeconds',
                ),
                codec: AudioCodec.aac,
                bitrateKbps: 64,
              ),
              YtAudioCandidate(
                uri: Uri.parse(
                  'https://audio.example.com/high.webm?expire=$expireSeconds',
                ),
                codec: AudioCodec.ogg,
                bitrateKbps: 192,
              ),
            ];
          }
          return const <YtAudioCandidate>[];
        });

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          clock: () => currentTime,
          delay: (_) async {},
        );

        final highRes = await resolver.resolvePlayableStream(
          'vid_1234567',
          quality: AudioQualityPreference.high,
        );
        expect(highRes.isSuccess, isTrue);
        expect(highRes.valueOrNull!.clientName, 'tv');
        expect(highRes.valueOrNull!.bitrateKbps, 192);
        expect(highRes.valueOrNull!.codec, AudioCodec.ogg);
        expect(
          attemptedClients,
          equals(<String>['VISIONOS', 'ANDROID', 'TVHTML5']),
        );

        // Cached hit skips client calls until near expiry.
        final cachedHit = await resolver.resolvePlayableStream(
          'vid_1234567',
          quality: AudioQualityPreference.high,
        );
        expect(cachedHit.isSuccess, isTrue);
        verify(
          () => streamClient.fetchAudioStreams(
            'vid_1234567',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).called(3);

        // Advance time within 60s expiry safety margin -> triggers fresh lookup.
        currentTime = currentTime.add(const Duration(seconds: 3550));
        final lowRes = await resolver.resolvePlayableStream(
          'vid_1234567',
          quality: AudioQualityPreference.low,
        );
        expect(lowRes.isSuccess, isTrue);
        expect(lowRes.valueOrNull!.bitrateKbps, 64);
      },
    );

    test(
      'retries transient SocketException with backoff and succeeds on retry',
      () async {
        var calls = 0;
        final delays = <Duration>[];

        when(
          () => streamClient.fetchAudioStreams(
            'vid_retry01',
            client: any(named: 'client'),
            requireWatchPage: false,
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((_) async {
          calls++;
          if (calls < 2) {
            throw const SocketException('Temporary DNS failure');
          }
          return <YtAudioCandidate>[
            YtAudioCandidate(
              uri: Uri.parse('https://audio.example.com/ok.m4a'),
              codec: AudioCodec.aac,
              bitrateKbps: 128,
            ),
          ];
        });

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          delay: (Duration d) async => delays.add(d),
        );

        final res = await resolver.resolvePlayableStream(
          'vid_retry01',
          quality: AudioQualityPreference.medium,
        );
        expect(res.isSuccess, isTrue);
        expect(calls, 2);
        expect(delays.length, 1);
      },
    );

    test(
      'never short-circuits on age/region/unplayable errors and tries fallback clients',
      () async {
        final attemptedClients = <String>[];

        when(
          () => streamClient.fetchAudioStreams(
            'vid_suzume',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final client = invocation.namedArguments[#client] as YoutubeApiClient;
          final name =
              client.payload['context']?['client']?['clientName']?.toString() ??
              'unknown';
          attemptedClients.add(name);

          if (name == 'VISIONOS') {
            throw VideoUnplayableException('Sign in to confirm your age');
          }
          if (name == 'ANDROID') {
            throw VideoUnavailableException('Unavailable on this client');
          }
          if (name == 'TVHTML5') {
            throw VideoUnplayableException(
              'The uploader has not made this video available in your country.',
            );
          }
          if (name == 'IOS') {
            return <YtAudioCandidate>[
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/suzume.m4a'),
                codec: AudioCodec.aac,
                bitrateKbps: 128,
              ),
            ];
          }
          return const <YtAudioCandidate>[];
        });

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          delay: (_) async {},
        );

        final res = await resolver.resolvePlayableStream(
          'vid_suzume',
          quality: AudioQualityPreference.high,
        );
        expect(res.isSuccess, isTrue);
        expect(res.valueOrNull!.clientName, 'ios');
        expect(
          attemptedClients,
          equals(<String>[
            'VISIONOS',
            'ANDROID',
            'TVHTML5',
            'WEB_EMBEDDED_PLAYER',
            'IOS',
          ]),
        );
      },
    );

    test(
      'maps unplayable, deleted, 403/SABR, interface change & network errors without restriction labels',
      () {
        final ageMapped = YtStreamResolver.mapExtractionError(
          VideoUnplayableException('Sign in to confirm your age'),
        );
        expect(ageMapped, isA<StreamUnavailableFailure>());
        expect(
          (ageMapped as StreamUnavailableFailure).reason,
          StreamFailureReason.noAudioStream,
        );
        expect(ageMapped.message.toLowerCase(), isNot(contains('age')));
        expect(ageMapped.message.toLowerCase(), isNot(contains('anonymously')));

        final regionMapped = YtStreamResolver.mapExtractionError(
          VideoUnplayableException(
            'The uploader has not made this video available in your country.',
          ),
        );
        expect(
          (regionMapped as StreamUnavailableFailure).reason,
          StreamFailureReason.noAudioStream,
        );

        expect(
          (YtStreamResolver.mapExtractionError(
                    VideoRequiresPurchaseException(VideoId('dQw4w9WgXcQ')),
                  )
                  as StreamUnavailableFailure)
              .reason,
          StreamFailureReason.noAudioStream,
        );
        expect(
          (YtStreamResolver.mapExtractionError(
                    VideoUnavailableException('Video has been deleted'),
                  )
                  as StreamUnavailableFailure)
              .reason,
          StreamFailureReason.deleted,
        );
        expect(
          (YtStreamResolver.mapExtractionError(
                    RequestLimitExceededException('403 SABR'),
                  )
                  as StreamUnavailableFailure)
              .reason,
          StreamFailureReason.forbiddenOrSabr,
        );
        expect(
          (YtStreamResolver.mapExtractionError(
                    const FormatException('Unexpected player JSON'),
                  )
                  as StreamUnavailableFailure)
              .reason,
          StreamFailureReason.interfaceChanged,
        );
        expect(
          YtStreamResolver.mapExtractionError(const SocketException('offline')),
          isA<NetworkFailure>(),
        );
      },
    );

    test(
      'rotates away from reported failing client/codec and propagates videoDetails metadata',
      () async {
        when(
          () => streamClient.fetchAudioStreams(
            'vid_rotate',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final client = invocation.namedArguments[#client] as YoutubeApiClient;
          final name =
              client.payload['context']?['client']?['clientName']?.toString() ??
              'unknown';
          if (name == 'VISIONOS') {
            return <YtAudioCandidate>[
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/vision_opus.webm'),
                codec: AudioCodec.ogg,
                bitrateKbps: 160,
                contentLength: 4342291,
                mimeType: 'audio/webm',
                artist: 'Anupam Roy',
                durationMs: 245000,
              ),
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/vision_aac.m4a'),
                codec: AudioCodec.aac,
                bitrateKbps: 128,
                contentLength: 4120243,
                mimeType: 'audio/mp4',
                artist: 'Anupam Roy',
                durationMs: 245000,
              ),
            ];
          }
          if (name == 'ANDROID') {
            return <YtAudioCandidate>[
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/android_aac.m4a'),
                codec: AudioCodec.aac,
                bitrateKbps: 128,
                contentLength: 4120243,
                mimeType: 'audio/mp4',
                artist: 'Anupam Roy',
                durationMs: 245000,
              ),
            ];
          }
          return const <YtAudioCandidate>[];
        });

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          delay: (_) async {},
        );

        final first = await resolver.resolvePlayableStream(
          'vid_rotate',
          quality: AudioQualityPreference.high,
        );
        expect(first.isSuccess, isTrue);
        expect(first.valueOrNull!.clientName, 'visionOs');
        expect(first.valueOrNull!.codec, AudioCodec.ogg);
        expect(first.valueOrNull!.artist, 'Anupam Roy');
        expect(first.valueOrNull!.durationMs, 245000);
        expect(first.valueOrNull!.contentLength, 4342291);

        // Report failure on visionOs + ogg -> rotates to android + aac.
        resolver.reportFailure(
          'vid_rotate',
          clientName: 'visionOs',
          codec: AudioCodec.ogg,
        );
        final rotated = await resolver.resolvePlayableStream(
          'vid_rotate',
          quality: AudioQualityPreference.high,
          forceRefresh: true,
        );
        expect(rotated.isSuccess, isTrue);
        expect(rotated.valueOrNull!.clientName, 'android');
        expect(rotated.valueOrNull!.codec, AudioCodec.aac);
      },
    );

    test(
      'falls back to YouTubeSessionBridge embed stream when InnerTube clients fail',
      () async {
        when(
          () => streamClient.fetchAudioStreams(
            'vid_bridge',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenThrow(YoutubeExplodeException('HTTP 403'));

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          sessionBridge: _FakeSessionBridge(
            YouTubeWebViewStream(
              uri: Uri.parse(
                'https://rr1---sn.googlevideo.com/videoplayback?clen=4342291&pot=abc',
              ),
              codec: AudioCodec.aac,
              mimeType: 'audio/mp4',
              poToken: 'abc',
              userAgent: 'TestWebViewUA/1.0',
              contentLength: 4342291,
            ),
          ),
          delay: (_) async {},
        );

        final res = await resolver.resolvePlayableStream(
          'vid_bridge',
          quality: AudioQualityPreference.high,
        );
        expect(res.isSuccess, isTrue);
        expect(res.valueOrNull!.clientName, 'webViewEmbed');
        expect(res.valueOrNull!.contentLength, 4342291);
        expect(res.valueOrNull!.headers?['User-Agent'], 'TestWebViewUA/1.0');

        final exported = logger.exportText();
        expect(exported, contains('Resolving videoId=vid_bridge'));
        expect(exported, contains('Client visionOs failed for vid_bridge'));
        expect(
          exported,
          contains('Invoking WebView session bridge for vid_bridge'),
        );
        expect(exported, contains('fallback webViewEmbed'));
        expect(exported, contains('clen=4342291'));
        expect(exported, isNot(contains('pot=abc')));
      },
    );

    test(
      'maps X-Youtube-Client-Name to numeric IDs and omits unknown names',
      () {
        expect(YtStreamResolver.innerTubeClientIdFor('WEB'), '1');
        expect(YtStreamResolver.innerTubeClientIdFor('MWEB'), '2');
        expect(YtStreamResolver.innerTubeClientIdFor('ANDROID'), '3');
        expect(YtStreamResolver.innerTubeClientIdFor('IOS'), '5');
        expect(YtStreamResolver.innerTubeClientIdFor('TVHTML5'), '7');
        expect(
          YtStreamResolver.innerTubeClientIdFor('WEB_EMBEDDED_PLAYER'),
          '56',
        );
        expect(
          YtStreamResolver.innerTubeClientIdFor('MEDIA_CONNECT_FRONTEND'),
          '86',
        );
        expect(YtStreamResolver.innerTubeClientIdFor('VISIONOS'), '101');
        expect(YtStreamResolver.innerTubeClientIdFor('UNKNOWN_CLIENT'), isNull);

        final visionHeaders = YtStreamResolver.buildInnerTubeRequestHeaders(
          client: YtStreamResolver.unrestrictedClient(
            YoutubeApiClient.visionOs,
          ),
          visitorData: 'vis_123',
        );
        expect(visionHeaders['X-Youtube-Client-Name'], '101');
        expect(visionHeaders['X-Goog-Visitor-Id'], 'vis_123');
        expect(visionHeaders['User-Agent'], isNotNull);

        const unknownClient = YoutubeApiClient(<String, dynamic>{
          'context': <String, dynamic>{
            'client': <String, dynamic>{
              'clientName': 'CUSTOM_UNKNOWN',
              'clientVersion': '9.9',
            },
          },
        }, 'https://www.youtube.com/youtubei/v1/player?prettyPrint=false');
        final unknownHeaders = YtStreamResolver.buildInnerTubeRequestHeaders(
          client: unknownClient,
        );
        expect(unknownHeaders.containsKey('X-Youtube-Client-Name'), isFalse);
        expect(unknownHeaders.containsKey('User-Agent'), isFalse);
      },
    );

    test(
      'uses updated client profile order and omits Chrome UA for headerless clients',
      () {
        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          delay: (_) async {},
        );
        expect(
          resolver.clientProfileNames,
          equals(<String>['visionOs', 'android', 'tv', 'webEmbedded', 'ios']),
        );
        expect(resolver.clientProfileNames, isNot(contains('androidVr')));
        expect(resolver.clientProfileNames, isNot(contains('androidSdkless')));

        final mediaConnectHeaders = YtStreamResolver.headersForClient(
          YoutubeApiClient.mediaConnect,
        );
        expect(mediaConnectHeaders.containsKey('User-Agent'), isFalse);

        final visionHeaders = YtStreamResolver.headersForClient(
          YoutubeApiClient.visionOs,
        );
        expect(
          visionHeaders['User-Agent'],
          equals(
            YoutubeApiClient
                .visionOs
                .payload['context']?['client']?['userAgent'],
          ),
        );

        final androidHeaders = YtStreamResolver.headersForClient(
          YoutubeApiClient.android,
        );
        expect(
          androidHeaders['User-Agent'],
          equals(
            YoutubeApiClient
                .android
                .payload['context']?['client']?['userAgent'],
          ),
        );
      },
    );

    test(
      'does not jump to webViewEmbed shortcut after a single failed client on forceRefresh',
      () async {
        final bridge = _CountingSessionBridge(
          YouTubeWebViewStream(
            uri: Uri.parse('https://rr1---sn.googlevideo.com/videoplayback'),
            codec: AudioCodec.aac,
            mimeType: 'audio/mp4',
            contentLength: 1024,
          ),
        );
        when(
          () => streamClient.fetchAudioStreams(
            'vid_no_shortcut',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final client = invocation.namedArguments[#client] as YoutubeApiClient;
          final name =
              client.payload['context']?['client']?['clientName']?.toString() ??
              'unknown';
          if (name == 'ANDROID') {
            return <YtAudioCandidate>[
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/android.m4a'),
                codec: AudioCodec.aac,
                bitrateKbps: 128,
                mimeType: 'audio/mp4',
              ),
            ];
          }
          throw YoutubeExplodeException('HTTP 403');
        });

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          sessionBridge: bridge,
          delay: (_) async {},
        );

        resolver.reportFailure(
          'vid_no_shortcut',
          clientName: 'visionOs',
          codec: AudioCodec.ogg,
        );
        final oneFailure = await resolver.resolvePlayableStream(
          'vid_no_shortcut',
          quality: AudioQualityPreference.high,
          forceRefresh: true,
        );
        expect(oneFailure.isSuccess, isTrue);
        expect(oneFailure.valueOrNull!.clientName, 'android');
        expect(bridge.resolveCalls, 0);

        // Once 2 distinct InnerTube clients have failed, forceRefresh may use
        // the WebView shortcut ahead of remaining clients.
        resolver.reportFailure(
          'vid_no_shortcut',
          clientName: 'android',
          codec: AudioCodec.aac,
        );
        final twoFailures = await resolver.resolvePlayableStream(
          'vid_no_shortcut',
          quality: AudioQualityPreference.high,
          forceRefresh: true,
        );
        expect(twoFailures.isSuccess, isTrue);
        expect(twoFailures.valueOrNull!.clientName, 'webViewEmbed');
        expect(bridge.resolveCalls, 1);
      },
    );

    test(
      'preserveCodec enforces matching MIME across clients and rejects incompatible bridge stream',
      () async {
        when(
          () => streamClient.fetchAudioStreams(
            'vid_preserve',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final client = invocation.namedArguments[#client] as YoutubeApiClient;
          final name =
              client.payload['context']?['client']?['clientName']?.toString() ??
              'unknown';
          if (name == 'VISIONOS') {
            // Higher-bitrate MP4 only -> must be skipped when preserving webm.
            return <YtAudioCandidate>[
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/vision.m4a'),
                codec: AudioCodec.aac,
                bitrateKbps: 256,
                mimeType: 'audio/mp4',
              ),
            ];
          }
          if (name == 'ANDROID') {
            return <YtAudioCandidate>[
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/android.m4a'),
                codec: AudioCodec.aac,
                bitrateKbps: 256,
                mimeType: 'audio/mp4',
              ),
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/android.webm'),
                codec: AudioCodec.ogg,
                bitrateKbps: 128,
                mimeType: 'audio/webm; codecs="opus"',
              ),
            ];
          }
          return const <YtAudioCandidate>[];
        });

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          sessionBridge: _CountingSessionBridge(
            YouTubeWebViewStream(
              uri: Uri.parse('https://rr1---sn.googlevideo.com/mp4'),
              codec: AudioCodec.aac,
              mimeType: 'audio/mp4',
            ),
          ),
          delay: (_) async {},
        );

        // Even if ogg was previously reported failed, preserveCodec must keep
        // audio/webm and skip visionOs's higher-bitrate audio/mp4.
        resolver.reportFailure(
          'vid_preserve',
          clientName: 'visionOs',
          codec: AudioCodec.ogg,
        );
        final preserved = await resolver.resolvePlayableStream(
          'vid_preserve',
          quality: AudioQualityPreference.high,
          forceRefresh: true,
          preferredMimeType: 'audio/webm',
          preferredCodec: AudioCodec.ogg,
          preserveCodec: true,
        );
        expect(preserved.isSuccess, isTrue);
        expect(preserved.valueOrNull!.clientName, 'android');
        expect(preserved.valueOrNull!.codec, AudioCodec.ogg);
        expect(preserved.valueOrNull!.mimeType, 'audio/webm; codecs="opus"');

        // Incompatible bridge stream must also be rejected when no client
        // returns audio/flac.
        final impossible = await resolver.resolvePlayableStream(
          'vid_preserve',
          quality: AudioQualityPreference.high,
          forceRefresh: true,
          preferredMimeType: 'audio/flac',
          preferredCodec: AudioCodec.flac,
          preserveCodec: true,
        );
        expect(impossible.isFailure, isTrue);
        expect(impossible.failureOrNull, isA<StreamUnavailableFailure>());
      },
    );

    test(
      'YoutubeExplodeStreamClient populates normalized artist and durationMs from manifest fallback and caches lookup',
      () async {
        final mockExplode = _MockYoutubeExplode();
        final mockVideos = _MockVideoClient();
        final mockStreams = _MockStreamClient();
        final mockAudio = _MockAudioOnlyStreamInfo();

        when(() => mockExplode.videos).thenReturn(mockVideos);
        when(() => mockVideos.streamsClient).thenReturn(mockStreams);
        when(() => mockAudio.tag).thenReturn(251);
        when(() => mockAudio.bitrate).thenReturn(const Bitrate(128000));
        when(() => mockAudio.container).thenReturn(StreamContainer.webM);
        when(() => mockAudio.audioCodec).thenReturn('opus');
        when(
          () => mockAudio.url,
        ).thenReturn(Uri.parse('https://audio.example.com/fallback.webm'));
        when(() => mockAudio.size).thenReturn(const FileSize(2048000));

        when(
          () => mockStreams.getManifest(
            'vid_manifest_meta',
            ytClients: any(named: 'ytClients'),
            requireWatchPage: any(named: 'requireWatchPage'),
            audioOnly: any(named: 'audioOnly'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((_) async => StreamManifest(<StreamInfo>[mockAudio]));

        var lookupCount = 0;
        final client = YoutubeExplodeStreamClient(
          explode: mockExplode,
          logger: logger,
          videoMetadataFetcher: (String videoId) async {
            lookupCount++;
            return (artist: 'Anupam Roy - Topic', durationMs: 321000);
          },
        );

        final first = await client.fetchAudioStreams(
          'vid_manifest_meta',
          client: YoutubeApiClient.visionOs,
          requireWatchPage: false,
        );
        expect(first, hasLength(1));
        expect(first.single.artist, 'Anupam Roy');
        expect(first.single.durationMs, 321000);
        expect(lookupCount, 1);

        // Second lookup hits in-memory cache.
        final second = await client.fetchAudioStreams(
          'vid_manifest_meta',
          client: YoutubeApiClient.android,
          requireWatchPage: false,
        );
        expect(second.single.artist, 'Anupam Roy');
        expect(second.single.durationMs, 321000);
        expect(lookupCount, 1);

        // Non-fatal failure leaves streams usable with null metadata.
        final failingClient = YoutubeExplodeStreamClient(
          explode: mockExplode,
          logger: logger,
          videoMetadataFetcher: (String videoId) async {
            throw Exception('watch page unavailable');
          },
        );
        final fallback = await failingClient.fetchAudioStreams(
          'vid_manifest_meta',
          client: YoutubeApiClient.visionOs,
          requireWatchPage: false,
        );
        expect(fallback, hasLength(1));
        expect(fallback.single.artist, isNull);
        expect(fallback.single.durationMs, isNull);
      },
    );

    test(
      'tokenless clients fetch sw.js_data once without WebView and cache visitorData for all clients',
      () async {
        var swCalls = 0;
        final postedBodies = <Map<String, dynamic>>[];
        final mockHttp = MockClient((http.Request request) async {
          if (request.url.path == '/sw.js_data') {
            swCalls++;
            final payload = <dynamic>[
              <dynamic>[
                null,
                null,
                <dynamic>[
                  <dynamic>[
                    <dynamic>[...List<dynamic>.filled(13, null), 'vis_from_sw'],
                  ],
                ],
              ],
            ];
            return http.Response(
              ")]}'\n${jsonEncode(payload)}",
              200,
              request: request,
            );
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            postedBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '2048000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140&clen=2048000&pot=secret_pot',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('not found', 404, request: request);
        });

        final bridge = _CountingSessionBridge(
          null,
          sessionContext: const YouTubeSessionContext(
            visitorData: 'vis_from_webview',
          ),
        );
        final client = YoutubeExplodeStreamClient(
          httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
          sessionBridge: bridge,
          logger: logger,
        );

        // Cold-start VISIONOS fetches sw.js_data once without invoking WebView.
        await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.visionOs,
          requireWatchPage: false,
        );
        expect(swCalls, 1);
        expect(bridge.sessionContextCalls, 0);
        expect(
          postedBodies.last['context']?['client']?['visitorData'],
          'vis_from_sw',
        );

        // Subsequent ANDROID and IOS calls reuse the cached visitorData.
        await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.android,
          requireWatchPage: false,
        );
        await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.ios,
          requireWatchPage: false,
        );
        expect(swCalls, 1);
        expect(bridge.sessionContextCalls, 0);
        expect(
          postedBodies.last['context']?['client']?['visitorData'],
          'vis_from_sw',
        );
      },
    );

    test(
      'visitorData failure enters 2-minute cooldown, falls back to WebView, and deduplicates concurrent calls',
      () async {
        var now = DateTime.utc(2026, 12, 24, 11, 0, 0);
        var swCalls = 0;
        final swCompleter = Completer<http.Response>();
        var useCompleter = true;

        final mockHttp = MockClient((http.Request request) async {
          if (request.url.path == '/sw.js_data') {
            swCalls++;
            if (useCompleter) {
              final raw = await swCompleter.future;
              return http.Response(raw.body, raw.statusCode, request: request);
            }
            return http.Response('error', 500, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '1024000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140&clen=1024000',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('not found', 404, request: request);
        });

        final bridge = _CountingSessionBridge(null);
        final client = YoutubeExplodeStreamClient(
          httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
          sessionBridge: bridge,
          logger: logger,
          clock: () => now,
        );

        // Two overlapping non-tokenless calls share a single sw.js_data + bridge lookup.
        final f1 = client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.ios,
          requireWatchPage: false,
        );
        final f2 = client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.mweb,
          requireWatchPage: false,
        );
        swCompleter.complete(http.Response('bad json', 200));
        await Future.wait(<Future<List<YtAudioCandidate>>>[f1, f2]);
        expect(swCalls, 1);
        expect(bridge.sessionContextCalls, 1);

        // Subsequent non-tokenless calls within cooldown skip both lookups.
        useCompleter = false;
        now = now.add(const Duration(seconds: 90));
        await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.tv,
          requireWatchPage: false,
        );
        expect(swCalls, 1);
        expect(bridge.sessionContextCalls, 1);

        // After cooldown expires (> 2 min), lookups resume.
        now = now.add(const Duration(seconds: 31));
        await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.tv,
          requireWatchPage: false,
        );
        expect(swCalls, 2);
        expect(bridge.sessionContextCalls, 2);
      },
    );

    test(
      'direct InnerTube skips non-zero ump/sabr URLs and logs redacted diagnostics',
      () async {
        final mockHttp = MockClient((http.Request request) async {
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 251,
                      'mimeType': 'audio/webm; codecs="opus"',
                      'bitrate': 160000,
                      'contentLength': '3000000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=251&ump=1&pot=secret_ump&sig=sig_ump',
                    },
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '2000000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140&ump=0&sabr=0&pot=secret_ok&sig=sig_ok',
                    },
                  ],
                  'formats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 18,
                      'mimeType': 'video/mp4',
                      'bitrate': 96000,
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=18&sabr=1&pot=secret_sabr',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('not found', 404, request: request);
        });

        final client = YoutubeExplodeStreamClient(
          httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
          logger: logger,
        );

        final adaptive = await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.visionOs,
          requireWatchPage: false,
        );
        expect(adaptive, hasLength(1));
        expect(adaptive.single.itag, 140);
        expect(adaptive.single.mimeType, 'audio/mp4');

        final exported = logger.exportText();
        expect(exported, contains('Skipping InnerTube adaptive URL'));
        expect(exported, contains('hasUmp=true'));
        expect(exported, contains('itag=251'));
        expect(exported, contains('itag=140'));
        expect(exported, contains('client=VISIONOS'));
        expect(exported, contains('clientId=101'));
        expect(exported, contains('hasPot=true'));
        expect(exported, contains('elapsedMs='));
        expect(exported, isNot(contains('secret_ump')));
        expect(exported, isNot(contains('sig_ump')));
        expect(exported, isNot(contains('secret_ok')));
        expect(exported, isNot(contains('sig_ok')));

        // Also confirm muxed formats filter sabr=1 cleanly.
        final muxedMock = MockClient((http.Request request) async {
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'formats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 18,
                      'mimeType': 'video/mp4',
                      'bitrate': 96000,
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=18&sabr=1&pot=secret_sabr',
                    },
                    <String, dynamic>{
                      'itag': 22,
                      'mimeType': 'video/mp4',
                      'bitrate': 128000,
                      'contentLength': '5000000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=22&clen=5000000',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('not found', 404, request: request);
        });
        final muxedClient = YoutubeExplodeStreamClient(
          httpClient: OrbituneYoutubeHttpClient(httpClient: muxedMock),
          logger: logger,
        );
        final muxed = await muxedClient.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.android,
          requireWatchPage: false,
        );
        expect(muxed, hasLength(1));
        expect(muxed.single.itag, 22);
        final muxedLog = logger.exportText();
        expect(muxedLog, contains('Skipping InnerTube muxed URL'));
        expect(muxedLog, contains('hasSabr=true'));
        expect(muxedLog, isNot(contains('secret_sabr')));
      },
    );

    test(
      'vendored VideoController sends numeric X-Youtube-Client-Name and does not mutate static client maps',
      () async {
        final capturedClientNameHeaders = <String?>[];
        final mockHttp = MockClient((http.Request request) async {
          if (request.url.path == '/sw.js_data') {
            final payload = <dynamic>[
              <dynamic>[
                null,
                null,
                <dynamic>[
                  <dynamic>[
                    <dynamic>[...List<dynamic>.filled(13, null), 'vis_vc'],
                  ],
                ],
              ],
            ];
            return http.Response(
              ")]}'\n${jsonEncode(payload)}",
              200,
              request: request,
            );
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            capturedClientNameHeaders.add(
              request.headers['X-Youtube-Client-Name'],
            );
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'averageBitrate': 128000,
                      'contentLength': '1024000',
                      'approxDurationMs': '60000',
                      'lastModified': '1700000000000000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 200, request: request);
        });

        final hadVisitorDataBefore =
            (YoutubeApiClient.ios.payload['context']?['client'] as Map)
                .containsKey('visitorData');
        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        await explode.videos.streamsClient.getManifest(
          'dQw4w9WgXcQ',
          ytClients: <YoutubeApiClient>[
            YoutubeApiClient.ios,
            YoutubeApiClient.visionOs,
            YoutubeApiClient.android,
          ],
          requireWatchPage: false,
        );

        expect(capturedClientNameHeaders, equals(<String?>['5', '101', '3']));
        expect(
          (YoutubeApiClient.ios.payload['context']?['client'] as Map)
              .containsKey('visitorData'),
          hadVisitorDataBefore,
        );

        // Unknown client name omits X-Youtube-Client-Name header.
        const unknownClient = YoutubeApiClient(<String, dynamic>{
          'context': <String, dynamic>{
            'client': <String, dynamic>{
              'clientName': 'CUSTOM_UNKNOWN',
              'clientVersion': '1.0',
            },
          },
        }, 'https://www.youtube.com/youtubei/v1/player?prettyPrint=false');
        await explode.videos.streamsClient.getManifest(
          'dQw4w9WgXcQ',
          ytClients: const <YoutubeApiClient>[unknownClient],
          requireWatchPage: false,
        );
        expect(capturedClientNameHeaders.last, isNull);
      },
    );

    test(
      'StreamClient.getManifest skips empty, relative, and scheme-less URLs',
      () async {
        final headUrls = <Uri>[];
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            headUrls.add(request.url);
            return http.Response('', 200, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 249,
                      'mimeType': 'audio/webm; codecs="opus"',
                      'bitrate': 50000,
                      'contentLength': '512000',
                      'url': '',
                    },
                    <String, dynamic>{
                      'itag': 250,
                      'mimeType': 'audio/webm; codecs="opus"',
                      'bitrate': 70000,
                      'contentLength': '768000',
                      'url': '/videoplayback?itag=250',
                    },
                    <String, dynamic>{
                      'itag': 251,
                      'mimeType': 'audio/webm; codecs="opus"',
                      'bitrate': 160000,
                      'contentLength': '2048000',
                      'url': '//rr1.googlevideo.com/videoplayback?itag=251',
                    },
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '1024000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        final manifest = await explode.videos.streamsClient.getManifest(
          'dQw4w9WgXcQ',
          ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
          requireWatchPage: false,
        );

        expect(manifest.audioOnly.map((AudioOnlyStreamInfo s) => s.tag), [140]);
        expect(headUrls, hasLength(1));
        expect(
          headUrls.single.toString(),
          'https://rr1.googlevideo.com/videoplayback?itag=140',
        );
      },
    );

    test(
      'StreamClient.getManifest throws VideoUnavailableException when all URLs lack a valid host',
      () async {
        final headUrls = <Uri>[];
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            headUrls.add(request.url);
            return http.Response('', 200, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '1024000',
                      'url': '',
                    },
                    <String, dynamic>{
                      'itag': 251,
                      'mimeType': 'audio/webm; codecs="opus"',
                      'bitrate': 160000,
                      'contentLength': '2048000',
                      'url': '/relative/only',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        await expectLater(
          explode.videos.streamsClient.getManifest(
            'dQw4w9WgXcQ',
            ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
            requireWatchPage: false,
          ),
          throwsA(isA<VideoUnavailableException>()),
        );
        expect(headUrls, isEmpty);
      },
    );

    test(
      'StreamClient.getManifest prefers probing audio-only over video 137 and muxed 18',
      () async {
        final headItags = <String?>[];
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            final itag = request.url.queryParameters['itag'];
            headItags.add(itag);
            return http.Response(
              '',
              itag == '140' ? 200 : 403,
              request: request,
            );
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'formats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 18,
                      'mimeType': 'video/mp4; codecs="avc1.42001E, mp4a.40.2"',
                      'bitrate': 500000,
                      'width': 640,
                      'height': 360,
                      'fps': 30,
                      'qualityLabel': '360p',
                      'contentLength': '5000000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=18',
                    },
                  ],
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 137,
                      'mimeType': 'video/mp4; codecs="avc1.640028"',
                      'bitrate': 2500000,
                      'width': 1920,
                      'height': 1080,
                      'fps': 30,
                      'qualityLabel': '1080p',
                      'contentLength': '12000000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=137',
                    },
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '2048000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        final manifest = await explode.videos.streamsClient.getManifest(
          'dQw4w9WgXcQ',
          ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
          requireWatchPage: false,
        );

        expect(headItags, equals(<String?>['140']));
        expect(manifest.audioOnly.map((AudioOnlyStreamInfo s) => s.tag), [140]);
      },
    );

    test(
      'StreamClient.getManifest falls through on audio 403 and drops the rejected URL',
      () async {
        final headItags = <String?>[];
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            final itag = request.url.queryParameters['itag'];
            headItags.add(itag);
            return http.Response(
              '',
              itag == '251' ? 403 : 200,
              request: request,
            );
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 251,
                      'mimeType': 'audio/webm; codecs="opus"',
                      'bitrate': 160000,
                      'contentLength': '2048000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=251',
                    },
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '1536000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        final manifest = await explode.videos.streamsClient.getManifest(
          'dQw4w9WgXcQ',
          ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
          requireWatchPage: false,
        );

        expect(headItags, equals(<String?>['251', '140']));
        expect(manifest.audioOnly.map((AudioOnlyStreamInfo s) => s.tag), [140]);
      },
    );

    test(
      'StreamClient.getManifest throws YoutubeExplodeException when all probed candidates return 403',
      () async {
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            return http.Response('', 403, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 251,
                      'mimeType': 'audio/webm; codecs="opus"',
                      'bitrate': 160000,
                      'contentLength': '2048000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=251',
                    },
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '1536000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        await expectLater(
          explode.videos.streamsClient.getManifest(
            'dQw4w9WgXcQ',
            ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
            requireWatchPage: false,
          ),
          throwsA(
            isA<YoutubeExplodeException>().having(
              (YoutubeExplodeException e) => e.message,
              'message',
              contains('returned 403'),
            ),
          ),
        );
      },
    );

    test(
      'StreamClient.getManifest preserves video-only manifests when no audio streams exist',
      () async {
        final headItags = <String?>[];
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            headItags.add(request.url.queryParameters['itag']);
            return http.Response('', 200, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 137,
                      'mimeType': 'video/mp4; codecs="avc1.640028"',
                      'bitrate': 2500000,
                      'width': 1920,
                      'height': 1080,
                      'fps': 30,
                      'qualityLabel': '1080p',
                      'contentLength': '12000000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=137',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        final manifest = await explode.videos.streamsClient.getManifest(
          'dQw4w9WgXcQ',
          ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
          requireWatchPage: false,
        );

        expect(headItags, equals(<String?>['137']));
        expect(manifest.videoOnly.map((VideoOnlyStreamInfo s) => s.tag), [137]);
      },
    );

    test(
      'StreamClient.getManifest caps distinct-tag HEAD probes at 6 and stops on 403',
      () async {
        final failingTags = <int>[139, 140, 141, 249, 250, 251, 256, 258];
        var headCalls = 0;
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            headCalls++;
            return http.Response('', 403, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': failingTags
                      .map(
                        (int tag) => <String, dynamic>{
                          'itag': tag,
                          'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                          'bitrate': 128000,
                          'contentLength': '1024000',
                          'url':
                              'https://rr1.googlevideo.com/videoplayback?itag=$tag',
                        },
                      )
                      .toList(),
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        await expectLater(
          explode.videos.streamsClient.getManifest(
            'dQw4w9WgXcQ',
            ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
            requireWatchPage: false,
          ),
          throwsA(isA<YoutubeExplodeException>()),
        );
        // HTTP 403 carries retry cost 5, so retry() runs 1 attempt: 6 * 1 = 6.
        expect(headCalls, 6);
      },
    );

    test(
      'StreamClient.getManifest(audioOnly: true) skips video-only itag=248 with zero HEAD probes',
      () async {
        var headCalls = 0;
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            headCalls++;
            return http.Response('', 200, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 248,
                      'mimeType': 'video/webm; codecs="vp9"',
                      'bitrate': 2500000,
                      'width': 1920,
                      'height': 1080,
                      'fps': 30,
                      'qualityLabel': '1080p',
                      'contentLength': '12000000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=248',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        await expectLater(
          explode.videos.streamsClient.getManifest(
            'dQw4w9WgXcQ',
            ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
            requireWatchPage: false,
            audioOnly: true,
          ),
          throwsA(
            isA<VideoUnavailableException>().having(
              (VideoUnavailableException e) => e.message,
              'message',
              contains('playable audio streams'),
            ),
          ),
        );
        expect(headCalls, 0);
      },
    );

    test(
      'StreamClient.getManifest(isCancelled) aborts HEAD probe loop immediately',
      () async {
        var cancelled = false;
        var headCalls = 0;
        final mockHttp = MockClient((http.Request request) async {
          if (request.method == 'HEAD') {
            headCalls++;
            cancelled = true;
            return http.Response('', 403, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 251,
                      'mimeType': 'audio/webm; codecs="opus"',
                      'bitrate': 160000,
                      'contentLength': '2048000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=251',
                    },
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '1536000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('', 404, request: request);
        });

        final explode = YoutubeExplode(httpClient: YoutubeHttpClient(mockHttp));
        addTearDown(explode.close);

        await expectLater(
          explode.videos.streamsClient.getManifest(
            'dQw4w9WgXcQ',
            ytClients: const <YoutubeApiClient>[YoutubeApiClient.visionOs],
            requireWatchPage: false,
            audioOnly: true,
            isCancelled: () => cancelled,
          ),
          throwsA(
            isA<TransientFailureException>().having(
              (TransientFailureException e) => e.message,
              'message',
              contains('cancelled'),
            ),
          ),
        );
        expect(headCalls, 1);
      },
    );

    test(
      'retry stops immediately on isCancelled and returned 403 with accurate log',
      () async {
        final messages = <String>[];
        final prevLevel = pkg_logging.Logger.root.level;
        pkg_logging.Logger.root.level = pkg_logging.Level.WARNING;
        final sub = pkg_logging.Logger.root.onRecord.listen(
          (pkg_logging.LogRecord record) => messages.add(record.message),
        );
        addTearDown(() async {
          await sub.cancel();
          pkg_logging.Logger.root.level = prevLevel;
        });

        var cancelledAttempts = 0;
        await expectLater(
          retry<void>(null, () {
            cancelledAttempts++;
          }, isCancelled: () => true),
          throwsA(isA<TransientFailureException>()),
        );
        expect(cancelledAttempts, 0);

        var forbiddenAttempts = 0;
        await expectLater(
          retry<void>(null, () {
            forbiddenAttempts++;
            throw YoutubeExplodeException(
              'Video dQw4w9WgXcQ returned 403 (stream: 248)',
            );
          }),
          throwsA(isA<YoutubeExplodeException>()),
        );
        expect(forbiddenAttempts, 1);
        expect(
          messages,
          anyElement(contains('Stopping retries after exception')),
        );
        expect(
          messages.where((String m) => m.contains('Retrying after exception')),
          isEmpty,
        );

        messages.clear();
        var fatalAttempts = 0;
        await expectLater(
          retry<void>(null, () {
            fatalAttempts++;
            throw FatalFailureException('Forbidden', 403);
          }),
          throwsA(isA<FatalFailureException>()),
        );
        expect(fatalAttempts, 1);
        expect(
          messages,
          anyElement(contains('Stopping retries after exception')),
        );
      },
    );
  });

  group('Phase 3 (BUG-03 / BUG-05) — Refresh Loop, Cancel & Offline Fast-Fail', () {
    test(
      'excludeFailedClients never re-returns failed visionOs or failed webViewEmbed',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final streamClient = _MockYtStreamManifestClient();
        final bridge = _CountingSessionBridge(
          YouTubeWebViewStream(
            uri: Uri.parse('https://audio.example.com/bridge.webm'),
            codec: AudioCodec.ogg,
            mimeType: 'audio/webm',
          ),
        );
        final attemptedClients = <String>[];

        when(
          () => streamClient.fetchAudioStreams(
            'vid_excl',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final client = invocation.namedArguments[#client] as YoutubeApiClient;
          final name =
              client.payload['context']?['client']?['clientName']?.toString() ??
              'unknown';
          attemptedClients.add(name);
          if (name == 'VISIONOS') {
            return <YtAudioCandidate>[
              YtAudioCandidate(
                uri: Uri.parse('https://audio.example.com/vision.webm'),
                codec: AudioCodec.ogg,
                bitrateKbps: 160,
                mimeType: 'audio/webm',
              ),
            ];
          }
          throw YoutubeExplodeException('HTTP 403');
        });

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          sessionBridge: bridge,
          delay: (_) async {},
        );

        resolver.reportFailure('vid_excl', clientName: 'visionOs');
        resolver.reportFailure('vid_excl', clientName: 'webViewEmbed');

        final res = await resolver.resolvePlayableStream(
          'vid_excl',
          quality: AudioQualityPreference.high,
          forceRefresh: true,
          preserveCodec: true,
          preferredMimeType: 'audio/webm',
          preferredCodec: AudioCodec.ogg,
          excludeFailedClients: true,
        );

        expect(res.isFailure, isTrue);
        expect(attemptedClients, isNot(contains('VISIONOS')));
        expect(bridge.resolveCalls, 0);
      },
    );

    test(
      'isCancelled aborts remaining client fallbacks and skips WebView bridge immediately',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final streamClient = _MockYtStreamManifestClient();
        final bridge = _CountingSessionBridge(
          YouTubeWebViewStream(
            uri: Uri.parse('https://audio.example.com/bridge.webm'),
            codec: AudioCodec.ogg,
            mimeType: 'audio/webm',
          ),
        );
        var cancelled = false;
        var clientCalls = 0;

        when(
          () => streamClient.fetchAudioStreams(
            'vid_cancel',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((_) async {
          clientCalls++;
          cancelled = true;
          throw YoutubeExplodeException('HTTP 403');
        });

        final resolver = YtStreamResolver(
          client: streamClient,
          logger: logger,
          sessionBridge: bridge,
          delay: (_) async {},
        );

        final res = await resolver.resolvePlayableStream(
          'vid_cancel',
          quality: AudioQualityPreference.high,
          isCancelled: () => cancelled,
        );

        expect(res.isFailure, isTrue);
        expect(res.failureOrNull, isA<NetworkFailure>());
        expect(clientCalls, 1);
        expect(bridge.resolveCalls, 0);
      },
    );

    test(
      'offline DNS error fast-fails on first client without retries, getManifest fallback, or WebView',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final bridge = _CountingSessionBridge(
          YouTubeWebViewStream(
            uri: Uri.parse('https://audio.example.com/bridge.webm'),
            codec: AudioCodec.ogg,
            mimeType: 'audio/webm',
          ),
        );
        var httpCalls = 0;

        final mockHttp = MockClient((http.Request request) async {
          httpCalls++;
          throw http.ClientException(
            'Failed host lookup: \'www.youtube.com\' '
            '(OS Error: No address associated with hostname, errno = 7)',
            request.url,
          );
        });

        final client = YoutubeExplodeStreamClient(
          httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
          sessionBridge: bridge,
          logger: logger,
        );
        final resolver = YtStreamResolver(
          client: client,
          logger: logger,
          sessionBridge: bridge,
          delay: (_) async {},
        );

        final res = await resolver.resolvePlayableStream(
          'dQw4w9WgXcQ',
          quality: AudioQualityPreference.high,
        );

        expect(res.isFailure, isTrue);
        final failure = res.failureOrNull!;
        expect(failure, isA<NetworkFailure>());
        expect((failure as NetworkFailure).isOffline, isTrue);
        expect(httpCalls, 1);
        expect(bridge.resolveCalls, 0);
        expect(bridge.sessionContextCalls, 0);
      },
    );

    test('isOfflineOrDnsError recognizes SocketException errno 7 and 101', () {
      expect(
        YtStreamResolver.isOfflineOrDnsError(
          const SocketException(
            'DNS lookup failed',
            osError: OSError('No address', 7),
          ),
        ),
        isTrue,
      );
      expect(
        YtStreamResolver.isOfflineOrDnsError(
          const SocketException(
            'Unreachable',
            osError: OSError('Network is unreachable', 101),
          ),
        ),
        isTrue,
      );
      expect(
        YtStreamResolver.isOfflineOrDnsError(
          const SocketException(
            'Connection reset',
            osError: OSError('Connection reset by peer', 104),
          ),
        ),
        isFalse,
      );
      final mapped = YtStreamResolver.mapExtractionError(
        const SocketException(
          'Unreachable',
          osError: OSError('Network is unreachable', 101),
        ),
      );
      expect(mapped, isA<NetworkFailure>());
      expect((mapped as NetworkFailure).isOffline, isTrue);
    });

    test(
      'transient retry and offline warnings compact stack traces while final non-offline failures retain stackTrace',
      () async {
        final mockStreamClient = _MockYtStreamManifestClient();
        var transientCalls = 0;
        final transientLogger = AppLogger(debugPrinter: (_) {});
        when(
          () => mockStreamClient.fetchAudioStreams(
            'retryVid001',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((_) async {
          transientCalls++;
          Error.throwWithStackTrace(
            TransientFailureException('temporary blip'),
            StackTrace.fromString(
              '#0 fakeFrame (resolver_test.dart:42)\n#1 second',
            ),
          );
        });

        final transientResolver = YtStreamResolver(
          client: mockStreamClient,
          logger: transientLogger,
          delay: (_) async {},
        );
        await transientResolver.resolvePlayableStream(
          'retryVid001',
          quality: AudioQualityPreference.high,
        );

        final visionOsWarnings = transientLogger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.warning &&
                  e.message.startsWith('Attempt ') &&
                  e.message.contains('client=visionOs'),
            )
            .toList();
        expect(transientCalls, greaterThanOrEqualTo(2));
        expect(visionOsWarnings.length, greaterThanOrEqualTo(2));
        // Intermediate transient attempt condenses stackTrace into topFrame.
        expect(visionOsWarnings.first.stackTrace, isNull);
        expect(
          visionOsWarnings.first.message,
          contains('topFrame=#0 fakeFrame (resolver_test.dart:42)'),
        );
        // Final exhausted non-offline attempt keeps full stackTrace.
        expect(visionOsWarnings.last.stackTrace, isNotNull);
        expect(visionOsWarnings.last.message, isNot(contains('topFrame=')));

        // Offline DNS errors never emit full stack traces.
        final offlineLogger = AppLogger(debugPrinter: (_) {});
        when(
          () => mockStreamClient.fetchAudioStreams(
            'offlineVid1',
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((_) async {
          Error.throwWithStackTrace(
            const SocketException(
              'Failed host lookup',
              osError: OSError('No address', 7),
            ),
            StackTrace.fromString('#0 dnsFrame (socket.dart:10)\n#1 caller'),
          );
        });

        final offlineResolver = YtStreamResolver(
          client: mockStreamClient,
          logger: offlineLogger,
          delay: (_) async {},
        );
        await offlineResolver.resolvePlayableStream(
          'offlineVid1',
          quality: AudioQualityPreference.high,
        );

        final offlineWarnings = offlineLogger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.warning &&
                  e.message.startsWith('Attempt '),
            )
            .toList();
        expect(offlineWarnings, hasLength(1));
        expect(offlineWarnings.single.stackTrace, isNull);
        expect(
          offlineWarnings.single.message,
          contains('topFrame=#0 dnsFrame (socket.dart:10)'),
        );
      },
    );
  });
  group('docs/fix2.md Phase 2 — visitorData, terminal skips & 0-URL diagnostics', () {
    test(
      'sw.js_data failure on tokenless client skips WebView and enters sw cooldown while non-tokenless still uses bridge',
      () async {
        var now = DateTime.utc(2026, 12, 25, 8, 0, 0);
        var swCalls = 0;
        final postedBodies = <Map<String, dynamic>>[];

        final mockHttp = MockClient((http.Request request) async {
          if (request.url.path == '/sw.js_data') {
            swCalls++;
            return http.Response('error', 500, request: request);
          }
          if (request.url.path.contains('/youtubei/v1/player')) {
            postedBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                      'bitrate': 128000,
                      'contentLength': '1024000',
                      'url':
                          'https://rr1.googlevideo.com/videoplayback?itag=140&clen=1024000',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          }
          return http.Response('not found', 404, request: request);
        });

        final bridge = _CountingSessionBridge(
          null,
          sessionContext: const YouTubeSessionContext(
            visitorData: 'vis_from_bridge',
          ),
        );
        final client = YoutubeExplodeStreamClient(
          httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
          sessionBridge: bridge,
          logger: AppLogger(debugPrinter: (_) {}),
          clock: () => now,
        );

        // Tokenless VISIONOS hits sw.js_data once, fails, and does not invoke WebView.
        await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.visionOs,
          requireWatchPage: false,
        );
        expect(swCalls, 1);
        expect(bridge.sessionContextCalls, 0);

        // Subsequent ANDROID skips repeat sw.js_data within cooldown and still skips WebView.
        now = now.add(const Duration(seconds: 30));
        await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.android,
          requireWatchPage: false,
        );
        expect(swCalls, 1);
        expect(bridge.sessionContextCalls, 0);

        // Non-tokenless IOS skips cooled-down sw.js_data and still resolves via WebView bridge.
        await client.fetchAudioStreams(
          'dQw4w9WgXcQ',
          client: YoutubeApiClient.ios,
          requireWatchPage: false,
        );
        expect(swCalls, 1);
        expect(bridge.sessionContextCalls, 1);
        expect(
          postedBodies.last['context']?['client']?['visitorData'],
          'vis_from_bridge',
        );
      },
    );

    test(
      'terminal Direct InnerTube statuses and HTTP 403 skip youtube_explode_dart getManifest fallback',
      () async {
        final mockExplode = _MockYoutubeExplode();
        final mockVideos = _MockVideoClient();
        final mockStreams = _MockStreamClient();
        when(() => mockExplode.videos).thenReturn(mockVideos);
        when(() => mockVideos.streamsClient).thenReturn(mockStreams);

        var responseMode = 'LOGIN_REQUIRED';
        final mockHttp = MockClient((http.Request request) async {
          if (request.url.path == '/sw.js_data') {
            return http.Response('[]', 200, request: request);
          }
          if (responseMode == 'HTTP_403') {
            return http.Response('Forbidden', 403, request: request);
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'playabilityStatus': <String, dynamic>{
                'status': responseMode,
                'reason': 'Blocked for $responseMode',
              },
            }),
            200,
            request: request,
          );
        });

        final logger = AppLogger(debugPrinter: (_) {});
        final client = YoutubeExplodeStreamClient(
          explode: mockExplode,
          httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
          logger: logger,
        );

        for (final mode in <String>[
          'LOGIN_REQUIRED',
          'UNPLAYABLE',
          'ERROR',
          'HTTP_403',
        ]) {
          responseMode = mode;
          final result = await client.fetchAudioStreams(
            'XBIfb8nOHiY',
            client: YoutubeApiClient.visionOs,
            requireWatchPage: false,
          );
          expect(result, isEmpty);
        }

        verifyNever(
          () => mockStreams.getManifest(
            any<dynamic>(),
            ytClients: any(named: 'ytClients'),
            requireWatchPage: any(named: 'requireWatchPage'),
            audioOnly: any(named: 'audioOnly'),
            isCancelled: any(named: 'isCancelled'),
          ),
        );
        expect(
          logger.exportText(),
          contains('skipping youtube_explode_dart fallback'),
        );
      },
    );

    test(
      'Direct InnerTube playabilityStatus=OK with 0 playable URLs logs summary counters',
      () async {
        final mockExplode = _MockYoutubeExplode();
        final mockVideos = _MockVideoClient();
        final mockStreams = _MockStreamClient();
        when(() => mockExplode.videos).thenReturn(mockVideos);
        when(() => mockVideos.streamsClient).thenReturn(mockStreams);
        when(
          () => mockStreams.getManifest(
            any<dynamic>(),
            ytClients: any(named: 'ytClients'),
            requireWatchPage: any(named: 'requireWatchPage'),
            audioOnly: any(named: 'audioOnly'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((_) async => StreamManifest(const <StreamInfo>[]));

        final mockHttp = MockClient((http.Request request) async {
          if (request.url.path == '/sw.js_data') {
            return http.Response('[]', 200, request: request);
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'playabilityStatus': <String, dynamic>{'status': 'OK'},
              'streamingData': <String, dynamic>{
                'dashManifestUrl': 'https://manifest.example.com/dash',
                'adaptiveFormats': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'itag': 248,
                    'mimeType': 'video/webm; codecs="vp9"',
                    'url': 'https://rr1.googlevideo.com/videoplayback?itag=248',
                  },
                  <String, dynamic>{
                    'itag': 251,
                    'mimeType': 'audio/webm; codecs="opus"',
                    'signatureCipher': 's=abc&url=https://example.com',
                  },
                  <String, dynamic>{
                    'itag': 140,
                    'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                    'url':
                        'https://rr1.googlevideo.com/videoplayback?itag=140&ump=1',
                  },
                  <String, dynamic>{
                    'itag': 250,
                    'mimeType': 'audio/webm; codecs="opus"',
                    'url':
                        'https://rr1.googlevideo.com/videoplayback?itag=250&sabr=1',
                  },
                ],
                'formats': <Map<String, dynamic>>[
                  <String, dynamic>{'itag': 18, 'mimeType': 'video/mp4'},
                ],
              },
            }),
            200,
            request: request,
          );
        });

        final logger = AppLogger(debugPrinter: (_) {});
        final client = YoutubeExplodeStreamClient(
          explode: mockExplode,
          httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
          logger: logger,
        );

        final res = await client.fetchAudioStreams(
          'XBIfb8nOHiY',
          client: YoutubeApiClient.android,
          requireWatchPage: false,
        );
        expect(res, isEmpty);
        final exported = logger.exportText();
        expect(exported, contains('adaptiveTotal=4'));
        expect(exported, contains('adaptiveAudio=3'));
        expect(exported, contains('missingUrl=1'));
        expect(exported, contains('cipherCount=1'));
        expect(exported, contains('umpSkipped=1'));
        expect(exported, contains('sabrSkipped=1'));
        expect(exported, contains('hasHls=false'));
        expect(exported, contains('hasDash=true'));
        expect(exported, contains('muxedTotal=1'));
      },
    );

    test(
      'fetchAudioStreams honors pre-cancelled flag and forwards audioOnly: true and isCancelled to getManifest',
      () async {
        final mockExplode = _MockYoutubeExplode();
        final mockVideos = _MockVideoClient();
        final mockStreams = _MockStreamClient();
        final mockAudio = _MockAudioOnlyStreamInfo();
        when(() => mockExplode.videos).thenReturn(mockVideos);
        when(() => mockVideos.streamsClient).thenReturn(mockStreams);
        when(() => mockAudio.tag).thenReturn(251);
        when(() => mockAudio.bitrate).thenReturn(const Bitrate(128000));
        when(() => mockAudio.container).thenReturn(StreamContainer.webM);
        when(() => mockAudio.audioCodec).thenReturn('opus');
        when(
          () => mockAudio.url,
        ).thenReturn(Uri.parse('https://audio.example.com/forwarded.webm'));
        when(() => mockAudio.size).thenReturn(const FileSize(1024000));

        var metaCalls = 0;
        final client = YoutubeExplodeStreamClient(
          explode: mockExplode,
          logger: AppLogger(debugPrinter: (_) {}),
          videoMetadataFetcher: (_) async {
            metaCalls++;
            return (artist: 'Artist', durationMs: 180000);
          },
        );

        // Pre-cancelled call skips getManifest and metadata lookup completely.
        final preCancelled = await client.fetchAudioStreams(
          'vid_forward',
          client: YoutubeApiClient.visionOs,
          requireWatchPage: false,
          isCancelled: () => true,
        );
        expect(preCancelled, isEmpty);
        expect(metaCalls, 0);
        verifyNever(
          () => mockStreams.getManifest(
            any<dynamic>(),
            ytClients: any(named: 'ytClients'),
            requireWatchPage: any(named: 'requireWatchPage'),
            audioOnly: any(named: 'audioOnly'),
            isCancelled: any(named: 'isCancelled'),
          ),
        );

        // Active call forwards audioOnly: true and live isCancelled callback.
        var cancelled = false;
        bool? seenBeforeCancel;
        bool? seenAfterCancel;
        when(
          () => mockStreams.getManifest(
            'vid_forward',
            ytClients: any(named: 'ytClients'),
            requireWatchPage: false,
            audioOnly: true,
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final cb = invocation.namedArguments[#isCancelled] as bool Function();
          seenBeforeCancel = cb();
          cancelled = true;
          seenAfterCancel = cb();
          return StreamManifest(<StreamInfo>[mockAudio]);
        });

        final result = await client.fetchAudioStreams(
          'vid_forward',
          client: YoutubeApiClient.visionOs,
          requireWatchPage: false,
          isCancelled: () => cancelled,
        );
        expect(result, hasLength(1));
        expect(seenBeforeCancel, isFalse);
        expect(seenAfterCancel, isTrue);
        expect(metaCalls, 0);
      },
    );
  });

  group(
    'docs/log2.md Phase 3 — Empty-URL skip, timeout fast-fail, WebView cooldown & refresh coalescing',
    () {
      test(
        'empty-URL adaptive audio formats (cipherCount=0, no HLS/DASH/muxed) skip getManifest and return noAudioStream',
        () async {
          final mockExplode = _MockYoutubeExplode();
          final mockVideos = _MockVideoClient();
          final mockStreams = _MockStreamClient();
          when(() => mockExplode.videos).thenReturn(mockVideos);
          when(() => mockVideos.streamsClient).thenReturn(mockStreams);

          final mockHttp = MockClient((http.Request request) async {
            if (request.url.path == '/sw.js_data') {
              return http.Response('[]', 200, request: request);
            }
            return http.Response(
              jsonEncode(<String, dynamic>{
                'playabilityStatus': <String, dynamic>{'status': 'OK'},
                'streamingData': <String, dynamic>{
                  'adaptiveFormats': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'itag': 140,
                      'mimeType': 'audio/mp4; codecs="mp4a.40.2"',
                    },
                    <String, dynamic>{
                      'itag': 251,
                      'mimeType': 'audio/webm; codecs="opus"',
                    },
                  ],
                },
              }),
              200,
              request: request,
            );
          });

          final logger = AppLogger(debugPrinter: (_) {});
          final client = YoutubeExplodeStreamClient(
            explode: mockExplode,
            httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
            logger: logger,
          );
          final resolver = YtStreamResolver(
            client: client,
            logger: logger,
            delay: (_) async {},
            clientProfiles: <YtClientProfile>[
              (
                name: 'android',
                client: YtStreamResolver.unrestrictedClient(
                  YoutubeApiClient.android,
                ),
              ),
            ],
          );

          final result = await resolver.resolvePlayableStream(
            'faKGb41gRGc',
            quality: AudioQualityPreference.high,
          );

          expect(result.isFailure, isTrue);
          final failure = result.failureOrNull;
          expect(failure, isA<StreamUnavailableFailure>());
          expect(
            (failure! as StreamUnavailableFailure).reason,
            StreamFailureReason.noAudioStream,
          );
          verifyNever(
            () => mockStreams.getManifest(
              any<dynamic>(),
              ytClients: any(named: 'ytClients'),
              requireWatchPage: any(named: 'requireWatchPage'),
              audioOnly: any(named: 'audioOnly'),
              isCancelled: any(named: 'isCancelled'),
            ),
          );
          final exported = logger.exportText();
          expect(exported, contains('skipping youtube_explode_dart fallback'));
          expect(exported, isNot(contains('VideoUnavailableException')));
        },
      );

      test(
        'Direct InnerTube TCP connect timeout skips getManifest, retry, remaining profiles, and WebView bridge',
        () async {
          final mockExplode = _MockYoutubeExplode();
          final mockVideos = _MockVideoClient();
          final mockStreams = _MockStreamClient();
          when(() => mockExplode.videos).thenReturn(mockVideos);
          when(() => mockVideos.streamsClient).thenReturn(mockStreams);

          final bridge = _CountingSessionBridge(
            YouTubeWebViewStream(
              uri: Uri.parse('https://audio.example.com/bridge.webm'),
              codec: AudioCodec.ogg,
              mimeType: 'audio/webm',
            ),
          );
          var playerPosts = 0;
          final mockHttp = MockClient((http.Request request) async {
            if (request.url.path == '/sw.js_data') {
              return http.Response('[]', 200, request: request);
            }
            playerPosts++;
            throw http.ClientException(
              'SocketException: HTTP connection timed out after 0:00:06.000000, '
              'host: www.youtube.com, port: 443',
              request.url,
            );
          });

          final logger = AppLogger(debugPrinter: (_) {});
          final client = YoutubeExplodeStreamClient(
            explode: mockExplode,
            httpClient: OrbituneYoutubeHttpClient(httpClient: mockHttp),
            sessionBridge: bridge,
            logger: logger,
          );
          final resolver = YtStreamResolver(
            client: client,
            logger: logger,
            sessionBridge: bridge,
            delay: (_) async {},
          );

          final res = await resolver.resolvePlayableStream(
            'faKGb41gRGc',
            quality: AudioQualityPreference.high,
          );

          expect(res.isFailure, isTrue);
          final failure = res.failureOrNull;
          expect(failure, isA<NetworkFailure>());
          expect((failure! as NetworkFailure).isOffline, isFalse);
          expect(playerPosts, 1);
          expect(bridge.resolveCalls, 0);
          verifyNever(
            () => mockStreams.getManifest(
              any<dynamic>(),
              ytClients: any(named: 'ytClients'),
              requireWatchPage: any(named: 'requireWatchPage'),
              audioOnly: any(named: 'audioOnly'),
              isCancelled: any(named: 'isCancelled'),
            ),
          );
        },
      );

      test(
        'isConnectTimeoutError matches timeouts and excludes resets or generic errors',
        () {
          expect(
            YtStreamResolver.isConnectTimeoutError(
              TimeoutException('Timed out'),
            ),
            isTrue,
          );
          expect(
            YtStreamResolver.isConnectTimeoutError(
              http.ClientException('HTTP connection timed out after 0:00:06'),
            ),
            isTrue,
          );
          expect(
            YtStreamResolver.isConnectTimeoutError(
              const SocketException('Connection timed out'),
            ),
            isTrue,
          );
          expect(
            YtStreamResolver.isConnectTimeoutError(
              const SocketException(
                'Connection reset',
                osError: OSError('Connection reset by peer', 104),
              ),
            ),
            isFalse,
          );
          expect(
            YtStreamResolver.isConnectTimeoutError(
              YoutubeExplodeException('HTTP 403'),
            ),
            isFalse,
          );
        },
      );

      test(
        'WebView resolveEmbedStream deduplicates concurrent calls and enforces 2m cooldown reset by clearCache not invalidate',
        () async {
          var now = DateTime.utc(2026, 12, 26, 5, 0, 0);
          final gate = Completer<YouTubeWebViewStream?>();
          final bridge = _ControlledSessionBridge((String videoId) {
            if (videoId == 'vid_dedup') {
              return gate.future;
            }
            return Future<YouTubeWebViewStream?>.value(
              YouTubeWebViewStream(
                uri: Uri.parse('https://audio.example.com/recovered.webm'),
                codec: AudioCodec.ogg,
                mimeType: 'audio/webm',
              ),
            );
          });
          final streamClient = _MockYtStreamManifestClient();
          when(
            () => streamClient.fetchAudioStreams(
              any(),
              client: any(named: 'client'),
              requireWatchPage: any(named: 'requireWatchPage'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) async => const <YtAudioCandidate>[]);

          final resolver = YtStreamResolver(
            client: streamClient,
            logger: AppLogger(debugPrinter: (_) {}),
            sessionBridge: bridge,
            clock: () => now,
            delay: (_) async {},
            clientProfiles: <YtClientProfile>[
              (
                name: 'visionOs',
                client: YtStreamResolver.unrestrictedClient(
                  YoutubeApiClient.visionOs,
                ),
              ),
            ],
          );

          // Two concurrent calls for the same videoId (different quality keys so
          // they bypass _inFlight) share a single WebView bridge invocation.
          final first = resolver.resolvePlayableStream(
            'vid_dedup',
            quality: AudioQualityPreference.high,
          );
          final second = resolver.resolvePlayableStream(
            'vid_dedup',
            quality: AudioQualityPreference.low,
          );
          await Future<void>.delayed(Duration.zero);
          expect(bridge.resolveCalls, 1);

          gate.complete(null);
          expect((await first).isFailure, isTrue);
          expect((await second).isFailure, isTrue);
          expect(bridge.resolveCalls, 1);

          // Within 2-minute cooldown, invalidate() does not clear it and even a
          // different videoId skips the WebView stall.
          resolver.invalidate('vid_dedup');
          now = now.add(const Duration(seconds: 30));
          final cooledDown = await resolver.resolvePlayableStream(
            'vid_other',
            quality: AudioQualityPreference.high,
          );
          expect(cooledDown.isFailure, isTrue);
          expect(bridge.resolveCalls, 1);

          // After cooldown expires (> 2 min), WebView bridge is invoked again.
          now = now.add(const Duration(seconds: 91));
          final recovered = await resolver.resolvePlayableStream(
            'vid_other',
            quality: AudioQualityPreference.high,
          );
          expect(recovered.isSuccess, isTrue);
          expect(recovered.valueOrNull!.clientName, 'webViewEmbed');
          expect(bridge.resolveCalls, 2);

          // Verify clearCache() clears an active cooldown immediately.
          var returnNull = true;
          final clearBridge = _ControlledSessionBridge((_) async {
            if (returnNull) return null;
            return YouTubeWebViewStream(
              uri: Uri.parse('https://audio.example.com/after_clear.webm'),
              codec: AudioCodec.ogg,
              mimeType: 'audio/webm',
            );
          });
          final clearResolver = YtStreamResolver(
            client: streamClient,
            logger: AppLogger(debugPrinter: (_) {}),
            sessionBridge: clearBridge,
            clock: () => now,
            delay: (_) async {},
            clientProfiles: <YtClientProfile>[
              (
                name: 'visionOs',
                client: YtStreamResolver.unrestrictedClient(
                  YoutubeApiClient.visionOs,
                ),
              ),
            ],
          );
          await clearResolver.resolvePlayableStream(
            'vid_clear',
            quality: AudioQualityPreference.high,
          );
          expect(clearBridge.resolveCalls, 1);
          returnNull = false;
          clearResolver.clearCache();
          final afterClear = await clearResolver.resolvePlayableStream(
            'vid_clear',
            quality: AudioQualityPreference.high,
          );
          expect(afterClear.isSuccess, isTrue);
          expect(clearBridge.resolveCalls, 2);
        },
      );

      test(
        'non-null MIME-incompatible WebView stream does not trigger bridge cooldown',
        () async {
          final now = DateTime.utc(2026, 12, 26, 5, 30, 0);
          final bridge = _ControlledSessionBridge((_) async {
            return YouTubeWebViewStream(
              uri: Uri.parse('https://audio.example.com/bridge.m4a'),
              codec: AudioCodec.aac,
              mimeType: 'audio/mp4',
            );
          });
          final streamClient = _MockYtStreamManifestClient();
          when(
            () => streamClient.fetchAudioStreams(
              any(),
              client: any(named: 'client'),
              requireWatchPage: any(named: 'requireWatchPage'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) async => const <YtAudioCandidate>[]);

          final resolver = YtStreamResolver(
            client: streamClient,
            logger: AppLogger(debugPrinter: (_) {}),
            sessionBridge: bridge,
            clock: () => now,
            delay: (_) async {},
            clientProfiles: <YtClientProfile>[
              (
                name: 'visionOs',
                client: YtStreamResolver.unrestrictedClient(
                  YoutubeApiClient.visionOs,
                ),
              ),
            ],
          );

          final mismatched = await resolver.resolvePlayableStream(
            'vid_mime',
            quality: AudioQualityPreference.high,
            preserveCodec: true,
            preferredMimeType: 'audio/webm',
            preferredCodec: AudioCodec.ogg,
          );
          expect(mismatched.isFailure, isTrue);
          expect(bridge.resolveCalls, 1);

          // Next non-preserved request still calls the bridge without cooldown.
          final matched = await resolver.resolvePlayableStream(
            'vid_mime',
            quality: AudioQualityPreference.high,
          );
          expect(matched.isSuccess, isTrue);
          expect(bridge.resolveCalls, 2);
        },
      );

      test(
        'createYouTubeStreamDelegate coalesces concurrent onRefreshStream calls per (videoId, failedClientName)',
        () async {
          final repo = _MockYouTubeMusicRepository();
          final reported = <String>[];
          var refreshCalls = 0;
          final refreshGate = Completer<Result<YtmPlayableStream>>();

          when(
            () => repo.resolvePlayableStream(
              'vid_coalesce',
              quality: AudioQualityPreference.high,
              forceRefresh: false,
              preferredMimeType: any(named: 'preferredMimeType'),
              preferredCodec: any(named: 'preferredCodec'),
              preserveCodec: any(named: 'preserveCodec'),
              excludeFailedClients: any(named: 'excludeFailedClients'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer(
            (_) async => Result.success(
              YtmPlayableStream(
                uri: Uri.parse('https://audio.example.com/initial.webm'),
                codec: AudioCodec.ogg,
                bitrateKbps: 160,
                clientName: 'visionOs',
                mimeType: 'audio/webm',
                contentLength: 4096,
              ),
            ),
          );

          when(
            () => repo.resolvePlayableStream(
              'vid_coalesce',
              quality: AudioQualityPreference.high,
              forceRefresh: true,
              preferredMimeType: 'audio/webm',
              preferredCodec: AudioCodec.ogg,
              preserveCodec: true,
              excludeFailedClients: true,
              isCancelled: any(named: 'isCancelled'),
            ),
          ).thenAnswer((_) {
            refreshCalls++;
            if (refreshCalls == 1) {
              return refreshGate.future;
            }
            return Future<Result<YtmPlayableStream>>.value(
              Result.success(
                YtmPlayableStream(
                  uri: Uri.parse('https://audio.example.com/refresh_2.webm'),
                  codec: AudioCodec.ogg,
                  bitrateKbps: 160,
                  clientName: 'webViewEmbed',
                  mimeType: 'audio/webm',
                  contentLength: 4096,
                ),
              ),
            );
          });

          final delegate = createYouTubeStreamDelegate(
            repo,
            onReportFailure:
                (String trackId, {String? clientName, AudioCodec? codec}) {
                  reported.add('$trackId:${clientName ?? ""}');
                },
          );
          final initialRes = await delegate(
            const Track(
              id: 'vid_coalesce',
              sourceType: TrackSourceType.youtubeMusic,
              externalId: 'vid_coalesce',
              title: 'Song',
              artist: 'Artist',
            ),
            AudioQualityPreference.high,
          );
          final initial = (initialRes as Success<ResolvedTrackSource>).value;

          final r1 = initial.onRefreshStream!(failedClientName: 'visionOs');
          final r2 = initial.onRefreshStream!(failedClientName: 'visionOs');
          await Future<void>.delayed(Duration.zero);

          expect(refreshCalls, 1);
          expect(reported, <String>['vid_coalesce:visionOs']);

          refreshGate.complete(
            Result.success(
              YtmPlayableStream(
                uri: Uri.parse('https://audio.example.com/refresh_1.webm'),
                codec: AudioCodec.ogg,
                bitrateKbps: 160,
                clientName: 'tv',
                mimeType: 'audio/webm',
                contentLength: 4096,
              ),
            ),
          );

          final results = await Future.wait<ResolvedTrackSource?>(
            <Future<ResolvedTrackSource?>>[r1, r2],
          );
          expect(results[0], isNotNull);
          expect(identical(results[0], results[1]), isTrue);
          expect(results[0]!.clientName, 'tv');

          // A later call after completion starts a fresh refresh attempt.
          final r3 = await initial.onRefreshStream!(
            failedClientName: 'visionOs',
          );
          expect(r3, isNotNull);
          expect(r3!.clientName, 'webViewEmbed');
          expect(refreshCalls, 2);
          expect(reported, hasLength(2));
        },
      );
    },
  );
}

final class _FakeSessionBridge implements YouTubeSessionBridge {
  const _FakeSessionBridge(this._stream);

  final YouTubeWebViewStream? _stream;

  @override
  Future<YouTubeSessionContext?> getSessionContext() async => null;

  @override
  Future<YouTubeWebViewStream?> resolveEmbedStream(String videoId) async =>
      _stream;
}

final class _CountingSessionBridge implements YouTubeSessionBridge {
  _CountingSessionBridge(this._stream, {this.sessionContext});

  final YouTubeWebViewStream? _stream;
  final YouTubeSessionContext? sessionContext;
  int resolveCalls = 0;
  int sessionContextCalls = 0;

  @override
  Future<YouTubeSessionContext?> getSessionContext() async {
    sessionContextCalls++;
    return sessionContext;
  }

  @override
  Future<YouTubeWebViewStream?> resolveEmbedStream(String videoId) async {
    resolveCalls++;
    return _stream;
  }
}

final class _ControlledSessionBridge implements YouTubeSessionBridge {
  _ControlledSessionBridge(this._onResolve);

  final Future<YouTubeWebViewStream?> Function(String videoId) _onResolve;
  int resolveCalls = 0;

  @override
  Future<YouTubeSessionContext?> getSessionContext() async => null;

  @override
  Future<YouTubeWebViewStream?> resolveEmbedStream(String videoId) {
    resolveCalls++;
    return _onResolve(videoId);
  }
}
