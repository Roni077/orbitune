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

  group('Explore Screen (#4)', () {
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

      when(
        () => ytmRepo.getHomeSections(forceRefresh: any(named: 'forceRefresh')),
      ).thenAnswer(
        (_) async => const Result.success(
          CachedResponse<List<YtmHomeSection>>(data: <YtmHomeSection>[]),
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

      return (
        prefs: prefs,
        dbHelper: dbHelper,
        handler: handler,
        ytmRepo: ytmRepo,
      );
    }

    testWidgets(
      'renders charts, new releases, genres, and moods on wide layout',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(720, 900));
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
            child: const OrbituneApp(initialLocation: AppRoutes.explore),
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Neon Dawn').evaluate().isNotEmpty) {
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
  });
}
