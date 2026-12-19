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
import 'package:orbitune/features/home/presentation/home_providers.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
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
}
