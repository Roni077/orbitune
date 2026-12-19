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
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/radio/domain/radio_models.dart';
import 'package:orbitune/features/radio/presentation/internet_radio_screen.dart';
import 'package:orbitune/features/radio/presentation/radio_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../player/dual_audio_playback_engine_test.dart';
import '../player/orbitune_audio_handler_test.dart';

class _FixedSettingsNotifier extends SettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Internet Radio Screen (#20)', () {
    testWidgets(
      'adds station without duplicate CTAs, filters favorites, and passes accessibility guidelines',
      (WidgetTester tester) async {
        final env = await tester.runAsync(() async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefs = await SharedPreferences.getInstance();
          final logger = AppLogger();
          final dbHelper = DatabaseHelper(
            logger: logger,
            databaseFactory: databaseFactoryFfiNoIsolate,
            databasePath: inMemoryDatabasePath,
          );
          await dbHelper.database;
          final connectivity = NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.none,
            ],
          );
          final handler = createOrbituneAudioHandler(
            databaseHelper: dbHelper,
            logger: logger,
            connectivityService: connectivity,
            playerFactory: (_) => FakeAudioEnginePlayer(),
            sessionAdapter: FakeAudioSessionAdapter(),
          );
          return (
            prefs: prefs,
            dbHelper: dbHelper,
            handler: handler,
            connectivity: connectivity,
          );
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await env!.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              disableAnimations: true,
              textScaler: TextScaler.linear(1.4),
            ),
            child: ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(env!.prefs),
                databaseHelperProvider.overrideWithValue(env.dbHelper),
                audioHandlerProvider.overrideWithValue(env.handler),
                networkConnectivityServiceProvider.overrideWithValue(
                  env.connectivity,
                ),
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
                home: const InternetRadioScreen(),
              ),
            ),
          ),
        );
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('No radio stations yet').evaluate().isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('internet_radio_screen')),
          findsOneWidget,
        );
        expect(find.text('No radio stations yet'), findsOneWidget);
        // Single primary Add Station CTA (FAB only, no duplicate empty-state button).
        expect(find.text('Add Station'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('radio_add_station_fab')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('radio_dialog_name')),
          'Orbit Chill FM',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('radio_dialog_url')),
          'https://stream.example.org/chill.mp3',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('radio_dialog_category')),
          'Chill',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('radio_dialog_save')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Orbit Chill FM'), findsOneWidget);

        final stationsRes = await tester.runAsync(
          () => ProviderScope.containerOf(
            tester.element(find.byType(InternetRadioScreen)),
          ).read(radioRepositoryProvider).getStations(),
        );
        final RadioStation saved = stationsRes!.valueOrNull!.first;
        await tester.tap(find.byKey(ValueKey<String>('radio_fav_${saved.id}')));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('radio_filter_favorites')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Orbit Chill FM'), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );
  });
}
