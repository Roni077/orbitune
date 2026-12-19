import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/features/downloads/data/download_manager.dart';
import 'package:orbitune/features/downloads/presentation/downloads_providers.dart';
import 'package:orbitune/features/library/data/library_repository.dart';
import 'package:orbitune/features/library/presentation/listening_history_screen.dart';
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
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../player/dual_audio_playback_engine_test.dart';
import '../player/orbitune_audio_handler_test.dart';

class _MockYouTubeMusicRepository extends Mock
    implements YouTubeMusicRepository {}

class _UnusedLocalScanner implements LocalMediaScanner {
  @override
  Future<Result<List<LocalAudioCandidate>>> scanDirectory(
    String directoryPath,
  ) async => const Result.success(<LocalAudioCandidate>[]);

  @override
  Future<Result<List<LocalAudioCandidate>>> scanMediaStore() async =>
      const Result.success(<LocalAudioCandidate>[]);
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

  group('Library (#14), Favorites (#13) & Listening History (#16)', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('orbitune_lib_ui_');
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
    createEnv() async {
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
      final localRepo = LocalMusicRepository(
        databaseHelper: dbHelper,
        scanner: _UnusedLocalScanner(),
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
            data: YtmExploreData(charts: YtmChartsData()),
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
        key: ValueKey<String>('lib_scope_$keySuffix'),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(env.prefs),
          databaseHelperProvider.overrideWithValue(env.dbHelper),
          audioHandlerProvider.overrideWithValue(env.handler),
          playlistRepositoryProvider.overrideWithValue(env.playlistRepo),
          localMusicRepositoryProvider.overrideWithValue(env.localRepo),
          downloadManagerProvider.overrideWithValue(env.downloadManager),
          youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
          settingsProvider.overrideWith(
            () => _FixedSettingsNotifier(
              const AppSettings(onboardingCompleted: true),
            ),
          ),
        ],
        child: OrbituneApp(
          key: ValueKey<String>('lib_app_$keySuffix'),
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

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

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

    test(
      'SQLite repositories paginate via LIMIT/OFFSET and hit indexes',
      () async {
        final logger = AppLogger();
        final dbHelper = DatabaseHelper(
          logger: logger,
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: inMemoryDatabasePath,
        );
        addTearDown(dbHelper.close);
        final db = await dbHelper.database;

        final now = DateTime.now().millisecondsSinceEpoch;
        for (var i = 0; i < 65; i++) {
          final id = 'trk_${i.toString().padLeft(2, '0')}';
          await dbHelper.upsertTrack(<String, Object?>{
            'id': id,
            'source_type': i.isEven ? 'local' : 'download',
            'title': 'Song $i',
            'artist': 'Artist $i',
            'duration_ms': 180000,
            'is_downloadable': 0,
            'created_at_ms': now + i,
            'updated_at_ms': now + i,
          });
          await dbHelper.recordTrackPlay(
            trackId: id,
            playedAtMs: now + i * 1000,
            durationPlayedMs: 60000,
            completed: true,
          );
        }

        final libRepo = LibraryRepository(
          databaseHelper: dbHelper,
          logger: logger,
        );
        final localRepo = LocalMusicRepository(
          databaseHelper: dbHelper,
          scanner: _UnusedLocalScanner(),
          logger: logger,
        );

        final page1 = (await libRepo.getLibraryTracks(
          limit: 25,
          offset: 0,
        )).valueOrNull!;
        final page2 = (await libRepo.getLibraryTracks(
          limit: 25,
          offset: 25,
        )).valueOrNull!;
        expect(page1.length, 25);
        expect(page2.length, 25);
        expect(
          page1
              .map((t) => t.id)
              .toSet()
              .intersection(page2.map((t) => t.id).toSet()),
          isEmpty,
        );

        final historyPage1 = (await libRepo.getListeningHistory(
          limit: 30,
          offset: 0,
        )).valueOrNull!;
        final historyPage2 = (await libRepo.getListeningHistory(
          limit: 30,
          offset: 30,
        )).valueOrNull!;
        expect(historyPage1.length, 30);
        expect(historyPage2.length, 30);
        expect(
          historyPage1.first.playedAtMs,
          greaterThan(historyPage2.first.playedAtMs),
        );

        final localPage = (await localRepo.getLocalTracks(
          limit: 10,
          offset: 5,
        )).valueOrNull!;
        expect(localPage.length, 10);

        final planTracks = await db.rawQuery(
          "EXPLAIN QUERY PLAN SELECT * FROM tracks WHERE source_type = 'local'",
        );
        expect(
          planTracks.any(
            (r) => (r['detail'] as String? ?? '').contains(
              'idx_tracks_source_type',
            ),
          ),
          isTrue,
        );

        final planHistory = await db.rawQuery(
          'EXPLAIN QUERY PLAN SELECT * FROM playback_history ORDER BY played_at_ms DESC LIMIT 20',
        );
        expect(
          planHistory.any(
            (r) => (r['detail'] as String? ?? '').contains(
              'idx_playback_history_played',
            ),
          ),
          isTrue,
        );
      },
    );

    testWidgets('ListeningHistoryScreen paginates with Load more button', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final env = await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final logger = AppLogger();
        final dbHelper = DatabaseHelper(
          logger: logger,
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: inMemoryDatabasePath,
        );

        final now = DateTime.now().millisecondsSinceEpoch;
        for (var i = 0; i < 55; i++) {
          final id = 'hist_${i.toString().padLeft(2, '0')}';
          await dbHelper.upsertTrack(<String, Object?>{
            'id': id,
            'source_type': 'local',
            'title': 'History Track $i',
            'artist': 'Orbitune',
            'duration_ms': 120000,
            'is_downloadable': 0,
            'created_at_ms': now + i,
            'updated_at_ms': now + i,
          });
          await dbHelper.recordTrackPlay(
            trackId: id,
            playedAtMs: now + i * 1000,
            durationPlayedMs: 60000,
            completed: true,
          );
        }
        return (prefs: prefs, dbHelper: dbHelper);
      });
      addTearDown(() async {
        await tester.runAsync(() => env!.dbHelper.close());
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(env!.prefs),
            databaseHelperProvider.overrideWithValue(env.dbHelper),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(amoled: false, useDynamicColor: false),
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ListeningHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      final loadMoreBtn = find.byKey(
        const ValueKey<String>('history_load_more_btn'),
      );
      await tester.scrollUntilVisible(loadMoreBtn, 400, scrollable: scrollable);
      expect(loadMoreBtn, findsOneWidget);

      await tester.tap(loadMoreBtn);
      await tester.pumpAndSettle();

      expect(loadMoreBtn, findsNothing);
      await tester.scrollUntilVisible(
        find.text('History Track 0'),
        400,
        scrollable: scrollable,
      );
      expect(find.text('History Track 0'), findsOneWidget);
    });
  });
}
