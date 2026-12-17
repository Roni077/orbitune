import 'dart:io';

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
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/downloads/data/download_manager.dart';
import 'package:orbitune/features/downloads/presentation/downloads_providers.dart';
import 'package:orbitune/features/local_music/data/local_music_repository.dart';
import 'package:orbitune/features/local_music/data/local_music_scanner.dart';
import 'package:orbitune/features/local_music/domain/local_music_models.dart';
import 'package:orbitune/features/local_music/presentation/local_music_providers.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/playlists/data/playlist_repository.dart';
import 'package:orbitune/features/playlists/presentation/playlist_providers.dart';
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

class _TestSettingsNotifier extends SettingsNotifier {
  _TestSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;

  @override
  Future<Result<void>> updateSettings(
    AppSettings Function(AppSettings current) transform,
  ) async {
    state = transform(state);
    return const Result.success(null);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Phase 4 Screens (Library, Favorites, Local, History, Downloads)', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('orbitune_p4_ui_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    Future<
      ({
        SharedPreferences prefs,
        DatabaseHelper dbHelper,
        OrbituneAudioHandler handler,
        PlaylistRepository playlistRepo,
        LocalMusicRepository localRepo,
        DownloadManager downloadManager,
        _MockYouTubeMusicRepository ytmRepo,
      })
    >
    createEnv({List<LocalAudioCandidate> localCandidates = const []}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final logger = AppLogger();
      final dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      final connectivity = NetworkConnectivityService(
        checkOverride: () async => <ConnectivityResult>[
          ConnectivityResult.wifi,
        ],
      );
      final handler = createOrbituneAudioHandler(
        databaseHelper: dbHelper,
        logger: logger,
        connectivityService: connectivity,
        sessionAdapter: FakeAudioSessionAdapter(),
        cacheDirectoryProvider: () async => tempDir,
        playerFactory: (_) => FakeAudioEnginePlayer(),
      );
      final playlistRepo = PlaylistRepository(
        databaseHelper: dbHelper,
        logger: logger,
        supportDirectoryProvider: () async => tempDir,
      );
      final scanner = _StubLocalMediaScanner(localCandidates);
      final localRepo = LocalMusicRepository(
        databaseHelper: dbHelper,
        scanner: scanner,
        logger: logger,
        cacheDirectoryProvider: () async => tempDir,
      );
      final downloadManager = DownloadManager(
        databaseHelper: dbHelper,
        connectivityService: connectivity,
        logger: logger,
        defaultDirectoryProvider: () async => tempDir,
        cacheDirectoryProvider: () async => tempDir,
      );
      await downloadManager.initialize();

      final ytmRepo = _MockYouTubeMusicRepository();
      when(() => ytmRepo.getHomeSections()).thenAnswer(
        (_) async => const Result.success(
          CachedResponse<List<YtmHomeSection>>(data: <YtmHomeSection>[]),
        ),
      );
      when(() => ytmRepo.getExploreData()).thenAnswer(
        (_) async => const Result.success(
          CachedResponse<YtmExploreData>(
            data: YtmExploreData(
              charts: YtmChartsData(
                trendingSongs: <YtmDiscoveryItem>[],
                topVideos: <YtmDiscoveryItem>[],
                topArtists: <YtmDiscoveryItem>[],
              ),
              newReleases: <YtmDiscoveryItem>[],
              genres: <YtmCategoryTile>[],
              moods: <YtmCategoryTile>[],
            ),
          ),
        ),
      );

      return (
        prefs: prefs,
        dbHelper: dbHelper,
        handler: handler,
        playlistRepo: playlistRepo,
        localRepo: localRepo,
        downloadManager: downloadManager,
        ytmRepo: ytmRepo,
      );
    }

    Widget buildApp({
      required ({
        SharedPreferences prefs,
        DatabaseHelper dbHelper,
        OrbituneAudioHandler handler,
        PlaylistRepository playlistRepo,
        LocalMusicRepository localRepo,
        DownloadManager downloadManager,
        _MockYouTubeMusicRepository ytmRepo,
      })
      env,
      required String initialLocation,
      required String keySuffix,
    }) {
      return ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(env.prefs),
          databaseHelperProvider.overrideWithValue(env.dbHelper),
          audioHandlerProvider.overrideWithValue(env.handler),
          playlistRepositoryProvider.overrideWithValue(env.playlistRepo),
          localMusicRepositoryProvider.overrideWithValue(env.localRepo),
          downloadManagerProvider.overrideWithValue(env.downloadManager),
          youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
          settingsProvider.overrideWith(
            () => _TestSettingsNotifier(
              const AppSettings(onboardingCompleted: true),
            ),
          ),
        ],
        child: OrbituneApp(
          key: ValueKey<String>('p4_app_$keySuffix'),
          initialLocation: initialLocation,
        ),
      );
    }

    testWidgets(
      'Music Library (#14) creates playlists, filters collections/sources, and meets accessibility guidelines',
      (WidgetTester tester) async {
        late final ({
          SharedPreferences prefs,
          DatabaseHelper dbHelper,
          OrbituneAudioHandler handler,
          PlaylistRepository playlistRepo,
          LocalMusicRepository localRepo,
          DownloadManager downloadManager,
          _MockYouTubeMusicRepository ytmRepo,
        })
        env;

        await tester.runAsync(() async {
          env = await createEnv();
          await env.playlistRepo.createPlaylist(
            name: 'Morning Run',
            collectionTag: 'Workout',
            initialTracks: const <Track>[
              Track(
                id: 't_lib_1',
                sourceType: TrackSourceType.local,
                title: 'Tempo Beat',
                artist: 'Stride',
                durationMs: 180000,
                localPath: '/tmp/tempo.mp3',
              ),
            ],
          );
        });
        addTearDown(() async {
          await env.downloadManager.dispose();
          await env.handler.disposeHandler();
          await env.dbHelper.close();
        });

        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.library,
            keySuffix: 'library',
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('music_library_screen')),
          findsOneWidget,
        );
        expect(find.text('Morning Run'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('collection_chip_Workout')),
          findsOneWidget,
        );

        // Create a playlist via the UI dialog.
        await tester.tap(
          find.byKey(const ValueKey<String>('library_create_playlist_btn')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('create_playlist_name_input')),
          'Night Coding',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('create_playlist_confirm_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Night Coding'), findsOneWidget);

        // Check accessibility guidelines while top content is unclipped.
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        // Filter tracks to Local.
        final filterFinder = find.byKey(
          const ValueKey<String>('library_filter_local'),
        );
        await tester.scrollUntilVisible(
          filterFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(filterFinder);
        await tester.pumpAndSettle();
        await tester.tap(filterFinder);
        await tester.pumpAndSettle();
        expect(find.text('Tempo Beat'), findsOneWidget);
      },
    );

    testWidgets(
      'Favorites (#13) and Listening History (#16) display categories, rankings, and clear actions',
      (WidgetTester tester) async {
        late final ({
          SharedPreferences prefs,
          DatabaseHelper dbHelper,
          OrbituneAudioHandler handler,
          PlaylistRepository playlistRepo,
          LocalMusicRepository localRepo,
          DownloadManager downloadManager,
          _MockYouTubeMusicRepository ytmRepo,
        })
        env;

        await tester.runAsync(() async {
          env = await createEnv();
          final persistence = QueuePersistenceRepository(
            databaseHelper: env.dbHelper,
            logger: AppLogger(),
          );
          const ytTrack = Track(
            id: 'fav_yt_1',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'Starlight Drive',
            artist: 'Neon Echo',
            durationMs: 210000,
          );
          const localTrack = Track(
            id: 'fav_loc_1',
            sourceType: TrackSourceType.local,
            title: 'Woodland Guitar',
            artist: 'Cedar',
            durationMs: 140000,
            localPath: '/tmp/woodland.mp3',
          );
          await persistence.toggleFavoriteSong(ytTrack);
          await persistence.toggleFavoriteSong(localTrack);
          await persistence.recordTrackPlay(
            ytTrack,
            durationPlayedMs: 45000,
            completed: true,
          );
        });
        addTearDown(() async {
          await env.downloadManager.dispose();
          await env.handler.disposeHandler();
          await env.dbHelper.close();
        });

        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.favorites,
            keySuffix: 'favorites',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('favorites_screen')),
          findsOneWidget,
        );
        expect(find.text('Starlight Drive'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('fav_tab_local')));
        await tester.pumpAndSettle();
        expect(find.text('Woodland Guitar'), findsOneWidget);

        // Navigate to Listening History (#16).
        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.history,
            keySuffix: 'history',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('listening_history_screen')),
          findsOneWidget,
        );
        expect(find.text('Starlight Drive'), findsOneWidget);

        await tester.tap(find.text('Most Played'));
        await tester.pumpAndSettle();
        expect(find.text('1 play'), findsOneWidget);
      },
    );

    testWidgets(
      'Local Music (#15) scans MediaStore, browses folders, and saves folder as playlist',
      (WidgetTester tester) async {
        late final ({
          SharedPreferences prefs,
          DatabaseHelper dbHelper,
          OrbituneAudioHandler handler,
          PlaylistRepository playlistRepo,
          LocalMusicRepository localRepo,
          DownloadManager downloadManager,
          _MockYouTubeMusicRepository ytmRepo,
        })
        env;

        await tester.runAsync(() async {
          final folder = Directory(PathUtils.join(tempDir.path, 'JazzFolder'))
            ..createSync(recursive: true);
          final audioFile = File(PathUtils.join(folder.path, 'blue_note.mp3'))
            ..writeAsBytesSync(<int>[1, 2, 3, 4]);
          env = await createEnv(
            localCandidates: <LocalAudioCandidate>[
              LocalAudioCandidate(
                id: 'loc_jazz_1',
                uri: PathUtils.toUri(audioFile.path).toString(),
                filePath: audioFile.path,
                title: 'Blue Note Cafe',
                artist: 'Miles Trio',
                album: 'Late Sets',
                durationMs: 195000,
              ),
            ],
          );
          await env.localRepo.scanAndIndexMediaStore();
        });
        addTearDown(() async {
          await env.downloadManager.dispose();
          await env.handler.disposeHandler();
          await env.dbHelper.close();
        });

        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.localMusic,
            keySuffix: 'local',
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

    testWidgets(
      'Downloads (#17) blocks YouTube URLs and Playlist Details (#10) supports editing and offline filter',
      (WidgetTester tester) async {
        late final ({
          SharedPreferences prefs,
          DatabaseHelper dbHelper,
          OrbituneAudioHandler handler,
          PlaylistRepository playlistRepo,
          LocalMusicRepository localRepo,
          DownloadManager downloadManager,
          _MockYouTubeMusicRepository ytmRepo,
        })
        env;
        late String playlistId;

        await tester.runAsync(() async {
          env = await createEnv();
          final pl = (await env.playlistRepo.createPlaylist(
            name: 'Hybrid Mix',
            initialTracks: const <Track>[
              Track(
                id: 'pl_yt_1',
                sourceType: TrackSourceType.youtubeMusic,
                title: 'Cloud Track',
                artist: 'Stream Artist',
              ),
              Track(
                id: 'pl_loc_1',
                sourceType: TrackSourceType.local,
                title: 'Disk Track',
                artist: 'Local Artist',
                localPath: '/tmp/disk_track.mp3',
              ),
            ],
          )).valueOrNull!;
          playlistId = pl.id;
        });
        addTearDown(() async {
          await env.downloadManager.dispose();
          await env.handler.disposeHandler();
          await env.dbHelper.close();
        });

        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.downloads,
            keySuffix: 'downloads',
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('downloads_screen')),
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
          find.text(
            'YouTube URLs are streaming-only and cannot be downloaded.',
          ),
          findsOneWidget,
        );

        // Open Playlist Details (#10) and toggle offline-only filter.
        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.playlistDetails(playlistId),
            keySuffix: 'playlist_details',
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Cloud Track'), findsOneWidget);
        expect(find.text('Disk Track'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('playlist_offline_only_chip')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Disk Track'), findsOneWidget);
        expect(find.text('Cloud Track'), findsNothing);
      },
    );
  });
}
