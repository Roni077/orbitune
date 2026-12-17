import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/features/onboarding/presentation/onboarding_screen.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Splash & Onboarding Flows', () {
    testWidgets(
      'Splash routes first-time users to Onboarding and allows completing onboarding',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final dbHelper = DatabaseHelper(
          logger: AppLogger(),
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: inMemoryDatabasePath,
        );
        addTearDown(dbHelper.close);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                databaseHelperProvider.overrideWithValue(dbHelper),
              ],
              child: const OrbituneApp(initialLocation: AppRoutes.splash),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('onboarding_screen')),
          findsOneWidget,
        );

        // Advance through all 3 onboarding pages and complete.
        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding_next_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding_next_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding_next_btn')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('orbitune_bottom_nav')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Onboarding permission button invokes requester and meets accessibility guidelines',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final handle = tester.ensureSemantics();

        var requested = false;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              theme: AppTheme.dark(amoled: false, useDynamicColor: false),
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: OnboardingScreen(
                permissionRequester: () async {
                  requested = true;
                  return true;
                },
              ),
            ),
          ),
        );

        // Swipe to page 3
        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding_next_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding_next_btn')),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding_permissions_btn')),
        );
        await tester.pumpAndSettle();
        expect(requested, isTrue);
        expect(find.text('Permissions enabled'), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );

    testWidgets('Splash skips Onboarding when onboardingCompleted is true', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues(<String, Object>{
        'orbitune.settings.v1': '{"onboardingCompleted":true}',
      });
      final prefs = await SharedPreferences.getInstance();
      final dbHelper = DatabaseHelper(
        logger: AppLogger(),
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(dbHelper.close);

      expect(
        const AppSettings(onboardingCompleted: true).onboardingCompleted,
        isTrue,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              databaseHelperProvider.overrideWithValue(dbHelper),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.splash),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('onboarding_screen')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey<String>('orbitune_bottom_nav')),
        findsOneWidget,
      );
    });
  });
}
