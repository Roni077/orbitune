import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dart_ytmusic_api/types.dart';
import 'package:dart_ytmusic_api/yt_music.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/youtube_music/data/hive_metadata_cache.dart';
import 'package:orbitune/features/youtube_music/data/youtube_music_repository_impl.dart';
import 'package:orbitune/features/youtube_music/data/yt_stream_resolver.dart';
import 'package:orbitune/features/youtube_music/data/ytm_client_adapter.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class MockYtMusicClientAdapter extends Mock implements YtMusicClientAdapter {}

class MockYtStreamManifestClient extends Mock
    implements YtStreamManifestClient {}

class MockYTMusic extends Mock implements YTMusic {}

void main() {
  setUpAll(() {
    registerFallbackValue(YoutubeApiClient.android);
  });

  group('HiveMetadataCache', () {
    test('pruneExpired evicts only expired entries', () async {
      var now = DateTime(2026, 12, 16, 10, 0);
      final cache = HiveMetadataCache(logger: AppLogger(), clock: () => now);

      await cache.write('fresh', const <String, Object?>{
        'ok': true,
      }, ttl: const Duration(minutes: 30));
      await cache.write('short_lived', const <String, Object?>{
        'ok': false,
      }, ttl: const Duration(minutes: 5));

      now = now.add(const Duration(minutes: 10));
      final pruned = await cache.pruneExpired();

      expect(pruned, 1);
      expect(cache.read('fresh'), isNotNull);
      expect(cache.read('short_lived', allowStale: true), isNull);
    });
  });

  group('DartYtMusicClientAdapter', () {
    late MockYTMusic ytMusic;
    late DartYtMusicClientAdapter adapter;

    setUp(() {
      ytMusic = MockYTMusic();
      when(() => ytMusic.hasInitialized).thenReturn(true);
      when(() => ytMusic.getPlaylist(any())).thenAnswer(
        (Invocation invocation) async => PlaylistFull(
          type: 'PLAYLIST',
          playlistId: invocation.positionalArguments.first as String,
          name: 'Test Playlist',
          artist: ArtistBasic(name: 'Test Author'),
          videoCount: 0,
          thumbnails: const <ThumbnailFull>[],
        ),
      );
      when(
        () => ytMusic.getPlaylistVideos(any()),
      ).thenAnswer((_) async => const <VideoDetailed>[]);
      adapter = DartYtMusicClientAdapter(ytMusic: ytMusic);
    });

    test(
      'normalizes playlist IDs with VL prefix for getPlaylist and getPlaylistVideos',
      () async {
        final cases = <String, String>{
          'OLAK5uy_abc': 'VLOLAK5uy_abc',
          'RDCLAK5uy_xyz': 'VLRDCLAK5uy_xyz',
          'RDAMPL123': 'VLRDAMPL123',
          'UU456': 'VLUU456',
          'LL': 'VLLL',
          'LM': 'VLLM',
          'SE': 'VLSE',
          'PL789': 'VLPL789',
          '  OLAK5uy_pad  ': 'VLOLAK5uy_pad',
          'VLPL123': 'VLPL123',
          'VLOLAK5uy_abc': 'VLOLAK5uy_abc',
          '': '',
          '   ': '',
        };

        for (final entry in cases.entries) {
          await adapter.getPlaylist(entry.key);
          await adapter.getPlaylistVideos(entry.key);

          verify(() => ytMusic.getPlaylist(entry.value)).called(1);
          verify(() => ytMusic.getPlaylistVideos(entry.value)).called(1);
        }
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
            isCancelled: any(named: 'isCancelled'),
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

    test(
      'ignores Song/Video/duration tokens when extracting chart artist names',
      () async {
        final repo = createRepo();
        when(() => ytmClient.getChartsRaw()).thenAnswer(
          (_) async => <String, Object?>{
            'contents': <Object?>[
              <String, Object?>{
                'musicResponsiveListItemRenderer': <String, Object?>{
                  'navigationEndpoint': <String, Object?>{
                    'watchEndpoint': <String, Object?>{
                      'videoId': 'd8ko_IqL7q8',
                    },
                  },
                  'flexColumns': <Object?>[
                    <String, Object?>{
                      'musicResponsiveListItemFlexColumnRenderer':
                          <String, Object?>{
                            'text': <String, Object?>{
                              'runs': <Object?>[
                                <String, Object?>{'text': 'Aaro Ekbar'},
                              ],
                            },
                          },
                    },
                    <String, Object?>{
                      'musicResponsiveListItemFlexColumnRenderer':
                          <String, Object?>{
                            'text': <String, Object?>{
                              'runs': <Object?>[
                                <String, Object?>{'text': 'Song'},
                                <String, Object?>{'text': ' • '},
                                <String, Object?>{
                                  'text': 'Rupam Islam',
                                  'navigationEndpoint': <String, Object?>{
                                    'browseEndpoint': <String, Object?>{
                                      'browseId': 'UCxWh0Wsxr6lx1IO_T11TYEA',
                                    },
                                  },
                                },
                                <String, Object?>{'text': ' & '},
                                <String, Object?>{
                                  'text': 'Fossils',
                                  'navigationEndpoint': <String, Object?>{
                                    'browseEndpoint': <String, Object?>{
                                      'browseId': 'UCUr3yWM0o3UVTb3M3euegdA',
                                    },
                                  },
                                },
                                <String, Object?>{'text': ' • '},
                                <String, Object?>{'text': '6:45'},
                              ],
                            },
                          },
                    },
                  ],
                },
              },
            ],
          },
        );

        final charts = await repo.getCharts(forceRefresh: true);
        expect(charts.isSuccess, isTrue);
        final song = charts.valueOrNull!.data.trendingSongs.single;
        expect(song.title, 'Aaro Ekbar');
        expect(song.subtitle, 'Rupam Islam & Fossils');
        expect(song.toTrack().artist, 'Rupam Islam & Fossils');
      },
    );

    test(
      'logs warnings for missing artist metadata and upNexts failures',
      () async {
        final repo = createRepo();

        when(() => ytmClient.getSong('vid_no_artist')).thenAnswer(
          (_) async => SongFull(
            type: 'SONG',
            videoId: 'vid_no_artist',
            name: 'Mystery Track',
            artist: ArtistBasic(name: ''),
            duration: 180,
            thumbnails: const <ThumbnailFull>[],
            formats: const <dynamic>[],
            adaptiveFormats: const <dynamic>[],
          ),
        );
        when(
          () => streamClient.fetchVideoDescription('vid_no_artist'),
        ).thenAnswer((_) async => null);
        when(
          () => ytmClient.getUpNexts('vid_no_artist'),
        ).thenThrow(Exception('upNexts boom'));

        final res = await repo.getSong('vid_no_artist');
        expect(res.isSuccess, isTrue);
        expect(res.valueOrNull!.track.artist, 'Unknown Artist');
        expect(res.valueOrNull!.relatedSongs, isEmpty);

        final warnings = logger.entries
            .where((LogEntry e) => e.level == LogLevel.warning)
            .map((LogEntry e) => e.message)
            .join('\n');
        expect(warnings, contains('_safeGetUpNexts failed'));
        expect(warnings, contains('vid_no_artist'));
        expect(warnings, contains('Missing/unknown artist in getSong'));
      },
    );

    test(
      'strips - Topic suffixes across mappers and drops album fallback in _mapSongDetailed',
      () async {
        final repo = createRepo();

        // Pure '- Topic' strips to empty; album name must never leak as artist.
        when(() => ytmClient.getHomeSections()).thenAnswer(
          (_) async => <HomeSection>[
            HomeSection(
              title: 'Quick Picks',
              contents: <dynamic>[
                SongDetailed(
                  type: 'SONG',
                  videoId: 'song_topic_1',
                  name: 'Amake Aamar Moto Thaakte Dao',
                  artist: ArtistBasic(
                    artistId: 'UC_anupam',
                    name: 'Anupam Roy - Topic',
                  ),
                  album: AlbumBasic(
                    albumId: 'MPREb_1',
                    name: 'Autograph (Original)',
                  ),
                  duration: 321,
                  thumbnails: const <ThumbnailFull>[],
                ),
                SongDetailed(
                  type: 'SONG',
                  videoId: 'song_emdash_2',
                  name: 'Evening Rain',
                  artist: ArtistBasic(
                    artistId: 'UC_rain',
                    name: 'Arijit Singh — topic',
                  ),
                  duration: 210,
                  thumbnails: const <ThumbnailFull>[],
                ),
                SongDetailed(
                  type: 'SONG',
                  videoId: 'song_album_leak',
                  name: 'Aaro Ekbar',
                  artist: ArtistBasic(artistId: 'UC_empty', name: 'Song'),
                  album: AlbumBasic(albumId: 'MPREb_2', name: 'Fossils 2'),
                  duration: 405,
                  thumbnails: const <ThumbnailFull>[],
                ),
                SongDetailed(
                  type: 'SONG',
                  videoId: 'song_pure_topic',
                  name: 'Only Topic',
                  artist: ArtistBasic(name: ' - Topic'),
                  album: AlbumBasic(albumId: 'MPREb_3', name: 'Wrong Album'),
                  duration: 180,
                  thumbnails: const <ThumbnailFull>[],
                ),
              ],
            ),
          ],
        );

        final home = await repo.getHomeSections(forceRefresh: true);
        expect(home.isSuccess, isTrue);
        final items = home.valueOrNull!.data.single.items;
        expect(items[0].subtitle, 'Anupam Roy');
        expect(items[0].toTrack().artist, 'Anupam Roy');
        expect(items[1].subtitle, 'Arijit Singh');
        expect(items[2].subtitle, isEmpty);
        expect(items[2].toTrack().artist, 'Unknown Artist');
        expect(items[3].subtitle, isEmpty);
        expect(items[3].toTrack().artist, 'Unknown Artist');

        // Stale cached item with '- Topic' is also normalized by toTrack().
        const staleItem = YtmDiscoveryItem(
          id: 'stale_1',
          kind: YtmItemKind.song,
          title: 'Cached Track',
          subtitle: 'Anupam Roy - Topic',
        );
        expect(staleItem.toTrack().artist, 'Anupam Roy');

        // getSong also strips '- Topic'.
        when(() => ytmClient.getSong('song_topic_1')).thenAnswer(
          (_) async => SongFull(
            type: 'SONG',
            videoId: 'song_topic_1',
            name: 'Amake Aamar Moto Thaakte Dao',
            artist: ArtistBasic(
              artistId: 'UC_anupam',
              name: 'Anupam Roy - Topic',
            ),
            duration: 321,
            thumbnails: const <ThumbnailFull>[],
            formats: const <dynamic>[],
            adaptiveFormats: const <dynamic>[],
          ),
        );
        when(
          () => streamClient.fetchVideoDescription('song_topic_1'),
        ).thenAnswer((_) async => null);
        when(
          () => ytmClient.getUpNexts('song_topic_1'),
        ).thenAnswer((_) async => const <UpNextsDetails>[]);

        final songRes = await repo.getSong('song_topic_1');
        expect(songRes.isSuccess, isTrue);
        expect(songRes.valueOrNull!.track.artist, 'Anupam Roy');

        // Chart renderers strip '- Topic' on artist runs and two-row subtitles.
        when(() => ytmClient.getChartsRaw()).thenAnswer(
          (_) async => <String, Object?>{
            'contents': <Object?>[
              <String, Object?>{
                'musicResponsiveListItemRenderer': <String, Object?>{
                  'navigationEndpoint': <String, Object?>{
                    'watchEndpoint': <String, Object?>{
                      'videoId': 'chart_topic_1',
                    },
                  },
                  'flexColumns': <Object?>[
                    <String, Object?>{
                      'musicResponsiveListItemFlexColumnRenderer':
                          <String, Object?>{
                            'text': <String, Object?>{
                              'runs': <Object?>[
                                <String, Object?>{'text': 'Chart Topic Song'},
                              ],
                            },
                          },
                    },
                    <String, Object?>{
                      'musicResponsiveListItemFlexColumnRenderer':
                          <String, Object?>{
                            'text': <String, Object?>{
                              'runs': <Object?>[
                                <String, Object?>{
                                  'text': 'Anupam Roy - Topic',
                                  'navigationEndpoint': <String, Object?>{
                                    'browseEndpoint': <String, Object?>{
                                      'browseId': 'UC_anupam',
                                    },
                                  },
                                },
                              ],
                            },
                          },
                    },
                  ],
                },
              },
              <String, Object?>{
                'musicTwoRowItemRenderer': <String, Object?>{
                  'title': <String, Object?>{
                    'runs': <Object?>[
                      <String, Object?>{'text': 'Two Row Topic Song'},
                    ],
                  },
                  'subtitle': <String, Object?>{
                    'runs': <Object?>[
                      <String, Object?>{
                        'text': 'Song • Shreya Ghoshal - Topic',
                      },
                    ],
                  },
                  'navigationEndpoint': <String, Object?>{
                    'watchEndpoint': <String, Object?>{'videoId': 'two_row_1'},
                  },
                },
              },
            ],
          },
        );
        final charts = await repo.getCharts(forceRefresh: true);
        expect(charts.isSuccess, isTrue);
        final chartSongs = charts.valueOrNull!.data.trendingSongs;
        expect(
          chartSongs
              .firstWhere((YtmDiscoveryItem e) => e.id == 'chart_topic_1')
              .subtitle,
          'Anupam Roy',
        );
        expect(
          chartSongs
              .firstWhere((YtmDiscoveryItem e) => e.id == 'two_row_1')
              .subtitle,
          'Shreya Ghoshal',
        );
      },
    );

    test(
      'deduplicates missing-artist logs per (source, id) across rebuilds',
      () async {
        final repo = createRepo();
        when(() => ytmClient.getHomeSections()).thenAnswer(
          (_) async => <HomeSection>[
            HomeSection(
              title: 'Quick Picks',
              contents: <dynamic>[
                SongDetailed(
                  type: 'SONG',
                  videoId: 'dup_song_1',
                  name: 'Song One',
                  artist: ArtistBasic(name: '6:11'),
                  duration: 371,
                  thumbnails: const <ThumbnailFull>[],
                ),
                VideoDetailed(
                  type: 'VIDEO',
                  videoId: 'dup_vid_1',
                  name: 'Video One',
                  artist: ArtistBasic(name: 'Video'),
                  duration: 210,
                  thumbnails: const <ThumbnailFull>[],
                ),
              ],
            ),
          ],
        );

        await repo.getHomeSections(forceRefresh: true);
        await repo.getHomeSections(forceRefresh: true);

        final songDebugs = logger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.debug &&
                  e.message.contains('in _mapSongDetailed for id=dup_song_1'),
            )
            .length;
        final songWarnings = logger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.warning &&
                  e.message.contains('in _mapSongDetailed for id=dup_song_1'),
            )
            .length;
        final videoDebugs = logger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.debug &&
                  e.message.contains('in _mapVideoDetailed for id=dup_vid_1'),
            )
            .length;
        final videoWarnings = logger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.warning &&
                  e.message.contains('in _mapVideoDetailed for id=dup_vid_1'),
            )
            .length;
        expect(songDebugs, 1);
        expect(songWarnings, 0);
        expect(videoDebugs, 1);
        expect(videoWarnings, 0);

        // Same videoId from a different source still logs once.
        when(() => ytmClient.getSong('dup_song_1')).thenAnswer(
          (_) async => SongFull(
            type: 'SONG',
            videoId: 'dup_song_1',
            name: 'Song One',
            artist: ArtistBasic(name: ''),
            duration: 371,
            thumbnails: const <ThumbnailFull>[],
            formats: const <dynamic>[],
            adaptiveFormats: const <dynamic>[],
          ),
        );
        when(
          () => streamClient.fetchVideoDescription('dup_song_1'),
        ).thenAnswer((_) async => null);
        when(
          () => ytmClient.getUpNexts('dup_song_1'),
        ).thenAnswer((_) async => const <UpNextsDetails>[]);

        await repo.getSong('dup_song_1');

        final getSongWarnings = logger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.warning &&
                  e.message.contains('in getSong for id=dup_song_1'),
            )
            .length;
        expect(getSongWarnings, 1);
      },
    );

    test(
      'evicts oldest missing-artist dedupe key once bounded cap is reached',
      () async {
        final repo = createRepo();
        final songs = List<SongDetailed>.generate(
          257,
          (int i) => SongDetailed(
            type: 'SONG',
            videoId: 'cap_song_$i',
            name: 'Track $i',
            artist: ArtistBasic(name: '4:00'),
            duration: 240,
            thumbnails: const <ThumbnailFull>[],
          ),
        );
        when(() => ytmClient.getHomeSections()).thenAnswer(
          (_) async => <HomeSection>[
            HomeSection(title: 'Quick Picks', contents: songs),
          ],
        );

        await repo.getHomeSections(forceRefresh: true);

        // Re-mapping cap_song_0 after 256 newer keys logs again (FIFO eviction).
        when(() => ytmClient.getHomeSections()).thenAnswer(
          (_) async => <HomeSection>[
            HomeSection(
              title: 'Quick Picks',
              contents: <dynamic>[songs.first, songs.last],
            ),
          ],
        );
        await repo.getHomeSections(forceRefresh: true);

        final firstKeyDebugs = logger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.debug &&
                  e.message.contains('in _mapSongDetailed for id=cap_song_0 '),
            )
            .length;
        final lastKeyDebugs = logger.entries
            .where(
              (LogEntry e) =>
                  e.level == LogLevel.debug &&
                  e.message.contains(
                    'in _mapSongDetailed for id=cap_song_256 ',
                  ),
            )
            .length;
        expect(firstKeyDebugs, 2);
        expect(lastKeyDebugs, 1);
      },
    );

    test(
      'downgrades known non-artist tokens to debug and keeps unexpected ones at warning',
      () async {
        final repo = createRepo();
        when(() => ytmClient.getHomeSections()).thenAnswer(
          (_) async => <HomeSection>[
            HomeSection(
              title: 'Quick Picks',
              contents: <dynamic>[
                VideoDetailed(
                  type: 'VIDEO',
                  videoId: 'lvl_video',
                  name: 'Vid',
                  artist: ArtistBasic(name: '  video '),
                  duration: 200,
                  thumbnails: const <ThumbnailFull>[],
                ),
                SongDetailed(
                  type: 'SONG',
                  videoId: 'lvl_song',
                  name: 'Sng',
                  artist: ArtistBasic(name: 'Song'),
                  duration: 180,
                  thumbnails: const <ThumbnailFull>[],
                ),
                SongDetailed(
                  type: 'SONG',
                  videoId: 'lvl_dur',
                  name: 'Long Mix',
                  artist: ArtistBasic(name: '1:02:03'),
                  duration: 3723,
                  thumbnails: const <ThumbnailFull>[],
                ),
                SongDetailed(
                  type: 'SONG',
                  videoId: 'lvl_empty',
                  name: 'Empty Artist',
                  artist: ArtistBasic(name: '   '),
                  duration: 190,
                  thumbnails: const <ThumbnailFull>[],
                ),
                SongDetailed(
                  type: 'SONG',
                  videoId: 'lvl_topic',
                  name: 'Bare Topic',
                  artist: ArtistBasic(name: ' - Topic'),
                  duration: 210,
                  thumbnails: const <ThumbnailFull>[],
                ),
                SongDetailed(
                  type: 'SONG',
                  videoId: 'lvl_views',
                  name: 'Views Token',
                  artist: ArtistBasic(name: '1.2M views'),
                  duration: 220,
                  thumbnails: const <ThumbnailFull>[],
                ),
              ],
            ),
          ],
        );

        await repo.getHomeSections(forceRefresh: true);

        LogLevel levelFor(String id) => logger.entries
            .singleWhere(
              (LogEntry e) =>
                  e.message.contains('Missing/unknown artist') &&
                  e.message.contains('id=$id '),
            )
            .level;

        expect(levelFor('lvl_video'), LogLevel.debug);
        expect(levelFor('lvl_song'), LogLevel.debug);
        expect(levelFor('lvl_dur'), LogLevel.debug);
        expect(levelFor('lvl_empty'), LogLevel.warning);
        expect(levelFor('lvl_topic'), LogLevel.warning);
        expect(levelFor('lvl_views'), LogLevel.warning);
      },
    );
  });
}
