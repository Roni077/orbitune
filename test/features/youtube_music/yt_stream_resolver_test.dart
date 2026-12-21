import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/data/yt_session_bridge.dart';
import 'package:orbitune/features/youtube_music/data/yt_stream_resolver.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class _MockYtStreamManifestClient extends Mock
    implements YtStreamManifestClient {}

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
            'TVHTML5',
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
          equals(<String>[
            'visionOs',
            'android',
            'tv',
            'webEmbedded',
            'tvDowngraded',
            'ios',
            'mweb',
            'mediaConnect',
          ]),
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
  });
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
  _CountingSessionBridge(this._stream);

  final YouTubeWebViewStream? _stream;
  int resolveCalls = 0;

  @override
  Future<YouTubeSessionContext?> getSessionContext() async => null;

  @override
  Future<YouTubeWebViewStream?> resolveEmbedStream(String videoId) async {
    resolveCalls++;
    return _stream;
  }
}
