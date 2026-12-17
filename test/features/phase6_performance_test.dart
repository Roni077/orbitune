import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/core/utils/artwork_compressor.dart';
import 'package:orbitune/features/equalizer/data/audio_effects_backend.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_providers.dart';
import 'package:orbitune/features/library/data/library_repository.dart';
import 'package:orbitune/features/library/presentation/listening_history_screen.dart';
import 'package:orbitune/features/local_music/data/local_music_repository.dart';
import 'package:orbitune/features/local_music/data/local_music_scanner.dart';
import 'package:orbitune/features/local_music/domain/local_music_models.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/artwork_palette_provider.dart';
import 'package:orbitune/features/player/presentation/now_playing_screen.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/player/presentation/widgets/orbitune_mini_player.dart';
import 'package:orbitune/features/youtube_music/data/hive_metadata_cache.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'player/dual_audio_playback_engine_test.dart';
import 'player/orbitune_audio_handler_test.dart';

class _NoOpEffectsBackend implements AudioEffectsBackend {
  @override
  Future<void> applyConfig({
    required int audioSessionId,
    required bool enabled,
    required List<double> bandsDb,
    required int bassBoost,
    required int virtualizer,
    required double trebleDb,
    required double balance,
  }) async {}

  @override
  Future<void> attachSession(int audioSessionId) async {}

  @override
  Future<void> disposeEffects() async {}

  @override
  Future<AudioEffectsCapabilities> getCapabilities() async =>
      const AudioEffectsCapabilities(
        supportsDynamicsProcessing: false,
        supportsBalance: false,
      );
}

class _UnusedLocalScanner implements LocalMediaScanner {
  @override
  Future<Result<List<LocalAudioCandidate>>> scanMediaStore() async =>
      const Result.success(<LocalAudioCandidate>[]);

  @override
  Future<Result<List<LocalAudioCandidate>>> scanDirectory(
    String directoryPath,
  ) async => const Result.success(<LocalAudioCandidate>[]);
}

Future<Uint8List> _createSolidPngBytes(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..color = const Color(0xFF4F46E5);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    paint,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return byteData!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Phase 6 Performance, Lifecycle & Caching', () {
    test(
      'HiveMetadataCache.pruneExpired evicts only expired entries',
      () async {
        var now = DateTime(2026, 12, 16, 10, 0);
        final cache = HiveMetadataCache(logger: AppLogger(), clock: () => now);

        await cache.write('fresh', const <String, Object?>{
          'ok': true,
        }, ttl: const Duration(minutes: 30));
        await cache.write('short_lived', const <String, Object?>{
          'ok': false,
        }, ttl: const Duration(minutes: 5));

        now = now.add(const Duration(minutes: 10));
        final pruned = await cache.pruneExpired();

        expect(pruned, 1);
        expect(cache.read('fresh'), isNotNull);
        expect(cache.read('short_lived', allowStale: true), isNull);
      },
    );

    test(
      'OrbituneAudioHandler sleep timer pauses playback & releases idle buffers',
      () async {
        final logger = AppLogger();
        final dbHelper = DatabaseHelper(
          logger: logger,
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: inMemoryDatabasePath,
        );
        addTearDown(dbHelper.close);

        final tempDir = await Directory.systemTemp.createTemp('orbitune_p6_');
        addTearDown(() => tempDir.delete(recursive: true));

        final players = <FakeAudioEnginePlayer>[];
        final handler = createOrbituneAudioHandler(
          databaseHelper: dbHelper,
          logger: logger,
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.wifi,
            ],
          ),
          sessionAdapter: FakeAudioSessionAdapter(),
          cacheDirectoryProvider: () async => tempDir,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(handler.disposeHandler);

        await handler.playTracks(const <Track>[
          Track(
            id: 't1',
            sourceType: TrackSourceType.directUrl,
            title: 'Sleep Track 1',
            artist: 'Orbitune',
            durationMs: 120000,
            streamUri: 'https://example.com/t1.mp3',
          ),
          Track(
            id: 't2',
            sourceType: TrackSourceType.directUrl,
            title: 'Sleep Track 2',
            artist: 'Orbitune',
            durationMs: 120000,
            streamUri: 'https://example.com/t2.mp3',
          ),
        ]);
        expect(handler.currentSnapshot.playing, isTrue);

        // Timed sleep timer pauses automatically on expiry.
        handler.startSleepTimer(const Duration(milliseconds: 60));
        expect(handler.sleepTimerState.isActive, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 140));
        expect(handler.sleepTimerState.isActive, isFalse);
        expect(handler.currentSnapshot.playing, isFalse);

        // Backgrounding while paused releases standby player buffers.
        await handler.handleAppBackgrounded();
        expect(players[1].loadedSources, isEmpty);

        // End-of-track sleep timer pauses when track completes.
        await handler.play();
        handler.setStopAfterCurrentTrack(true);
        expect(handler.sleepTimerState.stopAfterCurrentTrack, isTrue);
        players[0].emitCompleted();
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(handler.sleepTimerState.isActive, isFalse);
        expect(handler.currentSnapshot.playing, isFalse);

        // Cancel sleep timer resets state cleanly.
        handler.startSleepTimer(const Duration(minutes: 15));
        expect(handler.sleepTimerState.isActive, isTrue);
        handler.cancelSleepTimer();
        expect(handler.sleepTimerState.isActive, isFalse);
      },
    );

    test('Persists queue across DB reopen after v1->v2 migration', () async {
      final tempDir = await Directory.systemTemp.createTemp('orbitune_reopen_');
      addTearDown(() => tempDir.delete(recursive: true));
      final dbPath = '${tempDir.path}/reopen.db';
      final audioFile = File('${tempDir.path}/offline.mp3');
      await audioFile.writeAsBytes(const <int>[0x49, 0x44, 0x33]);
      final logger = AppLogger();

      final v1 = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: dbPath,
        schemaVersion: 1,
      );
      await v1.database;
      await v1.close();

      final db1 = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: dbPath,
      );
      final h1 = createOrbituneAudioHandler(
        databaseHelper: db1,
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
      final playRes = await h1.playTracks(<Track>[
        Track(
          id: 'offline_1',
          sourceType: TrackSourceType.local,
          title: 'Offline Synthwave',
          artist: 'Orbitune',
          durationMs: 180000,
          localPath: audioFile.path,
        ),
      ]);
      expect(playRes.isSuccess, isTrue);
      await h1.handleAppBackgrounded();
      await h1.disposeHandler();
      await db1.close();

      final db2 = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: dbPath,
      );
      addTearDown(db2.close);
      final h2 = createOrbituneAudioHandler(
        databaseHelper: db2,
        logger: logger,
        connectivityService: NetworkConnectivityService(
          checkOverride: () async => const <ConnectivityResult>[],
        ),
        sessionAdapter: FakeAudioSessionAdapter(),
        cacheDirectoryProvider: () async => tempDir,
        playerFactory: (_) => FakeAudioEnginePlayer(),
      );
      addTearDown(h2.disposeHandler);

      await h2.restorePersistedQueueIfEmpty();
      expect(h2.currentSnapshot.currentTrack?.title, 'Offline Synthwave');

      final rows = await (await db2.database).query('queue_state');
      expect(rows.length, 1);
    });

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

        // Verify SQLite EXPLAIN QUERY PLAN uses created indexes.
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

    test(
      'ArtworkCompressor downscales oversized images and preserves small images',
      () async {
        final largeBytes = await _createSolidPngBytes(1024, 768);
        final compressed = await ArtworkCompressor.compressImageBytes(
          largeBytes,
          originalExtension: '.png',
          maxDimension: 512,
        );
        expect(compressed.wasCompressed, isTrue);
        expect(compressed.extension, '.png');
        final codec = await ui.instantiateImageCodec(compressed.bytes);
        final frame = await codec.getNextFrame();
        expect(frame.image.width, lessThanOrEqualTo(512));
        expect(frame.image.height, lessThanOrEqualTo(512));
        frame.image.dispose();
        codec.dispose();

        final smallBytes = await _createSolidPngBytes(128, 128);
        final untouched = await ArtworkCompressor.compressImageBytes(
          smallBytes,
          originalExtension: '.png',
          maxDimension: 512,
        );
        expect(untouched.wasCompressed, isFalse);
        expect(untouched.bytes, smallBytes);
      },
    );

    testWidgets(
      'Scoped OrbituneMiniPlayer renders localPath artwork & Sleep Timer sheet meets a11y',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final handle = tester.ensureSemantics();

        final env = await tester.runAsync(() async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final prefs = await SharedPreferences.getInstance();
          final logger = AppLogger();
          final dbHelper = DatabaseHelper(
            logger: logger,
            databaseFactory: databaseFactoryFfiNoIsolate,
            databasePath: inMemoryDatabasePath,
          );
          final tempDir = await Directory.systemTemp.createTemp(
            'orbitune_p6w_',
          );

          final coverBytes = await _createSolidPngBytes(64, 64);
          final coverFile = File('${tempDir.path}/cover.png');
          await coverFile.writeAsBytes(coverBytes, flush: true);

          final players = <FakeAudioEnginePlayer>[];
          final handler = createOrbituneAudioHandler(
            databaseHelper: dbHelper,
            logger: logger,
            connectivityService: NetworkConnectivityService(
              checkOverride: () async => <ConnectivityResult>[
                ConnectivityResult.wifi,
              ],
            ),
            sessionAdapter: FakeAudioSessionAdapter(),
            cacheDirectoryProvider: () async => tempDir,
            playerFactory: (_) {
              final p = FakeAudioEnginePlayer();
              players.add(p);
              return p;
            },
          );

          await handler.playTracks(<Track>[
            Track(
              id: 'local_1',
              sourceType: TrackSourceType.local,
              title: 'Local Artwork Track',
              artist: 'Orbitune Studio',
              durationMs: 120000,
              localPath: coverFile.path,
            ),
          ]);

          return (
            prefs: prefs,
            dbHelper: dbHelper,
            tempDir: tempDir,
            coverPath: coverFile.path,
            handler: handler,
            players: players,
          );
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await env!.handler.disposeHandler();
            await env.dbHelper.close();
            if (await env.tempDir.exists()) {
              await env.tempDir.delete(recursive: true);
            }
          });
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env!.prefs),
              databaseHelperProvider.overrideWithValue(env.dbHelper),
              audioHandlerProvider.overrideWithValue(env.handler),
              audioEffectsBackendProvider.overrideWithValue(
                _NoOpEffectsBackend(),
              ),
              artworkPaletteProvider.overrideWith(
                (Ref ref, ({String? path, String? url}) _) async =>
                    ArtworkGradientColors.fallback,
              ),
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
              home: const Scaffold(
                body: NowPlayingScreen(),
                bottomNavigationBar: OrbituneMiniPlayer(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // OrbituneMiniPlayer passes localPath to ArtworkImage.
        final miniArtwork = tester.widget<ArtworkImage>(
          find
              .descendant(
                of: find.byKey(const ValueKey<String>('mini_player_container')),
                matching: find.byType(ArtworkImage),
              )
              .first,
        );
        expect(miniArtwork.localPath, env.coverPath);

        // Sleep Timer sheet interaction + accessibility check.
        final sleepBtn = find.byKey(
          const ValueKey<String>('now_playing_sleep_timer_btn'),
        );
        await tester.ensureVisible(sleepBtn);
        await tester.tap(sleepBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('sleep_timer_15m')));
        await tester.pumpAndSettle();
        expect(env.handler.sleepTimerState.isActive, isTrue);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
        env.handler.cancelSleepTimer();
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
