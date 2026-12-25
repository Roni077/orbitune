import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('AppTheme & OrbituneDesignTokens', () {
    test(
      'provides Light, Dark Obsidian (#0F0F23), and AMOLED (#000000) schemes',
      () {
        final light = AppTheme.light(useDynamicColor: false);
        final dark = AppTheme.dark(amoled: false, useDynamicColor: false);
        final amoled = AppTheme.dark(amoled: true, useDynamicColor: false);

        expect(light.brightness, Brightness.light);
        expect(light.colorScheme.surface, const Color(0xFFF8FAFC));
        expect(dark.colorScheme.surface, const Color(0xFF0F0F23));
        expect(amoled.colorScheme.surface, Colors.black);
        expect(amoled.scaffoldBackgroundColor, Colors.black);

        final lerped = OrbituneDesignTokens.lightDefaults.lerp(
          OrbituneDesignTokens.darkDefaults,
          0.5,
        );
        expect(lerped.cardRadius, 16);
        expect(
          OrbituneDesignTokens.darkDefaults.copyWith(cardRadius: 20).cardRadius,
          20,
        );

        expect(OrbituneDesignTokens.lightDefaults.navBarTopRadius, 36);
        expect(OrbituneDesignTokens.lightDefaults.navBarHeight, 72);
        expect(OrbituneDesignTokens.darkDefaults.navBarTopRadius, 36);
        expect(OrbituneDesignTokens.darkDefaults.navBarHeight, 72);

        for (final theme in <ThemeData>[light, dark, amoled]) {
          final tokens = theme.extension<OrbituneDesignTokens>();
          expect(tokens, isNotNull);
          expect(tokens!.navBarTopRadius, 36);
          expect(tokens.navBarHeight, 72);
        }

        final customNav = OrbituneDesignTokens.darkDefaults.copyWith(
          navBarTopRadius: 24,
          navBarHeight: 64,
        );
        expect(customNav.navBarTopRadius, 24);
        expect(customNav.navBarHeight, 64);
        expect(
          customNav.cardRadius,
          OrbituneDesignTokens.darkDefaults.cardRadius,
        );

        final navLerped = OrbituneDesignTokens.darkDefaults.lerp(
          customNav,
          0.5,
        );
        expect(navLerped.navBarTopRadius, 30);
        expect(navLerped.navBarHeight, 68);
      },
    );
  });

  group('Adaptive Navigation Shell & Accessibility', () {
    Future<SharedPreferences> createPrefs({
      AppThemeMode themeMode = AppThemeMode.dark,
    }) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      return prefs;
    }

    testWidgets(
      'switches between OrbituneBottomNavBar (<600dp), NavigationRail (600-1023dp), and extended rail (>=1024dp)',
      (WidgetTester tester) async {
        final prefs = await createPrefs();
        final dbHelper = DatabaseHelper(
          logger: AppLogger(),
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: inMemoryDatabasePath,
        );
        addTearDown(() async {
          await tester.runAsync(() => dbHelper.close());
        });

        Future<void> pumpAtSize(Size size) async {
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                databaseHelperProvider.overrideWithValue(dbHelper),
                networkConnectivityServiceProvider.overrideWithValue(
                  NetworkConnectivityService(
                    checkOverride: () async => <ConnectivityResult>[
                      ConnectivityResult.none,
                    ],
                  ),
                ),
                youtubeMusicRepositoryProvider.overrideWithValue(
                  _OfflineStubYouTubeMusicRepository(),
                ),
                settingsProvider.overrideWith(
                  () => _FixedSettingsNotifier(
                    const AppSettings(onboardingCompleted: true),
                  ),
                ),
              ],
              child: const OrbituneApp(initialLocation: AppRoutes.home),
            ),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pumpAndSettle();
        }

        // Compact phone (< 600dp)
        await pumpAtSize(const Size(390, 844));
        expect(
          find.byKey(const ValueKey<String>('orbitune_bottom_nav')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('orbitune_nav_rail')),
          findsNothing,
        );

        // Switch across all 4 bottom tabs
        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_explore')));
        await tester.pumpAndSettle();
        expect(find.text('Explore'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_search')));
        await tester.pumpAndSettle();
        expect(find.text('Search'), findsWidgets);

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_library')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('music_library_screen')),
          findsOneWidget,
        );

        // Drawer is removed; Home exposes Settings directly.
        expect(find.byType(NavigationDrawer), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('library_drawer_button')),
          findsNothing,
        );
        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_home')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('home_settings_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('home_search_shortcut_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('home_customize_btn')),
          findsNothing,
        );

        // Medium tablet (800dp)
        await pumpAtSize(const Size(800, 900));
        final mediumRail = tester.widget<NavigationRail>(
          find.byKey(const ValueKey<String>('orbitune_nav_rail')),
        );
        expect(mediumRail.extended, isFalse);

        // Expanded desktop/tablet (>= 1024dp)
        await pumpAtSize(const Size(1100, 900));
        final expandedRail = tester.widget<NavigationRail>(
          find.byKey(const ValueKey<String>('orbitune_nav_rail')),
        );
        expect(expandedRail.extended, isTrue);
      },
    );

    testWidgets('meets accessibility tap target and contrast guidelines', (
      WidgetTester tester,
    ) async {
      final prefs = await createPrefs();
      final dbHelper = DatabaseHelper(
        logger: AppLogger(),
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(() async {
        await tester.runAsync(() => dbHelper.close());
      });
      final handle = tester.ensureSemantics();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            disableAnimations: true,
            textScaler: TextScaler.linear(1.4),
          ),
          child: ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              databaseHelperProvider.overrideWithValue(dbHelper),
              networkConnectivityServiceProvider.overrideWithValue(
                NetworkConnectivityService(
                  checkOverride: () async => <ConnectivityResult>[
                    ConnectivityResult.none,
                  ],
                ),
              ),
              youtubeMusicRepositoryProvider.overrideWithValue(
                _OfflineStubYouTubeMusicRepository(),
              ),
              settingsProvider.overrideWith(
                () => _FixedSettingsNotifier(
                  const AppSettings(
                    onboardingCompleted: true,
                    themeMode: AppThemeMode.amoled,
                  ),
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.home),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });
}

class _OfflineStubYouTubeMusicRepository implements YouTubeMusicRepository {
  @override
  Future<Result<void>> clearMetadataCache() async => const Result.success(null);

  @override
  Future<Result<YtmAlbumDetails>> getAlbum(String albumId) async =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));

  @override
  Future<Result<YtmArtistDetails>> getArtist(String artistId) async =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));

  @override
  Future<Result<List<YtmDiscoveryItem>>> getCategoryPlaylists(
    YtmCategoryTile category,
  ) async => const Result.success(<YtmDiscoveryItem>[]);

  @override
  Future<Result<CachedResponse<YtmChartsData>>> getCharts({
    bool forceRefresh = false,
  }) async => const Result.success(
    CachedResponse<YtmChartsData>(data: YtmChartsData()),
  );

  @override
  Future<Result<CachedResponse<YtmExploreData>>> getExploreData({
    bool forceRefresh = false,
  }) async => const Result.success(
    CachedResponse<YtmExploreData>(
      data: YtmExploreData(charts: YtmChartsData()),
    ),
  );

  @override
  Future<Result<CachedResponse<List<YtmHomeSection>>>> getHomeSections({
    bool forceRefresh = false,
  }) async => const Result.success(
    CachedResponse<List<YtmHomeSection>>(data: <YtmHomeSection>[]),
  );

  @override
  Future<Result<String?>> getLyricsText(String videoId) async =>
      const Result.success(null);

  @override
  Future<Result<YtmPlaylistDetails>> getPlaylist(String playlistId) async =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));

  @override
  Future<Result<List<YtmDiscoveryItem>>> getRelatedSongs(
    String videoId,
  ) async => const Result.success(<YtmDiscoveryItem>[]);

  @override
  Future<Result<List<String>>> getSearchSuggestions(String query) async =>
      const Result.success(<String>[]);

  @override
  Future<Result<YtmSongDetails>> getSong(String videoId) async =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));

  @override
  Future<Result<YtmPlayableStream>> resolvePlayableStream(
    String videoId, {
    required AudioQualityPreference quality,
    bool forceRefresh = false,
    String? preferredMimeType,
    AudioCodec? preferredCodec,
    bool preserveCodec = false,
    bool excludeFailedClients = false,
    bool Function()? isCancelled,
  }) async => const Result.failure(NetworkFailure('Offline', isOffline: true));

  @override
  Result<YtmUrlTarget> resolveUrl(Uri url) =>
      const Result.failure(ValidationFailure('Unsupported'));

  @override
  Future<Result<YtmSearchResults>> search(
    String query, {
    YtmSearchFilter filter = YtmSearchFilter.all,
    YtmSearchScope scope = YtmSearchScope.keyword,
  }) async => Result.success(YtmSearchResults(query: query));
}

class _FixedSettingsNotifier extends SettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}
