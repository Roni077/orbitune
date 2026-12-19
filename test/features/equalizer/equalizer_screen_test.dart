import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/features/equalizer/data/audio_effects_backend.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_providers.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_screen.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../player/dual_audio_playback_engine_test.dart';
import '../player/orbitune_audio_handler_test.dart';

class _FakeEffectsBackend implements AudioEffectsBackend {
  int applyCallCount = 0;
  bool? lastEnabled;

  @override
  Future<void> applyConfig({
    required int audioSessionId,
    required bool enabled,
    required List<double> bandsDb,
    required int bassBoost,
    required int virtualizer,
    required double trebleDb,
    required double balance,
  }) async {
    applyCallCount++;
    lastEnabled = enabled;
  }

  @override
  Future<void> attachSession(int audioSessionId) async {}

  @override
  Future<void> disposeEffects() async {}

  @override
  Future<AudioEffectsCapabilities> getCapabilities() async =>
      const AudioEffectsCapabilities(
        supportsDynamicsProcessing: true,
        supportsBalance: true,
      );
}

class _FixedSettingsNotifier extends SettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Equalizer Screen (#19)', () {
    Future<
      ({
        SharedPreferences prefs,
        DatabaseHelper dbHelper,
        OrbituneAudioHandler handler,
        List<FakeAudioEnginePlayer> players,
        _FakeEffectsBackend effectsBackend,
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
      await dbHelper.database;
      final players = <FakeAudioEnginePlayer>[];
      final handler = createOrbituneAudioHandler(
        databaseHelper: dbHelper,
        logger: logger,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => <ConnectivityResult>[
            ConnectivityResult.none,
          ],
        ),
        playerFactory: (_) {
          final p = FakeAudioEnginePlayer();
          players.add(p);
          return p;
        },
        sessionAdapter: FakeAudioSessionAdapter(),
      );
      return (
        prefs: prefs,
        dbHelper: dbHelper,
        handler: handler,
        players: players,
        effectsBackend: _FakeEffectsBackend(),
      );
    }

    Widget buildScreen(
      ({
        SharedPreferences prefs,
        DatabaseHelper dbHelper,
        OrbituneAudioHandler handler,
        List<FakeAudioEnginePlayer> players,
        _FakeEffectsBackend effectsBackend,
      })
      env, {
      double textScale = 1.4,
    }) {
      return MediaQuery(
        data: MediaQueryData(
          disableAnimations: true,
          textScaler: TextScaler.linear(textScale),
        ),
        child: ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(env.prefs),
            databaseHelperProvider.overrideWithValue(env.dbHelper),
            audioHandlerProvider.overrideWithValue(env.handler),
            audioEffectsBackendProvider.overrideWithValue(env.effectsBackend),
            settingsProvider.overrideWith(
              () => _FixedSettingsNotifier(
                const AppSettings(onboardingCompleted: true),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(amoled: true, useDynamicColor: false),
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const EqualizerScreen(),
          ),
        ),
      );
    }

    testWidgets(
      'renders all 10 bands visibly at 360x780 without horizontal clipping (ISS-14)',
      (WidgetTester tester) async {
        final env = (await tester.runAsync(createEnv))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildScreen(env, textScale: 1.0));
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('eq_band_slider_0'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        for (var i = 0; i < 10; i++) {
          final slider = find.byKey(ValueKey<String>('eq_band_slider_$i'));
          expect(slider, findsOneWidget);
          final box = tester.getRect(slider);
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(360));
        }
      },
    );

    testWidgets(
      'toggles DSP, switches presets, saves custom profile, and passes accessibility',
      (WidgetTester tester) async {
        final env = (await tester.runAsync(createEnv))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final handle = tester.ensureSemantics();

        const track = Track(
          id: 'eq_1',
          sourceType: TrackSourceType.local,
          title: 'Mastered Track',
          artist: 'Artist',
          replayGainDb: -3.2,
          localPath: '/music/mastered.flac',
        );
        await tester.runAsync(
          () => env.handler.playTracks(<Track>[track], autoPlay: false),
        );
        env.players.first.emitSessionId(77);

        await tester.pumpWidget(buildScreen(env));
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .byKey(const ValueKey<String>('eq_band_slider_0'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('equalizer_screen')),
          findsOneWidget,
        );

        for (var i = 0; i < 10; i++) {
          expect(
            find.byKey(ValueKey<String>('eq_band_slider_$i')),
            findsOneWidget,
          );
        }

        await tester.tap(
          find.byKey(const ValueKey<String>('equalizer_enable_switch')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pumpAndSettle();
        expect(env.effectsBackend.lastEnabled, isTrue);

        await tester.tap(
          find.byKey(const ValueKey<String>('eq_profile_preset_bass_boost')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('equalizer_save_profile_btn')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('eq_save_profile_name_field')),
          'StudioWarm',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('eq_save_profile_confirm_btn')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();
        expect(find.text('StudioWarm'), findsWidgets);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );
  });
}
