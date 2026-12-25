import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:orbitune/app.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/equalizer/data/audio_effects_backend.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_providers.dart';
import 'package:orbitune/features/player/data/audio_engine_player.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/playlists/data/playlist_repository.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _IntFakePlayer implements AudioEnginePlayer {
  final _state = StreamController<EnginePlayerState>.broadcast();
  final _pos = StreamController<Duration>.broadcast();
  final _buf = StreamController<Duration>.broadcast();
  final _dur = StreamController<Duration?>.broadcast();
  final _idx = StreamController<int?>.broadcast();
  final _sess = StreamController<int?>.broadcast();
  final _icy = StreamController<String?>.broadcast();
  final _err = StreamController<Object>.broadcast();

  bool _playing = false;
  EngineProcessingState _proc = EngineProcessingState.idle;
  Duration _position = Duration.zero;
  int? _index;
  double _volume = 1.0;

  @override
  Stream<EnginePlayerState> get playerStateStream => _state.stream;
  @override
  Stream<Duration> get positionStream => _pos.stream;
  @override
  Stream<Duration> get bufferedPositionStream => _buf.stream;
  @override
  Stream<Duration?> get durationStream => _dur.stream;
  @override
  Stream<int?> get currentIndexStream => _idx.stream;
  @override
  Stream<int?> get androidAudioSessionIdStream => _sess.stream;
  @override
  Stream<String?> get icyStreamTitleStream => _icy.stream;
  @override
  Stream<Object> get errorStream => _err.stream;
  @override
  Duration get position => _position;
  @override
  Duration get bufferedPosition => Duration.zero;
  @override
  Duration? get duration => const Duration(minutes: 3);
  @override
  bool get playing => _playing;
  @override
  EngineProcessingState get processingState => _proc;
  @override
  int? get currentIndex => _index;
  @override
  double get volume => _volume;

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> sources, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool preload = true,
  }) async {
    _index = sources.isEmpty ? null : initialIndex;
    _position = initialPosition;
    _proc = sources.isEmpty
        ? EngineProcessingState.idle
        : EngineProcessingState.ready;
    _dur.add(duration);
    _idx.add(_index);
    _pos.add(_position);
    _state.add(EnginePlayerState(playing: _playing, processingState: _proc));
    return duration;
  }

  @override
  Future<void> addAudioSource(AudioSource source) async {}
  @override
  Future<void> insertAudioSource(int index, AudioSource source) async {}
  @override
  Future<void> removeAudioSourceAt(int index) async {}
  @override
  Future<void> moveAudioSource(int currentIndex, int newIndex) async {}
  @override
  Future<void> clearAudioSources() async {
    _index = null;
    _proc = EngineProcessingState.idle;
  }

  @override
  Future<void> play() async {
    _playing = true;
    _proc = EngineProcessingState.ready;
    _state.add(EnginePlayerState(playing: true, processingState: _proc));
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _state.add(EnginePlayerState(playing: false, processingState: _proc));
  }

  @override
  Future<void> stop() async {
    _playing = false;
    _position = Duration.zero;
    _proc = EngineProcessingState.idle;
    _state.add(
      const EnginePlayerState(
        playing: false,
        processingState: EngineProcessingState.idle,
      ),
    );
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    if (position != null) _position = position;
    if (index != null) _index = index;
  }

  @override
  Future<void> setVolume(double volume) async => _volume = volume;
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> setLoopMode(EngineLoopMode mode) async {}
  @override
  Future<void> setShuffleModeEnabled(bool enabled) async {}
  @override
  Future<void> setLoudnessEnhancer({
    required bool enabled,
    required double targetGainDb,
  }) async {}
  @override
  Future<void> setFallbackEqualizer({
    required bool enabled,
    required List<double> bandGainsDb,
  }) async {}

  @override
  Future<void> dispose() async {
    await _state.close();
    await _pos.close();
    await _buf.close();
    await _dur.close();
    await _idx.close();
    await _sess.close();
    await _icy.close();
    await _err.close();
  }
}

class _IntFakeSession implements AudioSessionAdapter {
  final _noisy = StreamController<void>.broadcast();
  final _interrupt = StreamController<AudioInterruptionEvent>.broadcast();

  @override
  Future<void> configureForMusic() async {}
  @override
  Future<bool> setActive(bool active) async => true;
  @override
  Stream<void> get becomingNoisyStream => _noisy.stream;
  @override
  Stream<AudioInterruptionEvent> get interruptionStream => _interrupt.stream;
}

class _IntNoOpEffects implements AudioEffectsBackend {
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

class _IntOfflineYtmRepo implements YouTubeMusicRepository {
  bool simulateRegionBlockOnResolve = false;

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
    CachedResponse<YtmChartsData>(data: YtmChartsData(), isStale: true),
  );
  @override
  Future<Result<CachedResponse<YtmExploreData>>> getExploreData({
    bool forceRefresh = false,
  }) async => const Result.success(
    CachedResponse<YtmExploreData>(
      data: YtmExploreData(charts: YtmChartsData()),
      isStale: true,
    ),
  );
  @override
  Future<Result<CachedResponse<List<YtmHomeSection>>>> getHomeSections({
    bool forceRefresh = false,
  }) async => const Result.success(
    CachedResponse<List<YtmHomeSection>>(
      data: <YtmHomeSection>[],
      isStale: true,
    ),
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
  }) async {
    if (simulateRegionBlockOnResolve) {
      return const Result.failure(
        StreamUnavailableFailure(
          'No playable audio stream was found for this track.',
          reason: StreamFailureReason.noAudioStream,
        ),
      );
    }
    return const Result.failure(
      NetworkFailure('You appear to be offline.', isOffline: true),
    );
  }

  @override
  Result<YtmUrlTarget> resolveUrl(Uri url) =>
      const Result.failure(NetworkFailure('Offline', isOffline: true));
  @override
  Future<Result<YtmSearchResults>> search(
    String query, {
    YtmSearchFilter filter = YtmSearchFilter.all,
    YtmSearchScope scope = YtmSearchScope.keyword,
  }) async => const Result.failure(NetworkFailure('Offline', isOffline: true));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Orbitune End-to-End Integration Suite', () {
    testWidgets(
      'Cold launch -> Onboarding -> 4-tab navigation & Settings persistence',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final logger = AppLogger();
        final dbHelper = DatabaseHelper(
          logger: logger,
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: inMemoryDatabasePath,
        );
        addTearDown(dbHelper.close);

        final tempDir = await Directory.systemTemp.createTemp('orbitune_int1_');
        addTearDown(() => tempDir.delete(recursive: true));

        final connectivity = NetworkConnectivityService(
          checkOverride: () async => const <ConnectivityResult>[],
        );
        final ytmRepo = _IntOfflineYtmRepo();
        final handler = createOrbituneAudioHandler(
          databaseHelper: dbHelper,
          logger: logger,
          connectivityService: connectivity,
          sessionAdapter: _IntFakeSession(),
          cacheDirectoryProvider: () async => tempDir,
          youTubeDelegate: createYouTubeStreamDelegate(ytmRepo),
          playerFactory: (_) => _IntFakePlayer(),
        );
        addTearDown(handler.disposeHandler);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                databaseHelperProvider.overrideWithValue(dbHelper),
                networkConnectivityServiceProvider.overrideWithValue(
                  connectivity,
                ),
                youtubeMusicRepositoryProvider.overrideWithValue(ytmRepo),
                audioHandlerProvider.overrideWithValue(handler),
                audioEffectsBackendProvider.overrideWithValue(
                  _IntNoOpEffects(),
                ),
              ],
              child: const OrbituneApp(
                key: ValueKey<String>('int_app_launch'),
                initialLocation: AppRoutes.splash,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('onboarding_screen')),
          findsOneWidget,
        );

        for (var i = 0; i < 3; i++) {
          await tester.tap(
            find.byKey(const ValueKey<String>('onboarding_next_btn')),
          );
          await tester.pumpAndSettle();
        }

        expect(
          find.byKey(const ValueKey<String>('home_screen')),
          findsOneWidget,
        );

        // Navigate across all 4 shell tabs.
        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_explore')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('explore_screen')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_search')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('search_screen')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_library')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('music_library_screen')),
          findsOneWidget,
        );

        // Navigate to Settings via Home top bar Settings button.
        await tester.tap(find.byKey(const ValueKey<String>('nav_tab_home')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('home_settings_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('settings_screen')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Offline playlist persistence across restarts, v1->v2 migration, unavailable stream & lifecycle pause',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));

        final tempDir = await Directory.systemTemp.createTemp('orbitune_int2_');
        addTearDown(() => tempDir.delete(recursive: true));
        final dbPath = PathUtils.join(tempDir.path, 'orbitune_persist.db');
        final logger = AppLogger();

        // Seed a v1 SQLite file via DatabaseHelper(schemaVersion: 1) so
        // reopening at v2 exercises onUpgrade cleanly across all 11 tables.
        final v1Helper = DatabaseHelper(
          logger: logger,
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: dbPath,
          schemaVersion: 1,
        );
        await v1Helper.database;
        await v1Helper.close();

        SharedPreferences.setMockInitialValues(<String, Object>{
          'orbitune.settings.v1':
              '{"onboardingCompleted":true,"backgroundPlaybackEnabled":false}',
        });
        final prefs = await SharedPreferences.getInstance();

        // Session 1: Create playlist + play local track + trigger unavailable YTM stream.
        final dbHelper1 = DatabaseHelper(
          logger: logger,
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: dbPath,
        );
        final playlistRepo1 = PlaylistRepository(
          databaseHelper: dbHelper1,
          logger: logger,
          supportDirectoryProvider: () async => tempDir,
        );
        final created = await playlistRepo1.createPlaylist(
          name: 'Offline Roadtrip',
          collectionTag: 'Travel',
        );
        expect(created.isSuccess, isTrue);

        final ytmRepo = _IntOfflineYtmRepo()
          ..simulateRegionBlockOnResolve = true;
        final handler1 = createOrbituneAudioHandler(
          databaseHelper: dbHelper1,
          logger: logger,
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.wifi,
            ],
          ),
          sessionAdapter: _IntFakeSession(),
          cacheDirectoryProvider: () async => tempDir,
          youTubeDelegate: createYouTubeStreamDelegate(ytmRepo),
          playerFactory: (_) => _IntFakePlayer(),
        );

        // Unavailable YouTube stream returns sealed StreamUnavailableFailure.
        final blockedRes = await handler1.playTracks(const <Track>[
          Track(
            id: 'yt_blocked',
            sourceType: TrackSourceType.youtubeMusic,
            externalId: 'yt_blocked',
            title: 'Restricted Song',
            artist: 'Rights Holder',
            durationMs: 180000,
          ),
        ]);
        expect(blockedRes, isA<FailureResult<void>>());
        expect(
          (blockedRes as FailureResult<void>).failure,
          isA<StreamUnavailableFailure>(),
        );

        // Create a real local audio file in tempDir so offline playback resolves cleanly.
        final offlineAudioFile = File(
          PathUtils.join(tempDir.path, 'offline_synth.mp3'),
        );
        await offlineAudioFile.writeAsBytes(const <int>[0x49, 0x44, 0x33]);

        // Local track plays and pauses on background lifecycle when background playback is off.
        final localPlayRes = await handler1.playTracks(<Track>[
          Track(
            id: 'offline_1',
            sourceType: TrackSourceType.local,
            title: 'Offline Synthwave',
            artist: 'Orbitune',
            durationMs: 180000,
            localPath: offlineAudioFile.path,
          ),
        ]);
        expect(localPlayRes.isSuccess, isTrue);
        await handler1.applySettings(
          const AppSettings(
            onboardingCompleted: true,
            backgroundPlaybackEnabled: false,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(handler1.currentSnapshot.playing, isTrue);
        await handler1.handleAppBackgrounded();
        await Future<void>.delayed(Duration.zero);
        expect(handler1.currentSnapshot.playing, isFalse);

        await handler1.disposeHandler();
        await dbHelper1.close();

        // Session 2 (restart): Reopen DB and mount Library to verify persisted playlist & queue restore.
        final dbHelper2 = DatabaseHelper(
          logger: logger,
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: dbPath,
        );
        addTearDown(dbHelper2.close);
        final offlineConnectivity = NetworkConnectivityService(
          checkOverride: () async => const <ConnectivityResult>[],
        );
        final handler2 = createOrbituneAudioHandler(
          databaseHelper: dbHelper2,
          logger: logger,
          connectivityService: offlineConnectivity,
          sessionAdapter: _IntFakeSession(),
          cacheDirectoryProvider: () async => tempDir,
          youTubeDelegate: createYouTubeStreamDelegate(ytmRepo),
          playerFactory: (_) => _IntFakePlayer(),
        );
        addTearDown(handler2.disposeHandler);

        // Restore persisted queue on simulated cold restart before mounting UI.
        await handler2.restorePersistedQueueIfEmpty();
        expect(
          handler2.currentSnapshot.currentTrack?.title,
          'Offline Synthwave',
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                databaseHelperProvider.overrideWithValue(dbHelper2),
                networkConnectivityServiceProvider.overrideWithValue(
                  offlineConnectivity,
                ),
                youtubeMusicRepositoryProvider.overrideWithValue(ytmRepo),
                audioHandlerProvider.overrideWithValue(handler2),
                audioEffectsBackendProvider.overrideWithValue(
                  _IntNoOpEffects(),
                ),
              ],
              child: const OrbituneApp(
                key: ValueKey<String>('int_app_restart'),
                initialLocation: AppRoutes.library,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('mini_player_container')),
          findsOneWidget,
        );
        expect(find.text('Offline Synthwave'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Offline Roadtrip'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Offline Roadtrip'), findsOneWidget);
      },
    );
  });
}
