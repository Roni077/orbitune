import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dual_audio_playback_engine_test.dart';
import 'orbitune_audio_handler_test.dart';

class _FixedSettingsNotifier extends SettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Mini-Player, Now Playing (#11) & Queue (#12) Screens', () {
    Future<
      ({
        SharedPreferences prefs,
        DatabaseHelper dbHelper,
        OrbituneAudioHandler handler,
        List<FakeAudioEnginePlayer> players,
      })
    >
    createTestEnv({bool seedTracks = true}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final logger = AppLogger();
      final dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      final players = <FakeAudioEnginePlayer>[];
      final session = FakeAudioSessionAdapter();
      final tempDir = await Directory.systemTemp.createTemp('orbitune_ui_');
      addTearDown(() => tempDir.delete(recursive: true));
      final handler = createOrbituneAudioHandler(
        databaseHelper: dbHelper,
        logger: logger,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => <ConnectivityResult>[
            ConnectivityResult.wifi,
          ],
        ),
        sessionAdapter: session,
        cacheDirectoryProvider: () async => tempDir,
        playerFactory: (_) {
          final p = FakeAudioEnginePlayer();
          players.add(p);
          return p;
        },
      );

      if (seedTracks) {
        await handler.playTracks(const <Track>[
          Track(
            id: 's1',
            sourceType: TrackSourceType.directUrl,
            title: 'Midnight Signal Across The Orbiting Horizon',
            artist: 'Celestial Ensemble',
            album: 'Deep Space Sessions',
            durationMs: 240000,
            codec: AudioCodec.flac,
            streamUri: 'https://example.com/s1.flac',
          ),
          Track(
            id: 's2',
            sourceType: TrackSourceType.directUrl,
            title: 'Solar Drift',
            artist: 'Nova Pulse',
            durationMs: 190000,
            codec: AudioCodec.mp3,
            streamUri: 'https://example.com/s2.mp3',
          ),
        ]);
      }

      return (
        prefs: prefs,
        dbHelper: dbHelper,
        handler: handler,
        players: players,
      );
    }

    testWidgets(
      'Mini-Player displays active track, controls play/pause & next, and opens Now Playing',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = (await tester.runAsync(() => createTestEnv()))!;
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
              settingsProvider.overrideWith(
                () => _FixedSettingsNotifier(
                  const AppSettings(
                    onboardingCompleted: true,
                    maxCacheSizeMb: 0,
                  ),
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.home),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const ValueKey<String>('mini_player_container')),
          findsOneWidget,
        );
        expect(
          find.text('Midnight Signal Across The Orbiting Horizon'),
          findsOneWidget,
        );

        // Mini-player exposes Previous, Play/Pause, and Next controls.
        expect(
          find.byKey(const ValueKey<String>('mini_player_previous')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('mini_player_play_pause')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('mini_player_next')),
          findsOneWidget,
        );

        // Toggle pause via mini-player
        await tester.tap(
          find.byKey(const ValueKey<String>('mini_player_play_pause')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(env.handler.currentSnapshot.playing, isFalse);

        // Skip next via mini-player
        await tester.tap(
          find.byKey(const ValueKey<String>('mini_player_next')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(env.handler.currentSnapshot.currentTrack?.id, 's2');

        // Skip previous via mini-player
        await tester.tap(
          find.byKey(const ValueKey<String>('mini_player_previous')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(env.handler.currentSnapshot.currentTrack?.id, 's1');

        // Tap mini-player to open Now Playing
        await tester.tap(
          find.byKey(const ValueKey<String>('mini_player_container')),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byKey(const ValueKey<String>('now_playing_screen')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Now Playing (#11) supports controls, reduced motion, two-pane >=1024dp, and accessibility guidelines',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final handle = tester.ensureSemantics();

        final env = (await tester.runAsync(() => createTestEnv()))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(env.prefs),
                databaseHelperProvider.overrideWithValue(env.dbHelper),
                audioHandlerProvider.overrideWithValue(env.handler),
                settingsProvider.overrideWith(
                  () => _FixedSettingsNotifier(
                    const AppSettings(
                      onboardingCompleted: true,
                      maxCacheSizeMb: 0,
                    ),
                  ),
                ),
              ],
              child: const OrbituneApp(initialLocation: AppRoutes.nowPlaying),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('FLAC'), findsOneWidget);
        expect(find.text('Celestial Ensemble'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('now_playing_seek_backward')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('now_playing_seek_forward')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('now_playing_shuffle')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(env.handler.currentSnapshot.shuffleEnabled, isTrue);

        await tester.tap(
          find.byKey(const ValueKey<String>('now_playing_repeat')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(
          find.byKey(const ValueKey<String>('now_playing_favorite')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        final favorites = await tester.runAsync(
          () => env.dbHelper.database.then((d) => d.query('favorites')),
        );
        expect(favorites, isNotEmpty);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        // Expanded >= 1024dp renders embedded live queue pane
        await tester.binding.setSurfaceSize(const Size(1100, 800));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byKey(const ValueKey<String>('now_playing_embedded_queue')),
          findsOneWidget,
        );
        handle.dispose();
      },
    );

    testWidgets(
      'Queue (#12) supports saving as playlist, clearing queue, and empty state',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = (await tester.runAsync(() => createTestEnv()))!;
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
              settingsProvider.overrideWith(
                () => _FixedSettingsNotifier(
                  const AppSettings(
                    onboardingCompleted: true,
                    maxCacheSizeMb: 0,
                  ),
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.queue),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const ValueKey<String>('queue_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('queue_list')),
          findsOneWidget,
        );

        // Save queue as playlist
        await tester.tap(
          find.byKey(const ValueKey<String>('queue_save_playlist_btn')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.enterText(
          find.byKey(const ValueKey<String>('queue_playlist_name_field')),
          'Phase 2 Mix',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('dialog_confirm_btn')),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final savedPlaylists = (await tester.runAsync(() async {
          final db = await env.dbHelper.database;
          return db.query('playlists');
        }))!;
        expect(savedPlaylists.length, 1);
        expect(savedPlaylists.single['name'], 'Phase 2 Mix');

        // Clear queue -> shows empty state
        await tester.tap(find.byKey(const ValueKey<String>('queue_clear_btn')));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(
          find.byKey(const ValueKey<String>('dialog_confirm_btn')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pumpAndSettle();
        expect(env.handler.currentSnapshot.queue, isEmpty);
        expect(find.text('Your queue is empty'), findsOneWidget);
      },
    );
  });
}
