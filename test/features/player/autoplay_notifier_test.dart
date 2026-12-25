import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dual_audio_playback_engine_test.dart';
import 'orbitune_audio_handler_test.dart';

class _MockYtmRepository extends Mock implements YouTubeMusicRepository {}

class _FixedSettingsNotifier extends SettingsNotifier {
  _FixedSettingsNotifier(this._initial);

  final AppSettings _initial;

  @override
  AppSettings build() => _initial;
}

YtmDiscoveryItem _song(String id, {int durationMs = 180000}) =>
    YtmDiscoveryItem(
      id: id,
      kind: YtmItemKind.song,
      title: 'Song $id',
      subtitle: 'Artist $id',
      durationMs: durationMs,
    );

Track _ytTrack(String id) => Track(
  id: id,
  externalId: id,
  sourceType: TrackSourceType.youtubeMusic,
  title: 'Song $id',
  artist: 'Artist $id',
  durationMs: 180000,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<
    ({
      ProviderContainer container,
      _MockYtmRepository ytmRepo,
      DatabaseHelper db,
    })
  >
  createHarness({required AppSettings settings}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final logger = AppLogger();
    final db = DatabaseHelper(
      logger: logger,
      databaseFactory: databaseFactoryFfiNoIsolate,
      databasePath: inMemoryDatabasePath,
    );
    await db.database;
    final ytmRepo = _MockYtmRepository();
    final connectivity = NetworkConnectivityService(
      checkOverride: () async => <ConnectivityResult>[ConnectivityResult.wifi],
    );
    final handler = createOrbituneAudioHandler(
      databaseHelper: db,
      logger: logger,
      connectivityService: connectivity,
      sessionAdapter: FakeAudioSessionAdapter(),
      playerFactory: (_) => FakeAudioEnginePlayer(),
      youTubeDelegate:
          (
            Track track,
            AudioQualityPreference quality, {
            bool forceRefresh = false,
            bool Function()? isCancelled,
          }) async => Result.success(
            ResolvedTrackSource(
              uri: Uri.parse('https://example.com/${track.id}.m4a'),
              codec: AudioCodec.aac,
            ),
          ),
    );

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseHelperProvider.overrideWithValue(db),
        appLoggerProvider.overrideWithValue(logger),
        networkConnectivityServiceProvider.overrideWithValue(connectivity),
        audioHandlerProvider.overrideWithValue(handler),
        youtubeMusicRepositoryProvider.overrideWithValue(ytmRepo),
        settingsProvider.overrideWith(() => _FixedSettingsNotifier(settings)),
      ],
    );
    return (container: container, ytmRepo: ytmRepo, db: db);
  }

  group('PlayerNotifier Continuous Autoplay', () {
    test(
      'seeds up to 5 deduped tracks within 30s..8m when playlist reaches tail',
      () async {
        final h = await createHarness(
          settings: const AppSettings(autoplayEnabled: true),
        );
        addTearDown(() async {
          h.container.dispose();
          await h.db.close();
        });

        when(() => h.ytmRepo.getRelatedSongs('p2')).thenAnswer(
          (_) async => Result.success(<YtmDiscoveryItem>[
            _song('p1'), // duplicate of queue item
            _song('p2'), // duplicate of current item
            _song('short_1', durationMs: 12000), // < 30s skipped
            _song('long_1', durationMs: 600000), // > 8m skipped
            _song('r1'),
            _song('r2'),
            _song('r3', durationMs: 0), // unknown duration allowed
            _song('r4'),
            _song('r5'),
            _song('r6'), // capped at batch size 5
          ]),
        );

        final notifier = h.container.read(playerNotifierProvider.notifier);
        final res = await notifier.playQueue(<Track>[
          _ytTrack('p1'),
          _ytTrack('p2'),
        ], initialIndex: 1);
        expect(res.isSuccess, isTrue);

        await Future<void>.delayed(const Duration(milliseconds: 80));
        final ids = h.container
            .read(playerNotifierProvider)
            .queue
            .map((Track t) => t.id)
            .toList();
        expect(ids, equals(<String>['p1', 'p2', 'r1', 'r2', 'r3', 'r4', 'r5']));
      },
    );

    test('skips autoplay when disabled in settings or repeat is on', () async {
      final disabled = await createHarness(
        settings: const AppSettings(autoplayEnabled: false),
      );
      addTearDown(() async {
        disabled.container.dispose();
        await disabled.db.close();
      });

      final n1 = disabled.container.read(playerNotifierProvider.notifier);
      await n1.playTrack(_ytTrack('s1'));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      verifyNever(() => disabled.ytmRepo.getRelatedSongs(any()));

      final repeatOn = await createHarness(
        settings: const AppSettings(autoplayEnabled: true),
      );
      addTearDown(() async {
        repeatOn.container.dispose();
        await repeatOn.db.close();
      });

      await repeatOn.container
          .read(audioHandlerProvider)
          .setRepeatMode(AudioServiceRepeatMode.all);
      final n2 = repeatOn.container.read(playerNotifierProvider.notifier);
      await n2.playTrack(_ytTrack('s2'));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      verifyNever(() => repeatOn.ytmRepo.getRelatedSongs(any()));
    });

    test(
      'aborts appending stale autoplay batch if user switches tracks during fetch',
      () async {
        final h = await createHarness(
          settings: const AppSettings(autoplayEnabled: true),
        );
        addTearDown(() async {
          h.container.dispose();
          await h.db.close();
        });

        final gate = Completer<Result<List<YtmDiscoveryItem>>>();
        when(
          () => h.ytmRepo.getRelatedSongs('a1'),
        ).thenAnswer((_) => gate.future);
        when(
          () => h.ytmRepo.getRelatedSongs('b1'),
        ).thenAnswer((_) async => const Result.success(<YtmDiscoveryItem>[]));

        final notifier = h.container.read(playerNotifierProvider.notifier);
        await notifier.playTrack(_ytTrack('a1'));
        await notifier.playTrack(_ytTrack('b1'));

        gate.complete(
          Result.success(<YtmDiscoveryItem>[
            _song('stale_1'),
            _song('stale_2'),
          ]),
        );
        await Future<void>.delayed(const Duration(milliseconds: 80));

        final ids = h.container
            .read(playerNotifierProvider)
            .queue
            .map((Track t) => t.id)
            .toList();
        expect(ids, equals(<String>['b1']));
      },
    );
  });
}
