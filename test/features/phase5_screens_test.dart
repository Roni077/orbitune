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
import 'package:orbitune/features/equalizer/data/audio_effects_backend.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_providers.dart';
import 'package:orbitune/features/equalizer/presentation/equalizer_screen.dart';
import 'package:orbitune/features/lyrics/presentation/lyrics_screen.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/now_playing_screen.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/radio/domain/radio_models.dart';
import 'package:orbitune/features/radio/presentation/internet_radio_screen.dart';
import 'package:orbitune/features/radio/presentation/radio_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'player/dual_audio_playback_engine_test.dart';
import 'player/orbitune_audio_handler_test.dart';

class _TestEnv {
  _TestEnv({
    required this.prefs,
    required this.dbHelper,
    required this.handler,
    required this.players,
    required this.effectsBackend,
  });

  final SharedPreferences prefs;
  final DatabaseHelper dbHelper;
  final OrbituneAudioHandler handler;
  final List<FakeAudioEnginePlayer> players;
  final _FakeEffectsBackend effectsBackend;

  Future<void> dispose() async {
    await handler.disposeHandler();
    await dbHelper.close();
  }
}

class _FakeEffectsBackend implements AudioEffectsBackend {
  int applyCallCount = 0;
  bool? lastEnabled;

  @override
  Future<void> applyConfig({
    required int audioSessionId,
    required bool enabled,
    required List<double> bandsDb,
    required int bassBoost,
    required int virtualizer,
    required double trebleDb,
    required double balance,
  }) async {
    applyCallCount++;
    lastEnabled = enabled;
  }

  @override
  Future<void> attachSession(int audioSessionId) async {}

  @override
  Future<void> disposeEffects() async {}

  @override
  Future<AudioEffectsCapabilities> getCapabilities() async =>
      const AudioEffectsCapabilities(
        supportsDynamicsProcessing: true,
        supportsBalance: true,
      );
}

class _StubYtmRepo implements YouTubeMusicRepository {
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

Future<_TestEnv> _createTestEnv() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  final logger = AppLogger();
  final dbHelper = DatabaseHelper(
    logger: logger,
    databaseFactory: databaseFactoryFfiNoIsolate,
    databasePath: inMemoryDatabasePath,
  );
  final players = <FakeAudioEnginePlayer>[];
  final connectivity = NetworkConnectivityService(
    checkOverride: () async => <ConnectivityResult>[ConnectivityResult.none],
  );
  final handler = createOrbituneAudioHandler(
    databaseHelper: dbHelper,
    logger: logger,
    connectivityService: connectivity,
    playerFactory: (_) {
      final p = FakeAudioEnginePlayer();
      players.add(p);
      return p;
    },
    sessionAdapter: FakeAudioSessionAdapter(),
  );
  return _TestEnv(
    prefs: prefs,
    dbHelper: dbHelper,
    handler: handler,
    players: players,
    effectsBackend: _FakeEffectsBackend(),
  );
}

Widget _wrapWithApp(_TestEnv env, Widget home) {
  return MediaQuery(
    data: const MediaQueryData(
      disableAnimations: true,
      textScaler: TextScaler.linear(1.4),
    ),
    child: ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(env.prefs),
        databaseHelperProvider.overrideWithValue(env.dbHelper),
        audioHandlerProvider.overrideWithValue(env.handler),
        audioEffectsBackendProvider.overrideWithValue(env.effectsBackend),
        networkConnectivityServiceProvider.overrideWithValue(
          NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.none,
            ],
          ),
        ),
        youtubeMusicRepositoryProvider.overrideWithValue(_StubYtmRepo()),
        settingsProvider.overrideWith(
          () => _FixedSettingsNotifier(
            const AppSettings(
              onboardingCompleted: true,
              lyricsBackgroundMode: LyricsBackgroundMode.amoledBlack,
            ),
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
        home: home,
      ),
    ),
  );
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

  group('Phase 5 Screens & Accessibility', () {
    testWidgets(
      'LyricsScreen imports LRC, adjusts sync offset, and passes accessibility guidelines',
      (WidgetTester tester) async {
        final env = await tester.runAsync(_createTestEnv);
        addTearDown(() => tester.runAsync(env!.dispose));

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final handle = tester.ensureSemantics();

        const track = Track(
          id: 'lyr_1',
          sourceType: TrackSourceType.directUrl,
          title: 'Starlight',
          artist: 'Orbitune',
          durationMs: 120000,
          streamUri: 'https://example.org/starlight.mp3',
        );

        await tester.runAsync(
          () => env!.handler.playTracks(<Track>[track], autoPlay: false),
        );

        await tester.pumpWidget(
          _wrapWithApp(
            env!,
            LyricsScreen(
              onImportLyrics: () async =>
                  '[00:02.00]First synced line\n[00:08.00]Second synced line',
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('lyrics_screen')),
          findsOneWidget,
        );

        // Tap Import .lrc button
        await tester.tap(
          find.byKey(const ValueKey<String>('lyrics_import_btn')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('lyrics_synced_view')),
          findsOneWidget,
        );

        // Adjust offset +100ms
        await tester.tap(
          find.byKey(const ValueKey<String>('lyrics_offset_plus_100')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sync 100 ms'), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );

    testWidgets(
      'EqualizerScreen toggles DSP, switches presets, saves custom profile, and passes accessibility',
      (WidgetTester tester) async {
        final env = await tester.runAsync(_createTestEnv);
        addTearDown(() => tester.runAsync(env!.dispose));

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final handle = tester.ensureSemantics();

        const track = Track(
          id: 'eq_1',
          sourceType: TrackSourceType.local,
          title: 'Mastered Track',
          artist: 'Artist',
          replayGainDb: -3.2,
          localPath: '/music/mastered.flac',
        );
        await tester.runAsync(
          () => env!.handler.playTracks(<Track>[track], autoPlay: false),
        );
        env!.players.first.emitSessionId(77);

        await tester.pumpWidget(_wrapWithApp(env, const EqualizerScreen()));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('equalizer_screen')),
          findsOneWidget,
        );

        // All 10 frequency bands (31Hz - 16kHz) are rendered simultaneously.
        for (var i = 0; i < 10; i++) {
          expect(
            find.byKey(ValueKey<String>('eq_band_slider_$i')),
            findsOneWidget,
          );
        }

        // Enable Equalizer switch
        await tester.tap(
          find.byKey(const ValueKey<String>('equalizer_enable_switch')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pumpAndSettle();
        expect(env.effectsBackend.lastEnabled, isTrue);

        // Select Bass Boost preset
        await tester.tap(
          find.byKey(const ValueKey<String>('eq_profile_preset_bass_boost')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pumpAndSettle();

        // Save custom profile
        await tester.tap(
          find.byKey(const ValueKey<String>('equalizer_save_profile_btn')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey<String>('eq_save_profile_name_field')),
          'StudioWarm',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('eq_save_profile_confirm_btn')),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();
        expect(find.text('StudioWarm'), findsWidgets);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );

    testWidgets(
      'InternetRadioScreen adds station, filters favorites, and passes accessibility guidelines',
      (WidgetTester tester) async {
        final env = await tester.runAsync(_createTestEnv);
        addTearDown(() => tester.runAsync(env!.dispose));

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          _wrapWithApp(env!, const InternetRadioScreen()),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('internet_radio_screen')),
          findsOneWidget,
        );
        expect(find.text('No radio stations yet'), findsOneWidget);

        // Add a station via FAB dialog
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

        // Toggle favorite on the saved station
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

        // Filter by Favorites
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

    testWidgets(
      'NowPlayingScreen >= 1024dp toggles Queue/Lyrics pane and shows live ICY metadata',
      (WidgetTester tester) async {
        final env = await tester.runAsync(_createTestEnv);
        addTearDown(() => tester.runAsync(env!.dispose));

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
          await env!.handler.playTracks(<Track>[radioTrack], autoPlay: false);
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

        env!.players.first.emitIcyTitle('Artist X - Midnight Signal');

        await tester.pumpWidget(_wrapWithApp(env, const NowPlayingScreen()));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Artist X - Midnight Signal'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('now_playing_pane_toggle')),
          findsOneWidget,
        );

        // Switch right pane to Lyrics
        await tester.tap(find.text('Lyrics'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Live broadcast notes line'), findsOneWidget);
      },
    );
  });
}
