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
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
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

class _FixedSettingsNotifier extends SettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('Detail Screens (Song #7, Artist #8, Album #9, Playlist #10)', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('orbitune_details_ui_');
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
        playerFactory: (_) => FakeAudioEnginePlayer(),
      );
      final playlistRepo = PlaylistRepository(
        databaseHelper: dbHelper,
        logger: logger,
        supportDirectoryProvider: () async => tempDir,
      );
      final ytmRepo = _MockYouTubeMusicRepository();

      when(() => ytmRepo.getSong('yt_song_01')).thenAnswer(
        (_) async => const Result.success(
          YtmSongDetails(
            track: Track(
              id: 'yt_song_01',
              sourceType: TrackSourceType.youtubeMusic,
              externalId: 'yt_song_01',
              title: 'Midnight Horizon',
              artist: 'Solaris',
              artistId: 'UC_SOLARIS',
              album: 'Orbit EP',
              albumId: 'MPREb_SOLARIS',
              durationMs: 210000,
              isDownloadable: false,
            ),
            description: 'Atmospheric electronic track.',
            relatedSongs: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'yt_rel_1',
                kind: YtmItemKind.song,
                title: 'Deep Orbit',
                subtitle: 'Solaris',
                durationMs: 198000,
              ),
            ],
          ),
        ),
      );

      when(() => ytmRepo.getArtist('UC_SOLARIS')).thenAnswer(
        (_) async => const Result.success(
          YtmArtistDetails(
            id: 'UC_SOLARIS',
            name: 'Solaris',
            description: 'Electronic music producer.',
            topSongs: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'yt_song_01',
                kind: YtmItemKind.song,
                title: 'Midnight Horizon',
                subtitle: 'Solaris',
                durationMs: 210000,
              ),
            ],
            albums: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'MPREb_SOLARIS',
                kind: YtmItemKind.album,
                title: 'Orbit EP',
                subtitle: 'Solaris',
                year: 2026,
              ),
            ],
          ),
        ),
      );

      when(() => ytmRepo.getAlbum('MPREb_SOLARIS')).thenAnswer(
        (_) async => const Result.success(
          YtmAlbumDetails(
            id: 'MPREb_SOLARIS',
            playlistId: 'OLAK5uy_123',
            title: 'Orbit EP',
            artistName: 'Solaris',
            artistId: 'UC_SOLARIS',
            year: 2026,
            tracks: <YtmDiscoveryItem>[
              YtmDiscoveryItem(
                id: 'yt_song_01',
                kind: YtmItemKind.song,
                title: 'Midnight Horizon',
                subtitle: 'Solaris',
                durationMs: 210000,
              ),
            ],
          ),
        ),
      );

      when(() => ytmRepo.getPlaylist('PL_TEST_1')).thenAnswer(
        (_) async => const Result.success(
          YtmPlaylistDetails(
            id: 'PL_TEST_1',
            title: 'Night Drive Mix',
            authorName: 'Orbitune Curated',
            trackCount: 1,
            tracks: <Track>[
              Track(
                id: 'yt_song_01',
                sourceType: TrackSourceType.youtubeMusic,
                title: 'Midnight Horizon',
                artist: 'Solaris',
                durationMs: 210000,
                isDownloadable: false,
              ),
            ],
          ),
        ),
      );

      return (
        prefs: prefs,
        dbHelper: dbHelper,
        handler: handler,
        playlistRepo: playlistRepo,
        ytmRepo: ytmRepo,
      );
    }

    Widget buildApp({
      required ({
        SharedPreferences prefs,
        DatabaseHelper dbHelper,
        OrbituneAudioHandler handler,
        PlaylistRepository playlistRepo,
        _MockYouTubeMusicRepository ytmRepo,
      })
      env,
      required String initialLocation,
      required String keySuffix,
    }) {
      return ProviderScope(
        key: ValueKey<String>('scope_$keySuffix'),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(env.prefs),
          databaseHelperProvider.overrideWithValue(env.dbHelper),
          audioHandlerProvider.overrideWithValue(env.handler),
          playlistRepositoryProvider.overrideWithValue(env.playlistRepo),
          youtubeMusicRepositoryProvider.overrideWithValue(env.ytmRepo),
          settingsProvider.overrideWith(
            () => _FixedSettingsNotifier(
              const AppSettings(onboardingCompleted: true),
            ),
          ),
        ],
        child: OrbituneApp(
          key: ValueKey<String>('app_$keySuffix'),
          initialLocation: initialLocation,
        ),
      );
    }

    testWidgets(
      'Song (#7), Artist (#8), Album (#9) & remote Playlist (#10) render metadata, Orbitune branding, and controls',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(420, 880));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = (await tester.runAsync(createEnv))!;
        addTearDown(() async {
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        // Song Details (#7)
        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.songDetails('yt_song_01'),
            keySuffix: 'song',
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Deep Orbit').evaluate().isNotEmpty) break;
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('song_details_screen')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('song_details_download_disabled_card'),
          ),
          findsOneWidget,
        );
        expect(find.text('Deep Orbit'), findsOneWidget);

        // Artist Details (#8)
        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.artistDetails('UC_SOLARIS'),
            keySuffix: 'artist',
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Orbit EP').evaluate().isNotEmpty) break;
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('artist_details_screen')),
          findsOneWidget,
        );
        expect(find.text('Solaris'), findsWidgets);
        expect(find.text('Orbit EP'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('artist_follow_btn')),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Following').evaluate().isNotEmpty) break;
        }
        await tester.pumpAndSettle();
        expect(find.text('Following'), findsOneWidget);

        // Album Details (#9)
        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.albumDetails('MPREb_SOLARIS'),
            keySuffix: 'album',
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Orbit EP').evaluate().isNotEmpty) break;
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('album_details_screen')),
          findsOneWidget,
        );
        expect(find.text('Orbit EP'), findsOneWidget);

        // Playlist Details (#10)
        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.playlistDetails('PL_TEST_1'),
            keySuffix: 'playlist',
          ),
        );
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Night Drive Mix').evaluate().isNotEmpty) break;
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('playlist_details_screen')),
          findsOneWidget,
        );
        expect(find.text('Night Drive Mix'), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      },
    );

    testWidgets(
      'Local Playlist Details (#10) supports offline-only track filtering',
      (WidgetTester tester) async {
        late final ({
          SharedPreferences prefs,
          DatabaseHelper dbHelper,
          OrbituneAudioHandler handler,
          PlaylistRepository playlistRepo,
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
          await tester.runAsync(() async {
            await env.handler.disposeHandler();
            await env.dbHelper.close();
          });
        });

        await tester.pumpWidget(
          buildApp(
            env: env,
            initialLocation: AppRoutes.playlistDetails(playlistId),
            keySuffix: 'local_playlist',
          ),
        );
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          if (find.text('Cloud Track').evaluate().isNotEmpty) break;
        }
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
