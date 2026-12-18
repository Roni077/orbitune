import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dart_ytmusic_api/types.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/data/hive_metadata_cache.dart';
import 'package:orbitune/features/youtube_music/data/youtube_music_repository_impl.dart';
import 'package:orbitune/features/youtube_music/data/yt_stream_resolver.dart';
import 'package:orbitune/features/youtube_music/data/ytm_client_adapter.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class MockYtMusicClientAdapter extends Mock implements YtMusicClientAdapter {}

class MockYtStreamManifestClient extends Mock
    implements YtStreamManifestClient {}

void main() {
  setUpAll(() {
    registerFallbackValue(YoutubeApiClient.androidVr);
  });

  group('YtStreamResolver', () {
    late MockYtStreamManifestClient streamClient;
    late AppLogger logger;
    late DateTime currentTime;

    setUp(() {
      streamClient = MockYtStreamManifestClient();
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

  group('YouTubeMusicRepositoryImpl', () {
    late MockYtMusicClientAdapter ytmClient;
    late MockYtStreamManifestClient streamClient;
    late HiveMetadataCache cache;
    late AppLogger logger;
    late DateTime now;
    late bool isOnline;

    setUp(() {
      ytmClient = MockYtMusicClientAdapter();
      streamClient = MockYtStreamManifestClient();
      logger = AppLogger();
      now = DateTime.utc(2026, 12, 16, 6, 0, 0);
      isOnline = true;
      cache = HiveMetadataCache(logger: logger, clock: () => now);
    });

    YouTubeMusicRepositoryImpl createRepo() => YouTubeMusicRepositoryImpl(
      client: ytmClient,
      cache: cache,
      streamResolver: YtStreamResolver(
        client: streamClient,
        logger: logger,
        clock: () => now,
        delay: (_) async {},
      ),
      connectivityService: NetworkConnectivityService(
        checkOverride: () async => isOnline
            ? <ConnectivityResult>[ConnectivityResult.wifi]
            : <ConnectivityResult>[ConnectivityResult.none],
      ),
      logger: logger,
      delay: (_) async {},
    );

    test(
      'metadata retrieval stays decoupled from stream resolution and blocks downloads',
      () async {
        final repo = createRepo();
        when(() => ytmClient.getSong('abc12345678')).thenAnswer(
          (_) async => SongFull(
            type: 'SONG',
            videoId: 'abc12345678',
            name: 'Starlight Drive',
            artist: ArtistBasic(artistId: 'UC_ARTIST_1', name: 'Synth Echo'),
            duration: 215,
            thumbnails: <ThumbnailFull>[
              ThumbnailFull(
                url: 'https://img.example.com/art.jpg',
                width: 544,
                height: 544,
              ),
            ],
            formats: const <dynamic>[],
            adaptiveFormats: const <dynamic>[],
          ),
        );
        when(
          () => streamClient.fetchVideoDescription('abc12345678'),
        ).thenAnswer((_) async => 'Official synthwave single.');
        when(() => ytmClient.getUpNexts('abc12345678')).thenAnswer(
          (_) async => <UpNextsDetails>[
            UpNextsDetails(
              type: 'SONG',
              videoId: 'rel99999999',
              title: 'Neon Horizon',
              artists: ArtistBasic(artistId: 'UC_ARTIST_2', name: 'Arc Light'),
              duration: 190,
              thumbnails: <ThumbnailFull>[],
            ),
          ],
        );

        final res = await repo.getSong('abc12345678');
        expect(res.isSuccess, isTrue);
        final details = res.valueOrNull!;
        expect(details.track.sourceType, TrackSourceType.youtubeMusic);
        expect(details.track.isDownloadable, isFalse);
        expect(details.track.streamUri, isNull);
        expect(details.description, 'Official synthwave single.');
        expect(details.relatedSongs.single.id, 'rel99999999');

        verifyNever(
          () => streamClient.fetchAudioStreams(
            any(),
            client: any(named: 'client'),
            requireWatchPage: any(named: 'requireWatchPage'),
          ),
        );
      },
    );

    test(
      'caches Home sections in HiveMetadataCache and serves stale cache when offline',
      () async {
        final repo = createRepo();
        when(() => ytmClient.getHomeSections()).thenAnswer(
          (_) async => <HomeSection>[
            HomeSection(
              title: 'Trending Now',
              contents: <dynamic>[
                SongDetailed(
                  type: 'SONG',
                  videoId: 'song_000001',
                  name: 'Orbiting Lights',
                  artist: ArtistBasic(artistId: 'UC1', name: 'Lumen'),
                  duration: 180,
                  thumbnails: <ThumbnailFull>[],
                ),
              ],
            ),
          ],
        );

        final first = await repo.getHomeSections();
        expect(first.isSuccess, isTrue);
        expect(first.valueOrNull!.isStale, isFalse);
        expect(
          first.valueOrNull!.data.single.items.single.title,
          'Orbiting Lights',
        );

        // Fresh cache hit does not re-query YTMClient.
        final second = await repo.getHomeSections();
        expect(second.isSuccess, isTrue);
        verify(() => ytmClient.getHomeSections()).called(1);

        // Advance past TTL and go offline -> returns stale fallback cleanly.
        now = now.add(AppConstants.homeCacheTtl + const Duration(minutes: 5));
        isOnline = false;

        final offlineStale = await repo.getHomeSections();
        expect(offlineStale.isSuccess, isTrue);
        expect(offlineStale.valueOrNull!.isStale, isTrue);
        expect(
          offlineStale.valueOrNull!.data.single.items.single.id,
          'song_000001',
        );

        await repo.clearMetadataCache();
        final afterClear = await repo.getHomeSections();
        expect(afterClear.isFailure, isTrue);
        expect(afterClear.failureOrNull, isA<NetworkFailure>());
      },
    );

    test(
      'parses Charts, Moods/Genres, and New Releases browse payloads',
      () async {
        final repo = createRepo();
        when(() => ytmClient.getChartsRaw()).thenAnswer(
          (_) async => <String, Object?>{
            'contents': <String, Object?>{
              'musicResponsiveListItemRenderer': <String, Object?>{
                'navigationEndpoint': <String, Object?>{
                  'watchEndpoint': <String, Object?>{'videoId': 'chart_song_1'},
                },
                'flexColumns': <Object?>[
                  <String, Object?>{
                    'musicResponsiveListItemFlexColumnRenderer':
                        <String, Object?>{
                          'text': <String, Object?>{
                            'runs': <Object?>[
                              <String, Object?>{'text': 'Chart Topper'},
                            ],
                          },
                        },
                  },
                  <String, Object?>{
                    'musicResponsiveListItemFlexColumnRenderer':
                        <String, Object?>{
                          'text': <String, Object?>{
                            'runs': <Object?>[
                              <String, Object?>{'text': 'Solaris'},
                            ],
                          },
                        },
                  },
                ],
              },
            },
          },
        );
        when(() => ytmClient.getMoodsAndGenresRaw()).thenAnswer(
          (_) async => <String, Object?>{
            'gridRenderer': <String, Object?>{
              'items': <Object?>[
                <String, Object?>{
                  'musicNavigationButtonRenderer': <String, Object?>{
                    'buttonText': <String, Object?>{
                      'runs': <Object?>[
                        <String, Object?>{'text': 'Focus'},
                      ],
                    },
                    'clickCommand': <String, Object?>{
                      'browseEndpoint': <String, Object?>{
                        'browseId': 'FEmusic_moods_and_genres_category',
                        'params': 'ggMPOg1uX1JOQWZFeDByc2Jm',
                      },
                    },
                  },
                },
              ],
            },
          },
        );
        when(() => ytmClient.getNewReleasesRaw()).thenAnswer(
          (_) async => <String, Object?>{
            'musicTwoRowItemRenderer': <String, Object?>{
              'title': <String, Object?>{
                'runs': <Object?>[
                  <String, Object?>{'text': 'Lunar Echoes'},
                ],
              },
              'subtitle': <String, Object?>{
                'runs': <Object?>[
                  <String, Object?>{'text': 'Album · Nova'},
                ],
              },
              'navigationEndpoint': <String, Object?>{
                'browseEndpoint': <String, Object?>{'browseId': 'MPREb_lunar'},
              },
            },
          },
        );

        final explore = await repo.getExploreData();
        expect(explore.isSuccess, isTrue);
        final data = explore.valueOrNull!.data;
        expect(data.charts.trendingSongs.single.title, 'Chart Topper');
        expect(data.moods.single.title, 'Focus');
        expect(data.newReleases.single.id, 'MPREb_lunar');
      },
    );

    test(
      'resolveUrl parses YouTube Music & orbitune links and rejects invalid domains',
      () {
        final repo = createRepo();

        final watch = repo.resolveUrl(
          Uri.parse('https://music.youtube.com/watch?v=dQw4w9WgXcQ'),
        );
        expect(watch.isSuccess, isTrue);
        expect(watch.valueOrNull!.kind, YtmUrlTargetKind.song);
        expect(watch.valueOrNull!.routePath, '/song/dQw4w9WgXcQ');

        final playlist = repo.resolveUrl(
          Uri.parse('https://music.youtube.com/playlist?list=PL12345'),
        );
        expect(playlist.valueOrNull!.kind, YtmUrlTargetKind.playlist);
        expect(playlist.valueOrNull!.routePath, '/playlist/PL12345');

        final artist = repo.resolveUrl(
          Uri.parse('https://youtube.com/channel/UC987'),
        );
        expect(artist.valueOrNull!.kind, YtmUrlTargetKind.artist);

        final invalid = repo.resolveUrl(
          Uri.parse('https://example.org/watch?v=123'),
        );
        expect(invalid.isFailure, isTrue);
        expect(invalid.failureOrNull, isA<ValidationFailure>());
      },
    );

    test(
      'extracts nested musicThumbnailRenderer artist avatars from charts',
      () async {
        final repo = createRepo();
        when(() => ytmClient.getChartsRaw()).thenAnswer(
          (_) async => <String, Object?>{
            'contents': <Object?>[
              <String, Object?>{
                'musicResponsiveListItemRenderer': <String, Object?>{
                  'thumbnail': <String, Object?>{
                    'musicThumbnailRenderer': <String, Object?>{
                      'thumbnail': <String, Object?>{
                        'thumbnails': <Object?>[
                          <String, Object?>{
                            'url':
                                '//lh3.googleusercontent.com/artist_s=w120-h120',
                            'width': 120,
                            'height': 120,
                          },
                          <String, Object?>{
                            'url':
                                'https://lh3.googleusercontent.com/artist_s=w544-h544',
                            'width': 544,
                            'height': 544,
                          },
                        ],
                      },
                    },
                  },
                  'flexColumns': <Object?>[
                    <String, Object?>{
                      'musicResponsiveListItemFlexColumnRenderer':
                          <String, Object?>{
                            'text': <String, Object?>{
                              'runs': <Object?>[
                                <String, Object?>{'text': 'Alka Yagnik'},
                              ],
                            },
                          },
                    },
                    <String, Object?>{
                      'musicResponsiveListItemFlexColumnRenderer':
                          <String, Object?>{
                            'text': <String, Object?>{
                              'runs': <Object?>[
                                <String, Object?>{'text': '2.37M subscribers'},
                              ],
                            },
                          },
                    },
                  ],
                  'navigationEndpoint': <String, Object?>{
                    'browseEndpoint': <String, Object?>{
                      'browseId': 'UC_artist_alka',
                    },
                  },
                },
              },
            ],
          },
        );

        final charts = await repo.getCharts();
        expect(charts.isSuccess, isTrue);
        final artists = charts.valueOrNull!.data.topArtists;
        expect(artists, hasLength(1));
        expect(
          artists.single.artworkUrl,
          'https://lh3.googleusercontent.com/artist_s=w544-h544',
        );
      },
    );
  });
}
