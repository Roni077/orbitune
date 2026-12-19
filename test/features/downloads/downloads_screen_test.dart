import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/features/downloads/data/download_manager.dart';
import 'package:orbitune/features/downloads/presentation/downloads_providers.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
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

  group('Downloads Screen (#17)', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('orbitune_dl_ui_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets(
      'blocks YouTube URLs, avoids duplicate primary CTAs, and hides raw internal path (ISS-11)',
      (WidgetTester tester) async {
        late final SharedPreferences prefs;
        late final DatabaseHelper dbHelper;
        late final OrbituneAudioHandler handler;
        late final DownloadManager downloadManager;

        await tester.runAsync(() async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          prefs = await SharedPreferences.getInstance();
          final logger = AppLogger();
          dbHelper = DatabaseHelper(
            logger: logger,
            databaseFactory: databaseFactoryFfiNoIsolate,
            databasePath: inMemoryDatabasePath,
          );
          final connectivity = NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.wifi,
            ],
          );
          handler = createOrbituneAudioHandler(
            databaseHelper: dbHelper,
            logger: logger,
            connectivityService: connectivity,
            sessionAdapter: FakeAudioSessionAdapter(),
            cacheDirectoryProvider: () async => tempDir,
            playerFactory: (_) => FakeAudioEnginePlayer(),
          );
          downloadManager = DownloadManager(
            databaseHelper: dbHelper,
            connectivityService: connectivity,
            logger: logger,
            defaultDirectoryProvider: () async => tempDir,
            cacheDirectoryProvider: () async => tempDir,
          );
          await downloadManager.initialize();
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await downloadManager.dispose();
            await handler.disposeHandler();
            await dbHelper.close();
          });
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              databaseHelperProvider.overrideWithValue(dbHelper),
              audioHandlerProvider.overrideWithValue(handler),
              downloadManagerProvider.overrideWithValue(downloadManager),
              settingsProvider.overrideWith(
                () => _FixedSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.downloads),
          ),
        );
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find
              .textContaining(AppConstants.defaultDownloadsSubdir)
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('downloads_screen')),
          findsOneWidget,
        );
        // Storage card displays friendly folder basename rather than raw internal path.
        expect(
          find.textContaining(AppConstants.defaultDownloadsSubdir),
          findsOneWidget,
        );
        expect(find.textContaining(tempDir.path), findsNothing);
        expect(
          find.byKey(const ValueKey<String>('downloads_pick_folder_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('downloads_add_url_btn')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey<String>('downloads_add_url_btn')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('downloads_url_input')),
          'https://music.youtube.com/watch?v=dQw4w9WgXcQ',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('downloads_url_confirm_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Streaming-only links cannot be downloaded.'),
          findsOneWidget,
        );
      },
    );
  });
}
