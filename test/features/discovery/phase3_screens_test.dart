import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../player/dual_audio_playback_engine_test.dart';
import '../player/orbitune_audio_handler_test.dart';

class _MockYouTubeMusicRepository extends Mock
    implements YouTubeMusicRepository {}

class _MutableSettingsNotifier extends SettingsNotifier {
  _MutableSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;

  @override
  Future<Result<void>> updateSettings(
    AppSettings Function(AppSettings current) transform,
  ) async {
    state = transform(state);
    return const Result.success(null);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
    registerFallbackValue(YtmSearchFilter.all);
    registerFallbackValue(YtmSearchScope.keyword);
    registerFallbackValue(
      const YtmCategoryTile(
        id: 'cat_1',
        title: 'Focus',
        browseId: 'FEmusic_moods_and_genres_category',
      ),
    );
  });

  group('Phase 3 Discovery, Search & Detail Screens', () {
    Future<
      ({
        SharedPreferences prefs,
        DatabaseHelper dbHelper,
        OrbituneAudioHandler handler,
        _MockYouTubeMusicRepository ytmRepo,
      })
    >
    createEnv({bool isOnline = true}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final logger = AppLogger();
      final dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      final handler = createOrbituneAudioHandler(
        databaseHelper: dbHelper,
        logger: logger,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => isOnline
              ? <ConnectivityResult>[ConnectivityResult.wifi]
              : <ConnectivityResult>[ConnectivityResult.none],
        ),
        sessionAdapter: FakeAudioSessionAdapter(),
        playerFactory: (_) => FakeAudioEnginePlayer(),
      );
      final ytmRepo = _MockYouTubeMusicRepository();

      when(
        () => ytmRepo.getHomeSections(forceRefresh: any(named: 'forceRefresh')),
      ).thenAnswer(
        (_) async => const Result.success(
          CachedResponse<List<YtmHomeSection>>(
            isStale: true,
            data: <YtmHomeSection>[
              YtmHomeSection(
                id: 'trending_picks',
                title: 'Quick Picks',
                categoryTag: 'trending',
                items: <YtmDiscoveryItem>[
                  YtmDiscoveryItem(
                    id: 'yt_song_01',
                    kind: YtmItemKind.song,
                    title: 'Midnight Horizon',
                    subtitle: 'Solaris',
                    artistId: 'UC_SOLARIS',
                    albumId: 'MPREb_SOLARIS',
                    durationMs: 210000,
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      when(
        () => ytmRepo.getExploreData(forceRefresh: any(named: 'forceRefresh')),
      ).thenAnswer(
        (_) async => const Result.success(
          CachedResponse<YtmExploreData>(
            data: YtmExploreData(
              charts: YtmChartsData(
                trendingSongs: <YtmDiscoveryItem>[
                  YtmDiscoveryItem(
                    id: 'chart_1',
                    kind: YtmItemKind.song,
                    title: 'Chart Anthem',
                    subtitle: 'Pulse Unit',
                    durationMs: 195000,
                  ),
                ],
                topArtists: <YtmDiscoveryItem>[
                  YtmDiscoveryItem(
                    id: 'UC_PULSE',
                    kind: YtmItemKind.artist,
                    title: 'Pulse Unit',
                    subtitle: 'Artist',
                  ),
                ],
              ),
              newReleases: <YtmDiscoveryItem>[
                YtmDiscoveryItem(
                  id: 'MPREb_NEW1',
                  kind: YtmItemKind.album,
                  title: 'Neon Dawn',
                  subtitle: 'Pulse Unit',
                  year: 2026,
                ),
              ],
              genres: <YtmCategoryTile>[
                YtmCategoryTile(
                  id: 'genre_elec',
                  title: 'Electronic',
                  browseId: 'FEmusic_moods_and_genres_category',
                ),
              ],
              moods: <YtmCategoryTile>[
                YtmCategoryTile(
                  id: 'mood_focus',
                  title: 'Focus',
                  browseId: 'FEmusic_moods_and_genres_category',
                  isMood: true,
                ),
              ],
            ),
          ),
        ),
      );

      when(() => ytmRepo.resolveUrl(any())).thenAnswer((Invocation inv) {
        final uri = inv.positionalArguments.first as Uri;
        if (uri.host.contains('youtube.com') &&
            uri.queryParameters['v'] != null) {
          final id = uri.queryParameters['v']!;
          return Result.success(
            YtmUrlTarget(
              kind: YtmUrlTargetKind.song,
              id: id,
              routePath: '/song/$id',
            ),
          );
        }
        return const Result.failure(ValidationFailure('Unsupported URL'));
      });

      when(() => ytmRepo.getSearchSuggestions(any())).thenAnswer(
        (_) async => const Result.success(<String>['neon synthwave']),
      );
      when(
        () => ytmRepo.search(
          any(),
          filter: any(named: 'filter'),
          scope: any(named: 'scope'),
        ),
      ).thenAnswer(
        (_) async => const Result.success(
          YtmSearchResults(
            query: 'neon',
            allItems: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'yt_song_01',
                kind: YtmItemKind.song,
                title: 'Neon Horizon',
                subtitle: 'Synth Echo',
                durationMs: 205000,
              ),
            ],
            songs: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'yt_song_01',
                kind: YtmItemKind.song,
                title: 'Neon Horizon',
                subtitle: 'Synth Echo',
                durationMs: 205000,
              ),
            ],
          ),
        ),
      );

      when(() => ytmRepo.getSong('yt_song_01')).thenAnswer(
        (_) async => const Result.success(
          YtmSongDetails(
            track: Track(
              id: 'yt_song_01',
              sourceType: TrackSourceType.youtubeMusic,
              externalId: 'yt_song_01',
              title: 'Midnight Horizon',
              artist: 'Solaris',
              artistId: 'UC_SOLARIS',
              album: 'Orbit EP',
              albumId: 'MPREb_SOLARIS',
              durationMs: 210000,
              isDownloadable: false,
            ),
            description: 'Atmospheric electronic track.',
            relatedSongs: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'yt_rel_1',
                kind: YtmItemKind.song,
                title: 'Deep Orbit',
                subtitle: 'Solaris',
                durationMs: 198000,
              ),
            ],
          ),
        ),
      );

      when(() => ytmRepo.getArtist('UC_SOLARIS')).thenAnswer(
        (_) async => const Result.success(
          YtmArtistDetails(
            id: 'UC_SOLARIS',
            name: 'Solaris',
            description: 'Electronic music producer.',
            topSongs: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'yt_song_01',
                kind: YtmItemKind.song,
                title: 'Midnight Horizon',
                subtitle: 'Solaris',
                durationMs: 210000,
              ),
            ],
            albums: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'MPREb_SOLARIS',
                kind: YtmItemKind.album,
                title: 'Orbit EP',
                subtitle: 'Solaris',
                year: 2026,
              ),
            ],
          ),
        ),
      );

      when(() => ytmRepo.getAlbum('MPREb_SOLARIS')).thenAnswer(
        (_) async => const Result.success(
          YtmAlbumDetails(
            id: 'MPREb_SOLARIS',
            playlistId: 'OLAK5uy_123',
            title: 'Orbit EP',
            artistName: 'Solaris',
            artistId: 'UC_SOLARIS',
            year: 2026,
            tracks: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'yt_song_01',
                kind: YtmItemKind.song,
                title: 'Midnight Horizon',
                subtitle: 'Solaris',
                durationMs: 210000,
              ),
            ],
          ),
        ),
      );

      when(() => ytmRepo.getPlaylist('PL_TEST_1')).thenAnswer(
        (_) async => const Result.success(
          YtmPlaylistDetails(
            id: 'PL_TEST_1',
            title: 'Night Drive Mix',
            authorName: 'Orbitune Curated',
            trackCount: 1,
            tracks: <Track>[
              Track(
                id: 'yt_song_01',
                sourceType: TrackSourceType.youtubeMusic,
                title: 'Midnight Horizon',
                artist: 'Solaris',
                durationMs: 210000,
                isDownloadable: false,
              ),
            ],
          ),
        ),
      );

      return (
        prefs: prefs,
        dbHelper: dbHelper,
        handler: handler,
        ytmRepo: ytmRepo,
      );
    }

    testWidgets(
      'Home (#3) shows offline/stale chips, discovery shelves, and section customizer',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = (await tester.runAsync(() => createEnv(isOnline: false)))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              audioHandlerProvider.overrideWithValue(env.handler),
              youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
              networkConnectivityServiceProvider.overrideWithValue(
                NetworkConnectivityService(
                  checkOverride: () async => <ConnectivityResult>[
                    ConnectivityResult.none,
                  ],
                ),
              ),
              settingsProvider.overrideWith(
                () => _MutableSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.home),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('home_offline_chip'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('home_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('home_offline_chip')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('home_stale_chip')),
          findsOneWidget,
        );
        expect(find.text('Midnight Horizon'), findsWidgets);
        expect(
          find.byKey(const ValueKey<String>('home_search_shortcut_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('home_customize_btn')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('home_settings_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_nav_appearance')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('setting_customize_home')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('home_reset_sections_btn')),
          findsOneWidget,
        );
        Navigator.of(
          tester.element(
            find.byKey(const ValueKey<String>('home_reset_sections_btn')),
          ),
        ).pop();
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      },
    );

    testWidgets(
      'Explore (#4) renders charts, new releases, genres, and moods on wide layout',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(720, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = (await tester.runAsync(() => createEnv()))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              audioHandlerProvider.overrideWithValue(env.handler),
              youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
              settingsProvider.overrideWith(
                () => _MutableSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.explore),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('home_offline_chip'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('explore_screen')),
          findsOneWidget,
        );
        expect(find.text('Neon Dawn'), findsOneWidget);
        expect(find.text('Chart Anthem'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Electronic'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Electronic'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Focus'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Focus'), findsOneWidget);
      },
    );

    testWidgets(
      'Search (#5) detects YouTube URLs and Search Results (#6) filters & sorts',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = (await tester.runAsync(() => createEnv()))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              audioHandlerProvider.overrideWithValue(env.handler),
              youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
              settingsProvider.overrideWith(
                () => _MutableSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.search),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey<String>('search_input_field')),
          'https://music.youtube.com/watch?v=yt_song_01',
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('search_url_detected_card')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('search_url_open_btn')),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('home_offline_chip'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        // Navigates straight to Song Details (#7) and shows streaming-only ToS card.
        expect(
          find.byKey(const ValueKey<String>('song_details_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('song_details_download_disabled_card'),
          ),
          findsOneWidget,
        );
        expect(find.text('Deep Orbit'), findsOneWidget);

        // Verify Search Results (#6) screen filter chips & sorting.
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_search_results'),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              audioHandlerProvider.overrideWithValue(env.handler),
              youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
              settingsProvider.overrideWith(
                () => _MutableSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: const OrbituneApp(
              key: ValueKey<String>('app_search_results'),
              initialLocation: '${AppRoutes.searchResults}?q=neon',
            ),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('home_offline_chip'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('search_results_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('search_filter_songs')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('search_sort_menu_btn')),
          findsOneWidget,
        );
        expect(find.text('Neon Horizon'), findsOneWidget);
      },
    );

    testWidgets(
      'Artist (#8), Album (#9) & Playlist (#10) Detail screens render metadata and controls',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 880));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = (await tester.runAsync(() => createEnv()))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        // Artist Details (#8)
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              audioHandlerProvider.overrideWithValue(env.handler),
              youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
              settingsProvider.overrideWith(
                () => _MutableSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: OrbituneApp(
              initialLocation: AppRoutes.artistDetails('UC_SOLARIS'),
            ),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('home_offline_chip'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('artist_details_screen')),
          findsOneWidget,
        );
        expect(find.text('Solaris'), findsWidgets);
        expect(find.text('Orbit EP'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('artist_follow_btn')),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('home_offline_chip'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();
        expect(find.text('Following'), findsOneWidget);

        // Album Details (#9)
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_album_details'),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              audioHandlerProvider.overrideWithValue(env.handler),
              youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
              settingsProvider.overrideWith(
                () => _MutableSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: OrbituneApp(
              key: const ValueKey<String>('app_album_details'),
              initialLocation: AppRoutes.albumDetails('MPREb_SOLARIS'),
            ),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('home_offline_chip'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('album_details_screen')),
          findsOneWidget,
        );
        expect(find.text('Orbit EP'), findsOneWidget);

        // Playlist Details (#10)
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey<String>('scope_playlist_details'),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              audioHandlerProvider.overrideWithValue(env.handler),
              youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
              settingsProvider.overrideWith(
                () => _MutableSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: OrbituneApp(
              key: const ValueKey<String>('app_playlist_details'),
              initialLocation: AppRoutes.playlistDetails('PL_TEST_1'),
            ),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('home_offline_chip'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('playlist_details_screen')),
          findsOneWidget,
        );
        expect(find.text('Night Drive Mix'), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      },
    );
  });
}
