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
import 'package:orbitune/features/lyrics/presentation/lyrics_screen.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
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

class _FixedSettingsNotifier extends SettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Lyrics Screen (#18)', () {
    testWidgets(
      'imports LRC, adjusts sync offset, and passes accessibility guidelines',
      (WidgetTester tester) async {
        final env = await tester.runAsync(() async {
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
              ConnectivityResult.none,
            ],
          );
          final handler = createOrbituneAudioHandler(
            databaseHelper: dbHelper,
            logger: logger,
            connectivityService: connectivity,
            playerFactory: (_) => FakeAudioEnginePlayer(),
            sessionAdapter: FakeAudioSessionAdapter(),
          );
          return (
            prefs: prefs,
            dbHelper: dbHelper,
            handler: handler,
            connectivity: connectivity,
          );
        });
        addTearDown(() async {
          await tester.runAsync(() async {
            await env!.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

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
          MediaQuery(
            data: const MediaQueryData(
              disableAnimations: true,
              textScaler: TextScaler.linear(1.4),
            ),
            child: ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(env!.prefs),
                databaseHelperProvider.overrideWithValue(env.dbHelper),
                audioHandlerProvider.overrideWithValue(env.handler),
                networkConnectivityServiceProvider.overrideWithValue(
                  env.connectivity,
                ),
                youtubeMusicRepositoryProvider.overrideWithValue(
                  _StubYtmRepo(),
                ),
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
                home: LyricsScreen(
                  onImportLyrics: () async =>
                      '[00:02.00]First synced line\n[00:08.00]Second synced line',
                ),
              ),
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
  });
}
