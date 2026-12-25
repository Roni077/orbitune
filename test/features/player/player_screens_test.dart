import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/features/equalizer/data/audio_effects_backend.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_providers.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/artwork_palette_provider.dart';
import 'package:orbitune/features/player/presentation/now_playing_screen.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/player/presentation/widgets/orbitune_mini_player.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dual_audio_playback_engine_test.dart';
import 'orbitune_audio_handler_test.dart';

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

class _StubOfflineYtmRepo implements YouTubeMusicRepository {
  @override
  Future<Result<void>> clearMetadataCache() async => const Result.success(null);
  @override
  Future<Result<YtmAlbumDetails>> getAlbum(String albumId) async =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));
  @override
  Future<Result<YtmArtistDetails>> getArtist(String artistId) async =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));
  @override
  Future<Result<List<YtmDiscoveryItem>>> getCategoryPlaylists(
    YtmCategoryTile category,
  ) async => const Result.success(<YtmDiscoveryItem>[]);
  @override
  Future<Result<CachedResponse<YtmChartsData>>> getCharts({
    bool forceRefresh = false,
  }) async => const Result.success(
    CachedResponse<YtmChartsData>(data: YtmChartsData()),
  );
  @override
  Future<Result<CachedResponse<YtmExploreData>>> getExploreData({
    bool forceRefresh = false,
  }) async => const Result.success(
    CachedResponse<YtmExploreData>(
      data: YtmExploreData(charts: YtmChartsData()),
    ),
  );
  @override
  Future<Result<CachedResponse<List<YtmHomeSection>>>> getHomeSections({
    bool forceRefresh = false,
  }) async => const Result.success(
    CachedResponse<List<YtmHomeSection>>(data: <YtmHomeSection>[]),
  );
  @override
  Future<Result<String?>> getLyricsText(String videoId) async =>
      const Result.success(null);
  @override
  Future<Result<YtmPlaylistDetails>> getPlaylist(String playlistId) async =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));
  @override
  Future<Result<List<YtmDiscoveryItem>>> getRelatedSongs(
    String videoId,
  ) async => const Result.success(<YtmDiscoveryItem>[]);
  @override
  Future<Result<List<String>>> getSearchSuggestions(String query) async =>
      const Result.success(<String>[]);
  @override
  Future<Result<YtmSongDetails>> getSong(String videoId) async =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));
  @override
  Future<Result<YtmPlayableStream>> resolvePlayableStream(
    String videoId, {
    required AudioQualityPreference quality,
    bool forceRefresh = false,
    String? preferredMimeType,
    AudioCodec? preferredCodec,
    bool preserveCodec = false,
    bool excludeFailedClients = false,
    bool Function()? isCancelled,
  }) async => const Result.failure(NetworkFailure('Offline', isOffline: true));
  @override
  Result<YtmUrlTarget> resolveUrl(Uri url) =>
      const Result.failure(ValidationFailure('Unsupported'));
  @override
  Future<Result<YtmSearchResults>> search(
    String query, {
    YtmSearchFilter filter = YtmSearchFilter.all,
    YtmSearchScope scope = YtmSearchScope.keyword,
  }) async => Result.success(YtmSearchResults(query: query));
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

    testWidgets(
      'NowPlayingScreen >= 1024dp toggles Queue/Lyrics pane and shows live ICY metadata',
      (WidgetTester tester) async {
        final env = (await tester.runAsync(
          () => createTestEnv(seedTracks: false),
        ))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.binding.setSurfaceSize(const Size(1100, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const radioTrack = Track(
          id: 'radio_live_1',
          sourceType: TrackSourceType.radio,
          title: 'Orbit FM',
          artist: 'Chill',
          streamUri: 'https://live.example.org/stream.mp3',
          isLiveStream: true,
        );

        await tester.runAsync(() async {
          await env.handler.playTracks(<Track>[radioTrack], autoPlay: false);
          await env.dbHelper.database.then(
            (db) => db.insert('lyrics_cache', <String, Object?>{
              'track_key': radioTrack.id,
              'synced_lrc': null,
              'plain_lyrics': 'Live broadcast notes line',
              'source': 'imported',
              'offset_ms': 0,
              'updated_at_ms': 1000,
            }),
          );
        });

        env.players.first.emitIcyTitle('Artist X - Midnight Signal');

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(env.prefs),
                databaseHelperProvider.overrideWithValue(env.dbHelper),
                audioHandlerProvider.overrideWithValue(env.handler),
                audioEffectsBackendProvider.overrideWithValue(
                  _NoOpEffectsBackend(),
                ),
                youtubeMusicRepositoryProvider.overrideWithValue(
                  _StubOfflineYtmRepo(),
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
                home: const NowPlayingScreen(),
              ),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Artist X - Midnight Signal'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('now_playing_pane_toggle')),
          findsOneWidget,
        );

        await tester.tap(find.text('Lyrics'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Live broadcast notes line'), findsOneWidget);
      },
    );

    testWidgets(
      'Scoped OrbituneMiniPlayer renders localPath artwork & Sleep Timer sheet meets a11y',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final handle = tester.ensureSemantics();

        final env = (await tester.runAsync(() async {
          final created = await createTestEnv(seedTracks: false);
          final tempDir = await Directory.systemTemp.createTemp(
            'orbitune_p6w_',
          );
          final coverBytes = await _createSolidPngBytes(64, 64);
          final coverFile = File('${tempDir.path}/cover.png');
          await coverFile.writeAsBytes(coverBytes, flush: true);

          await created.handler.playTracks(<Track>[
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
            prefs: created.prefs,
            dbHelper: created.dbHelper,
            handler: created.handler,
            tempDir: tempDir,
            coverPath: coverFile.path,
          );
        }))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
            if (await env.tempDir.exists()) {
              await env.tempDir.delete(recursive: true);
            }
          });
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(env.prefs),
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

        final miniArtwork = tester.widget<ArtworkImage>(
          find
              .descendant(
                of: find.byKey(const ValueKey<String>('mini_player_container')),
                matching: find.byType(ArtworkImage),
              )
              .first,
        );
        expect(miniArtwork.localPath, env.coverPath);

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
  });
}
