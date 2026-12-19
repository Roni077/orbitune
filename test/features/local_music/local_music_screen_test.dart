import 'dart:io';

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
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/local_music/data/local_music_repository.dart';
import 'package:orbitune/features/local_music/data/local_music_scanner.dart';
import 'package:orbitune/features/local_music/domain/local_music_models.dart';
import 'package:orbitune/features/local_music/presentation/local_music_providers.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../player/dual_audio_playback_engine_test.dart';
import '../player/orbitune_audio_handler_test.dart';

class _StubLocalMediaScanner implements LocalMediaScanner {
  _StubLocalMediaScanner(this._candidates);

  final List<LocalAudioCandidate> _candidates;

  @override
  Future<Result<List<LocalAudioCandidate>>> scanDirectory(
    String directoryPath,
  ) async => Result.success(_candidates);

  @override
  Future<Result<List<LocalAudioCandidate>>> scanMediaStore() async =>
      Result.success(_candidates);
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

  group('Local Music Screen (#15)', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('orbitune_local_ui_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets(
      'scans MediaStore, browses folders, and saves folder as playlist',
      (WidgetTester tester) async {
        late final SharedPreferences prefs;
        late final DatabaseHelper dbHelper;
        late final OrbituneAudioHandler handler;
        late final LocalMusicRepository localRepo;

        await tester.runAsync(() async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          prefs = await SharedPreferences.getInstance();
          final logger = AppLogger();
          dbHelper = DatabaseHelper(
            logger: logger,
            databaseFactory: databaseFactoryFfiNoIsolate,
            databasePath: inMemoryDatabasePath,
          );
          handler = createOrbituneAudioHandler(
            databaseHelper: dbHelper,
            logger: logger,
            connectivityService: NetworkConnectivityService(
              checkOverride: () async => <ConnectivityResult>[
                ConnectivityResult.wifi,
              ],
            ),
            sessionAdapter: FakeAudioSessionAdapter(),
            cacheDirectoryProvider: () async => tempDir,
            playerFactory: (_) => FakeAudioEnginePlayer(),
          );
          final folder = Directory(PathUtils.join(tempDir.path, 'JazzFolder'))
            ..createSync(recursive: true);
          final audioFile = File(PathUtils.join(folder.path, 'blue_note.mp3'))
            ..writeAsBytesSync(<int>[1, 2, 3, 4]);
          localRepo = LocalMusicRepository(
            databaseHelper: dbHelper,
            scanner: _StubLocalMediaScanner(<LocalAudioCandidate>[
              LocalAudioCandidate(
                id: 'loc_jazz_1',
                uri: PathUtils.toUri(audioFile.path).toString(),
                filePath: audioFile.path,
                title: 'Blue Note Cafe',
                artist: 'Miles Trio',
                album: 'Late Sets',
                durationMs: 195000,
              ),
            ]),
            logger: logger,
            cacheDirectoryProvider: () async => tempDir,
          );
          await localRepo.scanAndIndexMediaStore();
        });
        addTearDown(() async {
          await tester.runAsync(() async {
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
              localMusicRepositoryProvider.overrideWithValue(localRepo),
              settingsProvider.overrideWith(
                () => _FixedSettingsNotifier(
                  const AppSettings(onboardingCompleted: true),
                ),
              ),
            ],
            child: const OrbituneApp(initialLocation: AppRoutes.localMusic),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('local_music_screen')),
          findsOneWidget,
        );
        expect(find.text('Blue Note Cafe'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('local_tab_folders')),
        );
        await tester.pumpAndSettle();
        expect(find.text('JazzFolder'), findsOneWidget);

        await tester.tap(find.text('JazzFolder'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('local_folder_save_playlist_btn')),
          findsOneWidget,
        );
      },
    );
  });
}
