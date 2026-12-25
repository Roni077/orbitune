import 'dart:ui' show Tristate;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/features/home/presentation/home_providers.dart';
import 'package:orbitune/features/home/presentation/home_screen.dart';
import 'package:orbitune/features/home/presentation/widgets/home_collection_views.dart';
import 'package:orbitune/features/home/presentation/widgets/home_hero_cards.dart';
import 'package:orbitune/features/home/presentation/widgets/home_shimmer_skeleton.dart';
import 'package:orbitune/features/home/presentation/widgets/home_top_deck.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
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

class _StubHomeNotifier extends HomeNotifier {
  _StubHomeNotifier(this._initial, {this.onRefresh});

  final HomeDashboardState _initial;
  final HomeDashboardState Function(bool forceRefresh)? onRefresh;
  int refreshCallCount = 0;
  bool? lastForceRefresh;

  @override
  HomeDashboardState build() => _initial;

  @override
  Future<void> refresh({bool forceRefresh = false}) async {
    refreshCallCount++;
    lastForceRefresh = forceRefresh;
    if (onRefresh != null) {
      state = onRefresh!(forceRefresh);
    }
  }
}

Track _makeTrack(
  String id,
  String title,
  String artist, {
  int durationMs = 210000,
}) => Track(
  id: id,
  sourceType: TrackSourceType.youtubeMusic,
  externalId: id,
  title: title,
  artist: artist,
  durationMs: durationMs,
);

HomeDashboardState _buildRichHomeState({
  bool longTitles = false,
  bool includeCategories = true,
  AppFailure? failure,
}) {
  final longTitle = longTitles
      ? 'Interstellar Symphony Through Endless Starlight Horizons (Extended Edition)'
      : 'Midnight Horizon';
  final longArtist = longTitles
      ? 'The Atmospheric Synthesizer Ensemble & Friends Featuring Aurora'
      : 'Solaris';

  return HomeDashboardState(
    isLoading: false,
    failure: failure,
    continueTrack: _makeTrack(
      'cont_1',
      longTitle,
      longArtist,
      durationMs: 245000,
    ),
    continuePosition: const Duration(seconds: 94),
    recentlyPlayed: <Track>[
      for (var i = 1; i <= 8; i++)
        _makeTrack(
          'rp_$i',
          longTitles
              ? 'Very Long Recently Played Track Title Number $i For Overflow Check'
              : 'Quick Pick $i',
          longTitles ? 'Extended Artist Collective $i' : 'Artist $i',
        ),
    ],
    quickFavorites: <HomeFavoriteItem>[
      HomeFavoriteItem(
        entityType: 'song',
        entityId: 'fav_1',
        title: longTitles
            ? 'Favorite Ambient Odyssey Beyond The Stratosphere'
            : 'Saved Anthem',
        subtitle: longArtist,
      ),
      const HomeFavoriteItem(
        entityType: 'artist',
        entityId: 'UC_FAV_1',
        title: 'Nebula Echo',
        subtitle: 'Artist',
      ),
    ],
    recentlyAdded: <Track>[
      for (var i = 1; i <= 5; i++)
        _makeTrack('ra_$i', 'Recently Added $i', 'Local Artist $i'),
    ],
    ytmSections: <YtmHomeSection>[
      YtmHomeSection(
        id: 'sec_daily',
        title: 'Daily Discovery',
        categoryTag: 'dailyDiscovery',
        items: <YtmDiscoveryItem>[
          YtmDiscoveryItem(
            id: 'dd_1',
            kind: YtmItemKind.song,
            title: longTitles
                ? 'Spotlight Discovery Track With Extremely Long Title For Narrow Screens'
                : 'Starlight Drive',
            subtitle: longArtist,
            durationMs: 205000,
          ),
          const YtmDiscoveryItem(
            id: 'dd_2',
            kind: YtmItemKind.album,
            title: 'Eclipse Sessions',
            subtitle: 'Vega',
            year: 2026,
          ),
          const YtmDiscoveryItem(
            id: 'dd_3',
            kind: YtmItemKind.playlist,
            title: 'Deep Space Focus',
            subtitle: 'Orbitune',
          ),
        ],
      ),
      YtmHomeSection(
        id: 'sec_suggested',
        title: 'Suggested',
        categoryTag: 'suggestedMusic',
        items: <YtmDiscoveryItem>[
          for (var i = 1; i <= 5; i++)
            YtmDiscoveryItem(
              id: 'sug_$i',
              kind: YtmItemKind.song,
              title: longTitles
                  ? 'Suggested Track $i With Extended Title To Test Ellipsis Handling'
                  : 'Suggested Song $i',
              subtitle: 'Pulse Unit $i',
              durationMs: 185000 + i * 5000,
            ),
        ],
      ),
      YtmHomeSection(
        id: 'sec_playlists',
        title: 'Recommended Playlists',
        categoryTag: 'recommendedPlaylists',
        items: <YtmDiscoveryItem>[
          for (var i = 1; i <= 3; i++)
            YtmDiscoveryItem(
              id: 'pl_$i',
              kind: YtmItemKind.playlist,
              title: longTitles
                  ? 'Curated Late Night Synthwave Playlist Volume $i'
                  : 'Orbit Mix $i',
              subtitle: 'Orbitune Editorial',
            ),
        ],
      ),
    ],
    exploreData: YtmExploreData(
      charts: YtmChartsData(
        trendingSongs: <YtmDiscoveryItem>[
          for (var i = 1; i <= 6; i++)
            YtmDiscoveryItem(
              id: 'tr_$i',
              kind: YtmItemKind.song,
              title: longTitles
                  ? 'Trending Chart Hit #$i Featuring Multiple International Artists'
                  : 'Chart Track $i',
              subtitle: 'Chart Artist $i',
              durationMs: 198000,
            ),
        ],
        topArtists: const <YtmDiscoveryItem>[
          YtmDiscoveryItem(
            id: 'UC_ART_1',
            kind: YtmItemKind.artist,
            title: 'Solaris',
            subtitle: 'Artist',
          ),
          YtmDiscoveryItem(
            id: 'UC_ART_2',
            kind: YtmItemKind.artist,
            title: 'Aurora Pulse',
            subtitle: 'Artist',
          ),
          YtmDiscoveryItem(
            id: 'UC_ART_3',
            kind: YtmItemKind.artist,
            title: 'Vega Drift',
            subtitle: 'Artist',
          ),
        ],
      ),
      popularAlbums: const <YtmDiscoveryItem>[
        YtmDiscoveryItem(
          id: 'MPREb_POP_1',
          kind: YtmItemKind.album,
          title: 'Resonance LP',
          subtitle: 'Solaris',
          year: 2025,
        ),
        YtmDiscoveryItem(
          id: 'MPREb_POP_2',
          kind: YtmItemKind.album,
          title: 'Night Drift',
          subtitle: 'Vega',
          year: 2025,
        ),
      ],
      newReleases: <YtmDiscoveryItem>[
        YtmDiscoveryItem(
          id: 'MPREb_REL_1',
          kind: YtmItemKind.album,
          title: longTitles
              ? 'Featured New Release Album Title Spanning Multiple Words'
              : 'Neon Horizon EP',
          subtitle: longArtist,
          year: 2026,
        ),
        const YtmDiscoveryItem(
          id: 'MPREb_REL_2',
          kind: YtmItemKind.album,
          title: 'Orbital Waves',
          subtitle: 'Aurora Pulse',
          year: 2026,
        ),
        const YtmDiscoveryItem(
          id: 'MPREb_REL_3',
          kind: YtmItemKind.album,
          title: 'Velvet Echo',
          subtitle: 'Nova',
          year: 2026,
        ),
        const YtmDiscoveryItem(
          id: 'MPREb_REL_4',
          kind: YtmItemKind.album,
          title: 'Quiet Satellites',
          subtitle: 'Helios',
          year: 2026,
        ),
      ],
      genres: includeCategories
          ? <YtmCategoryTile>[
              YtmCategoryTile(
                id: 'g_elec',
                title: longTitles
                    ? 'Ambient Electronic & Atmospheric Soundscapes'
                    : 'Electronic',
                browseId: 'FEmusic_moods_and_genres_category',
              ),
              const YtmCategoryTile(
                id: 'g_rock',
                title: 'Indie Rock',
                browseId: 'FEmusic_moods_and_genres_category',
              ),
              const YtmCategoryTile(
                id: 'g_jazz',
                title: 'Jazz',
                browseId: 'FEmusic_moods_and_genres_category',
              ),
              const YtmCategoryTile(
                id: 'g_hiphop',
                title: 'Hip-Hop',
                browseId: 'FEmusic_moods_and_genres_category',
              ),
            ]
          : const <YtmCategoryTile>[],
      moods: includeCategories
          ? const <YtmCategoryTile>[
              YtmCategoryTile(
                id: 'm_chill',
                title: 'Chill',
                browseId: 'FEmusic_moods_and_genres_category',
                isMood: true,
              ),
              YtmCategoryTile(
                id: 'm_focus',
                title: 'Focus',
                browseId: 'FEmusic_moods_and_genres_category',
                isMood: true,
              ),
              YtmCategoryTile(
                id: 'm_workout',
                title: 'Workout',
                browseId: 'FEmusic_moods_and_genres_category',
                isMood: true,
              ),
              YtmCategoryTile(
                id: 'm_sleep',
                title: 'Sleep',
                browseId: 'FEmusic_moods_and_genres_category',
                isMood: true,
              ),
            ]
          : const <YtmCategoryTile>[],
    ),
  );
}

Widget _buildHomeHarness({
  required _StubHomeNotifier notifier,
  ThemeData? theme,
  Locale locale = const Locale('en'),
  MediaQueryData mediaQuery = const MediaQueryData(size: Size(390, 844)),
  AppSettings settings = const AppSettings(onboardingCompleted: true),
}) {
  return ProviderScope(
    key: ObjectKey(notifier),
    overrides: [
      homeNotifierProvider.overrideWith(() => notifier),
      settingsProvider.overrideWith(() => _MutableSettingsNotifier(settings)),
    ],
    child: MediaQuery(
      data: mediaQuery,
      child: MaterialApp(
        theme: theme ?? AppTheme.dark(amoled: false, useDynamicColor: false),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const HomeScreen(),
      ),
    ),
  );
}

Future<void> _tapModeTab(WidgetTester tester, HomeDashboardTab tab) async {
  final finder = find.byKey(tab.widgetKey);
  if (finder.evaluate().isEmpty) {
    final scrollView = find.byType(CustomScrollView).first;
    final scrollableState = tester.state<ScrollableState>(
      find.descendant(of: scrollView, matching: find.byType(Scrollable)).first,
    );
    scrollableState.position.jumpTo(0);
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Home Screen (#3) & Dashboard Deduplication', () {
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
              YtmHomeSection(
                id: 'suggested_picks',
                title: 'Suggested',
                categoryTag: 'suggestedMusic',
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
                  YtmDiscoveryItem(
                    id: 'yt_song_02',
                    kind: YtmItemKind.song,
                    title: 'Orbit Drift',
                    subtitle: 'Aurora Pulse',
                    durationMs: 190000,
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
              charts: YtmChartsData(),
              popularAlbums: <YtmDiscoveryItem>[
                YtmDiscoveryItem(
                  id: 'MPREb_SHARED',
                  kind: YtmItemKind.album,
                  title: 'Shared Horizon LP',
                  subtitle: 'Solaris',
                ),
              ],
              newReleases: <YtmDiscoveryItem>[
                YtmDiscoveryItem(
                  id: 'MPREb_SHARED',
                  kind: YtmItemKind.album,
                  title: 'Shared Horizon LP',
                  subtitle: 'Solaris',
                ),
                YtmDiscoveryItem(
                  id: 'MPREb_FRESH',
                  kind: YtmItemKind.album,
                  title: 'Fresh Release EP',
                  subtitle: 'Vega',
                ),
              ],
            ),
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

    test(
      'HomeDashboardState deduplicates items across Daily Discovery vs Suggested Music and Popular Albums vs New Releases (ISS-09)',
      () {
        const state = HomeDashboardState(
          isLoading: false,
          ytmSections: <YtmHomeSection>[
            YtmHomeSection(
              id: 's1',
              title: 'Quick Picks',
              categoryTag: 'trending',
              items: <YtmDiscoveryItem>[
                YtmDiscoveryItem(
                  id: 'song_dup',
                  kind: YtmItemKind.song,
                  title: 'Duplicate Song',
                  subtitle: 'Artist A',
                ),
              ],
            ),
            YtmHomeSection(
              id: 's2',
              title: 'Suggested',
              categoryTag: 'suggestedMusic',
              items: <YtmDiscoveryItem>[
                YtmDiscoveryItem(
                  id: 'song_dup',
                  kind: YtmItemKind.song,
                  title: 'Duplicate Song',
                  subtitle: 'Artist A',
                ),
                YtmDiscoveryItem(
                  id: 'song_extra_1',
                  kind: YtmItemKind.song,
                  title: 'Extra One',
                  subtitle: 'Artist A',
                ),
                YtmDiscoveryItem(
                  id: 'song_extra_2',
                  kind: YtmItemKind.song,
                  title: 'Extra Two',
                  subtitle: 'Artist A',
                ),
                YtmDiscoveryItem(
                  id: 'song_extra_3',
                  kind: YtmItemKind.song,
                  title: 'Extra Three',
                  subtitle: 'Artist A',
                ),
                YtmDiscoveryItem(
                  id: 'song_unique',
                  kind: YtmItemKind.song,
                  title: 'Unique Song',
                  subtitle: 'Artist B',
                ),
              ],
            ),
          ],
          exploreData: YtmExploreData(
            charts: YtmChartsData(),
            popularAlbums: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'alb_dup',
                kind: YtmItemKind.album,
                title: 'Dup Album',
                subtitle: 'Artist A',
              ),
            ],
            newReleases: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'alb_dup',
                kind: YtmItemKind.album,
                title: 'Dup Album',
                subtitle: 'Artist A',
              ),
              YtmDiscoveryItem(
                id: 'alb_unique',
                kind: YtmItemKind.album,
                title: 'Fresh Album',
                subtitle: 'Artist B',
              ),
            ],
          ),
        );

        final usedKeys = <String>{};
        final daily = state.itemsForSection(
          'dailyDiscovery',
          excludeKeys: usedKeys,
        );
        final suggested = state.itemsForSection(
          'suggestedMusic',
          excludeKeys: usedKeys,
        );
        final popAlbums = state.itemsForSection(
          'popularAlbums',
          excludeKeys: usedKeys,
        );
        final releases = state.itemsForSection(
          'newReleases',
          excludeKeys: usedKeys,
        );

        expect(daily.map((YtmDiscoveryItem i) => i.id), contains('song_dup'));
        expect(
          suggested.map((YtmDiscoveryItem i) => i.id),
          isNot(contains('song_dup')),
        );
        expect(
          suggested.map((YtmDiscoveryItem i) => i.id),
          equals(<String>['song_unique']),
        );
        expect(
          popAlbums.map((YtmDiscoveryItem i) => i.id),
          equals(<String>['alb_dup']),
        );
        expect(
          releases.map((YtmDiscoveryItem i) => i.id),
          equals(<String>['alb_unique']),
        );
      },
    );

    testWidgets(
      'Home (#3) shows offline/stale chips, deduplicated shelves, Settings link, and section customizer (ISS-01, ISS-09, ISS-13)',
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
        // Deduplicated across Daily Discovery vs Suggested Music
        expect(find.text('Midnight Horizon'), findsOneWidget);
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
        expect(
          find.byKey(
            const ValueKey<String>('home_customizer_row_dailyDiscovery'),
          ),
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
  });

  group('Home Screen (#3) — Multi-View Redesign (docs/home.md)', () {
    testWidgets(
      'switches cleanly between For You, Trending, Releases, and Moods tabs and supports See all shortcuts',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _buildHomeHarness(notifier: _StubHomeNotifier(_buildRichHomeState())),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeTopDeck), findsOneWidget);
        expect(find.byType(HomeContinueHeroCard), findsOneWidget);
        expect(find.byType(HomeQuickPicksGrid), findsOneWidget);
        expect(find.byType(HomeQuickFavoritesStrip), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byType(HomeSpotlightCarousel),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HomeSpotlightCarousel), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byType(HomeRankedChartList),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HomeRankedChartList), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byType(HomeArtistCircleStrip),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HomeArtistCircleStrip), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Resonance LP'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HomeFramelessMediaShelf), findsWidgets);

        await tester.scrollUntilVisible(
          find.byType(HomeMoodBentoGrid),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HomeMoodBentoGrid), findsOneWidget);

        // See all shortcut from Genres & Moods switches to Moods tab.
        final seeAllButtons = find.text('See all');
        await tester.ensureVisible(seeAllButtons.last);
        await tester.tap(seeAllButtons.last);
        await tester.pumpAndSettle();
        expect(find.byType(HomeMoodBentoSliver), findsWidgets);
        expect(find.text('Open Explore'), findsOneWidget);

        // Switch through Trending -> Releases -> For You.
        await _tapModeTab(tester, HomeDashboardTab.trending);
        expect(find.byType(HomeSpotlightCarousel), findsOneWidget);
        expect(find.byType(HomeRankedChartList), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byType(HomeArtistCircleStrip),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HomeArtistCircleStrip), findsOneWidget);

        await _tapModeTab(tester, HomeDashboardTab.releases);
        expect(find.byType(HomeSpotlightCarousel), findsOneWidget);
        expect(find.text('Orbital Waves'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byType(HomeFramelessMediaShelf),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byType(HomeFramelessMediaShelf), findsOneWidget);

        await _tapModeTab(tester, HomeDashboardTab.forYou);
        expect(find.byType(HomeContinueHeroCard), findsOneWidget);
        expect(find.byType(HomeQuickPicksGrid), findsOneWidget);
      },
    );

    testWidgets(
      'empty focused Moods tab shows recovery CTA that returns to For You',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(
              _buildRichHomeState(includeCategories: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _tapModeTab(tester, HomeDashboardTab.moods);
        expect(find.byType(OrbituneEmptyState), findsOneWidget);
        expect(find.text('Nothing here yet'), findsOneWidget);

        final recoveryBtn = find.descendant(
          of: find.byType(OrbituneEmptyState),
          matching: find.text('For You'),
        );
        expect(recoveryBtn, findsOneWidget);
        await tester.tap(recoveryBtn);
        await tester.pumpAndSettle();

        expect(find.byType(HomeContinueHeroCard), findsOneWidget);
      },
    );

    testWidgets(
      'renders Shimmer loading skeleton when motion is enabled and static skeleton under reduced motion',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(
              const HomeDashboardState(isLoading: true),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(HomeDashboardShimmer), findsOneWidget);
        expect(find.byType(Shimmer), findsOneWidget);

        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(
              const HomeDashboardState(isLoading: true),
            ),
            mediaQuery: const MediaQueryData(
              size: Size(390, 844),
              disableAnimations: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(HomeDashboardShimmer), findsOneWidget);
        expect(find.byType(Shimmer), findsNothing);
      },
    );

    testWidgets(
      'renders empty, full error with retry recovery, and partial-error banner states',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // 1. Empty state.
        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(
              const HomeDashboardState(isLoading: false),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OrbituneEmptyState), findsOneWidget);
        expect(find.text('Your listening space is ready'), findsOneWidget);
        expect(find.text('Open Explore'), findsOneWidget);

        // 2. Full error state with Retry recovery.
        final recoveredState = _buildRichHomeState();
        final retryNotifier = _StubHomeNotifier(
          const HomeDashboardState(
            isLoading: false,
            failure: NetworkFailure('Unable to reach YouTube Music.'),
          ),
          onRefresh: (bool forceRefresh) => recoveredState,
        );
        await tester.pumpWidget(_buildHomeHarness(notifier: retryNotifier));
        await tester.pumpAndSettle();

        expect(find.byType(OrbituneErrorState), findsOneWidget);
        expect(find.text('Unable to reach YouTube Music.'), findsOneWidget);
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(retryNotifier.refreshCallCount, 1);
        expect(retryNotifier.lastForceRefresh, isTrue);
        expect(find.byType(HomeContinueHeroCard), findsOneWidget);

        // 3. Partial-error inline banner alongside cached content.
        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(
              _buildRichHomeState(
                failure: const NetworkFailure('Partial refresh failed.'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Partial refresh failed.'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.byType(HomeContinueHeroCard), findsOneWidget);
      },
    );

    testWidgets(
      'renders Spanish locale on 360dp narrow phone at 1.4x text scale with long titles without overflow',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(_buildRichHomeState(longTitles: true)),
            locale: const Locale('es'),
            mediaQuery: const MediaQueryData(
              size: Size(360, 800),
              textScaler: TextScaler.linear(1.4),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final expectedLabels = <HomeDashboardTab, String>{
          HomeDashboardTab.forYou: 'Para ti',
          HomeDashboardTab.trending: 'Tendencias',
          HomeDashboardTab.releases: 'Lanzamientos',
          HomeDashboardTab.moods: 'Ánimo',
        };

        for (final entry in expectedLabels.entries) {
          await _tapModeTab(tester, entry.key);
          expect(find.text(entry.value), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    for (final (localeName, locale, expectedLabels)
        in <(String, Locale, Map<HomeDashboardTab, String>)>[
          (
            'Simplified Chinese',
            const Locale('zh'),
            const <HomeDashboardTab, String>{
              HomeDashboardTab.forYou: '推荐',
              HomeDashboardTab.trending: '趋势',
              HomeDashboardTab.releases: '新发行',
              HomeDashboardTab.moods: '心情',
            },
          ),
          (
            'Traditional Chinese',
            const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
            const <HomeDashboardTab, String>{
              HomeDashboardTab.forYou: '為你推薦',
              HomeDashboardTab.trending: '熱門趨勢',
              HomeDashboardTab.releases: '最新發行',
              HomeDashboardTab.moods: '心情',
            },
          ),
        ]) {
      testWidgets(
        'renders $localeName locale on 360dp narrow phone at 1.4x text scale with long titles without overflow',
        (WidgetTester tester) async {
          await tester.binding.setSurfaceSize(const Size(360, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            _buildHomeHarness(
              notifier: _StubHomeNotifier(
                _buildRichHomeState(longTitles: true),
              ),
              locale: locale,
              mediaQuery: const MediaQueryData(
                size: Size(360, 800),
                textScaler: TextScaler.linear(1.4),
              ),
            ),
          );
          await tester.pumpAndSettle();

          for (final entry in expectedLabels.entries) {
            await _tapModeTab(tester, entry.key);
            expect(
              find.descendant(
                of: find.byKey(entry.key.widgetKey),
                matching: find.text(entry.value),
              ),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          }
        },
      );
    }

    for (final (themeName, theme) in <(String, ThemeData)>[
      ('Light', AppTheme.light(useDynamicColor: false)),
      ('Obsidian Dark', AppTheme.dark(amoled: false, useDynamicColor: false)),
      ('AMOLED', AppTheme.dark(amoled: true, useDynamicColor: false)),
    ]) {
      testWidgets(
        'meets tap target, contrast, and tab pill semantics guidelines on $themeName theme',
        (WidgetTester tester) async {
          final handle = tester.ensureSemantics();
          try {
            await tester.binding.setSurfaceSize(const Size(390, 844));
            addTearDown(() => tester.binding.setSurfaceSize(null));

            await tester.pumpWidget(
              _buildHomeHarness(
                notifier: _StubHomeNotifier(_buildRichHomeState()),
                theme: theme,
              ),
            );
            await tester.pumpAndSettle();

            final expectedLabels = <HomeDashboardTab, String>{
              HomeDashboardTab.forYou: 'For You',
              HomeDashboardTab.trending: 'Trending',
              HomeDashboardTab.releases: 'Releases',
              HomeDashboardTab.moods: 'Moods',
            };

            for (final tab in HomeDashboardTab.values) {
              await _tapModeTab(tester, tab);
              await expectLater(
                tester,
                meetsGuideline(androidTapTargetGuideline),
              );
              await expectLater(tester, meetsGuideline(textContrastGuideline));

              for (final checkTab in HomeDashboardTab.values) {
                final data = tester
                    .getSemantics(find.byKey(checkTab.widgetKey))
                    .getSemanticsData();
                expect(data.label, expectedLabels[checkTab]);
                expect(data.flagsCollection.isButton, isTrue);
                expect(
                  data.flagsCollection.isSelected,
                  checkTab == tab ? Tristate.isTrue : Tristate.isFalse,
                );
              }
            }
          } finally {
            handle.dispose();
          }
        },
      );
    }

    testWidgets(
      'respects reduced motion across tab switches and empty-state Lottie fallback',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const reducedMotion = MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
        );

        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(
              _buildRichHomeState(includeCategories: false),
            ),
            mediaQuery: reducedMotion,
          ),
        );
        await tester.pumpAndSettle();

        for (final tab in HomeDashboardTab.values) {
          expect(
            find.descendant(
              of: find.byKey(tab.widgetKey),
              matching: find.byType(AnimatedContainer),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byKey(tab.widgetKey),
              matching: find.byType(AnimatedSize),
            ),
            findsNothing,
          );
        }

        await _tapModeTab(tester, HomeDashboardTab.moods);
        expect(tester.takeException(), isNull);
        expect(find.byType(OrbituneEmptyState), findsOneWidget);
        expect(find.byType(Lottie), findsNothing);
      },
    );

    testWidgets(
      'adapts layout on 800dp tablet and 1100dp expanded desktop viewports',
      (WidgetTester tester) async {
        // Medium (800dp) viewport.
        await tester.binding.setSurfaceSize(const Size(800, 1024));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(_buildRichHomeState()),
            mediaQuery: const MediaQueryData(size: Size(800, 1024)),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getRect(find.byType(HomeTopDeck)).width, 800);
        // 24dp medium horizontal padding applied to Continue Hero.
        expect(tester.getRect(find.byType(HomeContinueHeroCard)).left, 24);

        await _tapModeTab(tester, HomeDashboardTab.releases);
        expect(tester.takeException(), isNull);

        // Expanded (1100dp) viewport: side-by-side bento row + 960dp max content.
        await tester.binding.setSurfaceSize(const Size(1100, 800));
        await tester.pumpWidget(
          _buildHomeHarness(
            notifier: _StubHomeNotifier(_buildRichHomeState()),
            mediaQuery: const MediaQueryData(size: Size(1100, 800)),
          ),
        );
        await tester.pumpAndSettle();
        await _tapModeTab(tester, HomeDashboardTab.forYou);
        expect(tester.takeException(), isNull);

        final topDeckRect = tester.getRect(find.byType(HomeTopDeck));
        final heroRect = tester.getRect(find.byType(HomeContinueHeroCard));
        final quickPicksRect = tester.getRect(find.byType(HomeQuickPicksGrid));

        // Top deck stays edge-to-edge while dashboard content stays constrained to 960dp.
        expect(topDeckRect.width, 1100);
        expect(heroRect.left, greaterThanOrEqualTo(70));
        expect(quickPicksRect.right, lessThanOrEqualTo(1030));
        // Side-by-side bento placement.
        expect(heroRect.right, lessThan(quickPicksRect.left));
        expect((heroRect.top - quickPicksRect.top).abs(), lessThan(8));
      },
    );
  });
}
