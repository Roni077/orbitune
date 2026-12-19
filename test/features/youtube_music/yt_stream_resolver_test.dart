import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/data/yt_stream_resolver.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class _MockYtStreamManifestClient extends Mock
    implements YtStreamManifestClient {}

void main() {
  setUpAll(() {
    registerFallbackValue(YoutubeApiClient.androidVr);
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

          if (name == 'ANDROID_VR') {
            throw YoutubeExplodeException('HTTP 403 Forbidden');
          }
          if (name == 'TVHTML5') {
            return const <YtAudioCandidate>[];
          }
          if (name == 'ANDROID') {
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
        expect(highRes.valueOrNull!.clientName, 'androidSdkless');
        expect(highRes.valueOrNull!.bitrateKbps, 192);
        expect(highRes.valueOrNull!.codec, AudioCodec.ogg);
        expect(
          attemptedClients,
          equals(<String>['ANDROID_VR', 'TVHTML5', 'ANDROID']),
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

          if (name == 'ANDROID_VR') {
            throw VideoUnplayableException('Sign in to confirm your age');
          }
          if (name == 'TVHTML5') {
            throw VideoUnplayableException(
              'The uploader has not made this video available in your country.',
            );
          }
          if (name == 'ANDROID') {
            throw VideoUnavailableException('Unavailable on this client');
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
          equals(<String>['ANDROID_VR', 'TVHTML5', 'ANDROID', 'IOS']),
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
  });
}
