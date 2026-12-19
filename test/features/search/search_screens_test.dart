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

class _FixedSettingsNotifier extends SettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  setUpAll(() {
    registerFallbackValue(Uri.parse('https://example.com'));
    registerFallbackValue(YtmSearchFilter.all);
    registerFallbackValue(YtmSearchScope.keyword);
  });

  group('Search (#5) & Search Results (#6) Screens', () {
    Future<
      ({
        SharedPreferences prefs,
        DatabaseHelper dbHelper,
        OrbituneAudioHandler handler,
        _MockYouTubeMusicRepository ytmRepo,
      })
    >
    createEnv() async {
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
          checkOverride: () async => <ConnectivityResult>[
            ConnectivityResult.wifi,
          ],
        ),
        sessionAdapter: FakeAudioSessionAdapter(),
        playerFactory: (_) => FakeAudioEnginePlayer(),
      );
      final ytmRepo = _MockYouTubeMusicRepository();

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

      return (
        prefs: prefs,
        dbHelper: dbHelper,
        handler: handler,
        ytmRepo: ytmRepo,
      );
    }

    testWidgets(
      'Search (#5) detects YouTube URLs and Search Results (#6) filters & sorts',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 860));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = (await tester.runAsync(createEnv))!;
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
                () => _FixedSettingsNotifier(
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
          if (find.text('Deep Orbit').evaluate().isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('song_details_screen')),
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
                () => _FixedSettingsNotifier(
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
          if (find.text('Neon Horizon').evaluate().isNotEmpty) {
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
  });
}
