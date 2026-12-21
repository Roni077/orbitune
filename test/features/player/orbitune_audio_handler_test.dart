import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/data/dual_audio_playback_engine.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/data/streaming_cache_manager.dart';
import 'package:orbitune/features/player/data/streaming_source_builder.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dual_audio_playback_engine_test.dart';

class FakeAudioSessionAdapter implements AudioSessionAdapter {
  final StreamController<void> noisyController =
      StreamController<void>.broadcast();
  final StreamController<AudioInterruptionEvent> interruptionController =
      StreamController<AudioInterruptionEvent>.broadcast();

  bool configured = false;
  bool active = false;

  @override
  Future<void> configureForMusic() async {
    configured = true;
  }

  @override
  Future<bool> setActive(bool active) async {
    this.active = active;
    return true;
  }

  @override
  Stream<void> get becomingNoisyStream => noisyController.stream;

  @override
  Stream<AudioInterruptionEvent> get interruptionStream =>
      interruptionController.stream;

  Future<void> dispose() async {
    await noisyController.close();
    await interruptionController.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('OrbituneAudioHandler — Audio Focus, Interruptions & MediaSession', () {
    late DatabaseHelper dbHelper;
    late FakeAudioSessionAdapter session;
    late List<FakeAudioEnginePlayer> players;
    late OrbituneAudioHandler handler;

    setUp(() {
      final logger = AppLogger();
      dbHelper = DatabaseHelper(
        logger: logger,
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      session = FakeAudioSessionAdapter();
      players = <FakeAudioEnginePlayer>[];

      final engine = DualAudioPlaybackEngine(
        streamResolver: DefaultTrackStreamResolver(
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.wifi,
            ],
          ),
        ),
        sourceBuilder: StreamingSourceBuilder(
          cacheManager: StreamingCacheManager(logger: logger),
        ),
        logger: logger,
        playerFactory: (_) {
          final p = FakeAudioEnginePlayer();
          players.add(p);
          return p;
        },
      );

      handler = OrbituneAudioHandler(
        engine: engine,
        persistence: QueuePersistenceRepository(
          databaseHelper: dbHelper,
          logger: logger,
        ),
        logger: logger,
        sessionAdapter: session,
      );
    });

    tearDown(() async {
      await handler.disposeHandler();
      await session.dispose();
      await dbHelper.close();
    });

    const sampleTrack = Track(
      id: 'bg_1',
      sourceType: TrackSourceType.directUrl,
      title: 'Background Track',
      artist: 'Orbitune',
      durationMs: 180000,
      streamUri: 'https://example.com/bg.mp3',
    );

    test('pauses when headphones disconnect (becomingNoisy)', () async {
      await handler.playTracks(<Track>[sampleTrack]);
      expect(handler.currentSnapshot.playing, isTrue);
      expect(session.configured, isTrue);
      expect(session.active, isTrue);

      session.noisyController.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(handler.currentSnapshot.playing, isFalse);
    });

    test(
      'handles call pause/resume interruption and transient ducking',
      () async {
        await handler.playTracks(<Track>[sampleTrack]);
        expect(handler.currentSnapshot.playing, isTrue);

        // Ducking
        session.interruptionController.add(
          AudioInterruptionEvent(true, AudioInterruptionType.duck),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(players[0].volume, 0.25);

        session.interruptionController.add(
          AudioInterruptionEvent(false, AudioInterruptionType.duck),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(players[0].volume, 1.0);

        // Incoming phone call pause & end resume
        session.interruptionController.add(
          AudioInterruptionEvent(true, AudioInterruptionType.pause),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(handler.currentSnapshot.playing, isFalse);

        session.interruptionController.add(
          AudioInterruptionEvent(false, AudioInterruptionType.pause),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(handler.currentSnapshot.playing, isTrue);
      },
    );

    test(
      'pauses on background when backgroundPlaybackEnabled is false and broadcasts MediaItem',
      () async {
        await handler.applySettings(
          const AppSettings(backgroundPlaybackEnabled: false),
        );
        await handler.playTracks(<Track>[sampleTrack]);
        expect(handler.mediaItem.value?.title, 'Background Track');
        expect(
          handler.playbackState.value.processingState,
          AudioProcessingState.ready,
        );

        await handler.handleAppBackgrounded();
        expect(handler.currentSnapshot.playing, isFalse);
      },
    );

    test(
      'sleep timer pauses playback & releases idle standby buffers',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('orbitune_slp_');
        addTearDown(() => tempDir.delete(recursive: true));

        final sleepPlayers = <FakeAudioEnginePlayer>[];
        final sleepHandler = createOrbituneAudioHandler(
          databaseHelper: dbHelper,
          logger: AppLogger(),
          connectivityService: NetworkConnectivityService(
            checkOverride: () async => <ConnectivityResult>[
              ConnectivityResult.wifi,
            ],
          ),
          sessionAdapter: FakeAudioSessionAdapter(),
          cacheDirectoryProvider: () async => tempDir,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            sleepPlayers.add(p);
            return p;
          },
        );
        addTearDown(sleepHandler.disposeHandler);

        await sleepHandler.playTracks(const <Track>[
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
        expect(sleepHandler.currentSnapshot.playing, isTrue);

        sleepHandler.startSleepTimer(const Duration(milliseconds: 60));
        expect(sleepHandler.sleepTimerState.isActive, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 140));
        expect(sleepHandler.sleepTimerState.isActive, isFalse);
        expect(sleepHandler.currentSnapshot.playing, isFalse);

        await sleepHandler.handleAppBackgrounded();
        expect(sleepPlayers[1].loadedSources, isEmpty);

        await sleepHandler.play();
        sleepHandler.setStopAfterCurrentTrack(true);
        expect(sleepHandler.sleepTimerState.stopAfterCurrentTrack, isTrue);
        sleepPlayers[0].emitPosition(const Duration(seconds: 60));
        await Future<void>.delayed(Duration.zero);
        sleepPlayers[0].emitCompleted();
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(sleepHandler.sleepTimerState.isActive, isFalse);
        expect(sleepHandler.currentSnapshot.playing, isFalse);

        sleepHandler.startSleepTimer(const Duration(minutes: 15));
        expect(sleepHandler.sleepTimerState.isActive, isTrue);
        sleepHandler.cancelSleepTimer();
        expect(sleepHandler.sleepTimerState.isActive, isFalse);
      },
    );
  });
}
