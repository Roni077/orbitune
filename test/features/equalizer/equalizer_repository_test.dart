import 'package:flutter_test/flutter_test.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/replay_gain_calculator.dart';
import 'package:orbitune/features/equalizer/data/audio_effects_backend.dart';
import 'package:orbitune/features/equalizer/data/equalizer_repository.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../player/dual_audio_playback_engine_test.dart';
import '../player/orbitune_audio_handler_test.dart';

class _FakeAudioEffectsBackend implements AudioEffectsBackend {
  _FakeAudioEffectsBackend({required this.capabilities});

  AudioEffectsCapabilities capabilities;
  int? lastSessionId;
  bool? lastEnabled;
  List<double> lastBands = const <double>[];
  int? lastBassBoost;
  int? lastVirtualizer;
  double? lastTrebleDb;
  double? lastBalance;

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
    lastSessionId = audioSessionId;
    lastEnabled = enabled;
    lastBands = List<double>.of(bandsDb);
    lastBassBoost = bassBoost;
    lastVirtualizer = virtualizer;
    lastTrebleDb = trebleDb;
    lastBalance = balance;
  }

  @override
  Future<void> attachSession(int audioSessionId) async {
    lastSessionId = audioSessionId;
  }

  @override
  Future<void> disposeEffects() async {}

  @override
  Future<AudioEffectsCapabilities> getCapabilities() async => capabilities;
}

void main() {
  sqfliteFfiInit();

  group('ReplayGainCalculator', () {
    test('prefers track ReplayGain tag + preamp and clamps bounds', () {
      final res = ReplayGainCalculator.compute(
        trackReplayGainDb: -4.2,
        replayGainEnabled: true,
        volumeNormalization: false,
        preampDb: 1.5,
      );
      expect(res.enabled, isTrue);
      expect(res.targetGainDb, closeTo(-2.7, 0.001));

      final clamped = ReplayGainCalculator.compute(
        trackReplayGainDb: 14.0,
        replayGainEnabled: true,
        volumeNormalization: true,
        preampDb: 5.0,
      );
      expect(clamped.targetGainDb, 15.0);
    });

    test(
      'falls back to default normalization boost when ReplayGain missing',
      () {
        final res = ReplayGainCalculator.compute(
          trackReplayGainDb: null,
          replayGainEnabled: true,
          volumeNormalization: true,
          preampDb: 0.5,
        );
        expect(res.enabled, isTrue);
        expect(
          res.targetGainDb,
          closeTo(
            ReplayGainCalculator.defaultNormalizationBoostDb + 0.5,
            0.001,
          ),
        );

        final off = ReplayGainCalculator.compute(
          trackReplayGainDb: -3.0,
          replayGainEnabled: false,
          volumeNormalization: false,
        );
        expect(off.enabled, isFalse);
        expect(off.targetGainDb, 0.0);
      },
    );
  });

  group('EqualizerRepository', () {
    late DatabaseHelper dbHelper;
    late _FakeAudioEffectsBackend backend;
    late EqualizerRepository repo;

    setUp(() {
      dbHelper = DatabaseHelper(
        logger: AppLogger(),
        databaseFactory: databaseFactoryFfiNoIsolate,
        databasePath: inMemoryDatabasePath,
      );
      backend = _FakeAudioEffectsBackend(
        capabilities: const AudioEffectsCapabilities(
          supportsDynamicsProcessing: true,
          supportsBalance: true,
        ),
      );
      repo = EqualizerRepository(
        databaseHelper: dbHelper,
        backend: backend,
        logger: AppLogger(),
      );
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test('seeds built-in presets and supports custom profile CRUD', () async {
      final seeded = await repo.getProfiles();
      expect(seeded.isSuccess, isTrue);
      expect(
        seeded.valueOrNull!.any((EqualizerProfile p) => p.name == 'Flat'),
        isTrue,
      );
      expect(
        seeded.valueOrNull!.any((EqualizerProfile p) => p.name == 'Bass Boost'),
        isTrue,
      );

      // Built-in presets cannot be deleted.
      final flat = seeded.valueOrNull!.firstWhere(
        (EqualizerProfile p) => p.name == 'Flat',
      );
      final delPreset = await repo.deleteCustomProfile(flat.id);
      expect(delPreset.isFailure, isTrue);

      // Create and delete custom profile.
      final customRes = await repo.saveCustomProfile(
        name: 'Late Night',
        base: flat.copyWith(bassBoost: 450, trebleDb: 3.0, balance: -0.2),
      );
      expect(customRes.isSuccess, isTrue);
      final custom = customRes.valueOrNull!;
      expect(custom.isPreset, isFalse);
      expect(custom.bassBoost, 450);

      final afterSave = await repo.getProfiles();
      expect(
        afterSave.valueOrNull!.any((EqualizerProfile p) => p.id == custom.id),
        isTrue,
      );

      final delCustom = await repo.deleteCustomProfile(custom.id);
      expect(delCustom.isSuccess, isTrue);
    });

    test(
      'routes EQ to DynamicsProcessing on API 28+ and AndroidEqualizer fallback on API < 28',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final handler = createOrbituneAudioHandler(
          databaseHelper: dbHelper,
          logger: AppLogger(),
          connectivityService: NetworkConnectivityService(),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
          sessionAdapter: FakeAudioSessionAdapter(),
        );
        addTearDown(handler.disposeHandler);

        final profile = EqualizerRepository.flatPreset.copyWith(
          bandGainsDb: <double>[2, 1, 0, 0, 0, 0, 0, 1, 2, 3],
          bassBoost: 600,
          virtualizer: 300,
          trebleDb: 2.0,
          balance: 0.25,
        );

        // API 28+ (DynamicsProcessing supported -> never wake fallback EQ)
        final appliedDb = await repo.applyAudioEffects(
          audioHandler: handler,
          audioSessionId: 42,
          equalizerEnabled: true,
          profile: profile,
          volumeNormalization: false,
          replayGainEnabled: true,
          replayGainPreampDb: 1.0,
          trackReplayGainDb: -3.5,
        );

        expect(backend.lastSessionId, 42);
        expect(backend.lastEnabled, isTrue);
        expect(backend.lastBassBoost, 600);
        expect(backend.lastBalance, 0.25);
        expect(players.first.fallbackEqCallCount, 0);
        expect(players.first.lastFallbackEqEnabled, isNull);
        expect(players.first.lastLoudnessEnabled, isTrue);
        expect(players.first.lastLoudnessGainDb, closeTo(-2.5, 0.001));
        expect(appliedDb, closeTo(-2.5, 0.001));

        // API 28+ with EQ disabled also never wakes fallback EQ.
        await repo.applyAudioEffects(
          audioHandler: handler,
          audioSessionId: 42,
          equalizerEnabled: false,
          profile: profile,
          volumeNormalization: false,
          replayGainEnabled: false,
          replayGainPreampDb: 0.0,
          trackReplayGainDb: null,
        );
        expect(players.first.fallbackEqCallCount, 0);
        expect(players.first.lastFallbackEqEnabled, isNull);

        // API 24-27 (DynamicsProcessing unsupported -> fallback AndroidEqualizer on)
        backend.capabilities = const AudioEffectsCapabilities(
          supportsDynamicsProcessing: false,
        );
        await repo.applyAudioEffects(
          audioHandler: handler,
          audioSessionId: 42,
          equalizerEnabled: true,
          profile: profile,
          volumeNormalization: false,
          replayGainEnabled: false,
          replayGainPreampDb: 0.0,
          trackReplayGainDb: null,
        );

        expect(players.first.fallbackEqCallCount, 1);
        expect(players.first.lastFallbackEqEnabled, isTrue);
        expect(players.first.lastFallbackEqBands.last, closeTo(5.0, 0.001));
        expect(players.first.lastLoudnessEnabled, isFalse);

        // API 24-27 disabling EQ dispatches enabled=false to fallback EQ.
        await repo.applyAudioEffects(
          audioHandler: handler,
          audioSessionId: 42,
          equalizerEnabled: false,
          profile: profile,
          volumeNormalization: false,
          replayGainEnabled: false,
          replayGainPreampDb: 0.0,
          trackReplayGainDb: null,
        );
        expect(players.first.fallbackEqCallCount, 2);
        expect(players.first.lastFallbackEqEnabled, isFalse);
      },
    );
  });
}
