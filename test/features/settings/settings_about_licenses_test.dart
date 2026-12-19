import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/features/settings/data/settings_repository.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Settings, About & Open-Source Licenses Screens', () {
    Future<({SharedPreferences prefs, DatabaseHelper dbHelper})>
    setupEnv() async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'orbitune.settings.v1': '{"onboardingCompleted":true}',
      });
      final prefs = await SharedPreferences.getInstance();
      final dbHelper = DatabaseHelper(
        logger: AppLogger(),
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      return (prefs: prefs, dbHelper: dbHelper);
    }

    testWidgets(
      'Settings switches language to Spanish, clears history/cache, resets settings, and opens About & Licenses',
      (WidgetTester tester) async {
        final env = await setupEnv();
        addTearDown(env.dbHelper.close);

        PackageInfo.setMockInitialValues(
          appName: 'Orbitune',
          packageName: 'com.orbitune.music',
          version: '1.0.0',
          buildNumber: '1',
          buildSignature: 'test',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              settingsRepositoryProvider.overrideWith(
                (ref) => SettingsRepository(
                  preferences: env.prefs,
                  logger: ref.watch(appLoggerProvider),
                  emptyDiskCache: () async {},
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.settings),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('settings_screen')),
          findsOneWidget,
        );

        // Open Appearance -> switch language to Spanish via modal selector
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_nav_appearance')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('setting_language')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Español').last);
        await tester.pumpAndSettle();
        expect(find.text('Apariencia'), findsWidgets);

        // Back to Settings Hub
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('Ajustes'), findsWidgets);

        // Open Library & History -> Clear Playback History and confirm
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_nav_library')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('setting_clear_playback')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('dialog_confirm_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Historial de reproducción borrado.'), findsOneWidget);

        // Back to Settings Hub -> Open Storage & Cache -> Clear Cache & Reset Settings
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_nav_storage')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('setting_clear_cache')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Caché liberada.'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('setting_reset_settings')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('dialog_confirm_btn')),
        );
        await tester.pumpAndSettle();

        // Back to Settings Hub and verify English restored
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsWidgets);

        // Verify Playback & Audio, Network & Streaming, and Downloads subscreens
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_nav_playback')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('settings_playback_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('setting_audio_quality')),
          findsOneWidget,
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_nav_network')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('settings_network_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('setting_network_mode')),
          findsOneWidget,
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_nav_downloads')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('settings_downloads_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('setting_download_wifi_only')),
          findsOneWidget,
        );
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Navigate to About screen
        final aboutLink = find.byKey(
          const ValueKey<String>('setting_about_link'),
        );
        await tester.ensureVisible(aboutLink);
        await tester.pumpAndSettle();
        await tester.tap(aboutLink);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('about_screen')),
          findsOneWidget,
        );
        expect(find.text('Version 1.0.0 (1)'), findsOneWidget);

        // Navigate to Open-Source Licenses screen and filter
        ScaffoldMessenger.of(
          tester.element(find.byKey(const ValueKey<String>('about_screen'))),
        ).clearSnackBars();
        await tester.pumpAndSettle();
        final aboutLicensesBtn = find.byKey(
          const ValueKey<String>('about_licenses_btn'),
        );
        await tester.ensureVisible(aboutLicensesBtn);
        await tester.pumpAndSettle();
        await tester.tap(aboutLicensesBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('licenses_screen')),
          findsOneWidget,
        );
        expect(find.text('orbitune (Application)'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey<String>('licenses_search_field')),
          'Space Grotesk',
        );
        await tester.pumpAndSettle();
        expect(find.text('Space Grotesk Font (SIL OFL 1.1)'), findsOneWidget);
        expect(find.text('orbitune (Application)'), findsNothing);

        // Tap license entry to open simplified license dialog
        await tester.tap(find.text('Space Grotesk Font (SIL OFL 1.1)'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
      },
    );
  });
}
