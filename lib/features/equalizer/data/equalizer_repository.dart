import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/utils/replay_gain_calculator.dart';
import 'package:orbitune/features/equalizer/data/audio_effects_backend.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:sqflite/sqflite.dart';

/// Persists built-in presets and custom equalizer profiles in SQLite
/// `equalizer_profiles` and dispatches DSP updates to [AudioEffectsBackend]
/// and [OrbituneAudioHandler] (`FEAT-12-01` .. `FEAT-12-10`).
final class EqualizerRepository {
  /// Creates an [EqualizerRepository].
  const EqualizerRepository({
    required this._databaseHelper,
    required this._backend,
    required this._logger,
  });

  final DatabaseHelper _databaseHelper;
  final AudioEffectsBackend _backend;
  final AppLogger _logger;

  /// Canonical built-in flat profile used as safe default.
  static EqualizerProfile get flatPreset => EqualizerProfile(
    id: 'preset_flat',
    name: 'Flat',
    isPreset: true,
    bandGainsDb: List<double>.of(AppConstants.eqDefaultPresets['Flat']!),
  );

  /// Seeds built-in presets if absent and returns all stored profiles.
  Future<Result<List<EqualizerProfile>>> getProfiles() async {
    try {
      final db = await _databaseHelper.database;
      await _seedBuiltInPresets(db);
      final rows = await db.query(
        'equalizer_profiles',
        orderBy: 'is_preset ASC, updated_at_ms DESC, name ASC',
      );
      return Result.success(
        rows.map(EqualizerProfile.fromSqliteRow).toList(growable: false),
      );
    } catch (error, stack) {
      _logger.error(
        'Equalizer',
        'Failed to load equalizer profiles',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not load equalizer profiles.', cause: error),
      );
    }
  }

  Future<void> _seedBuiltInPresets(Database db) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final entry in AppConstants.eqDefaultPresets.entries) {
      final slug = entry.key.toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9]+'),
        '_',
      );
      final profile = EqualizerProfile(
        id: 'preset_$slug',
        name: entry.key,
        isPreset: true,
        bandGainsDb: entry.value,
        updatedAtMs: nowMs,
      );
      await db.insert(
        'equalizer_profiles',
        profile.toSqliteRow(nowMs: nowMs),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  /// Inserts or updates a custom or active [EqualizerProfile].
  Future<Result<EqualizerProfile>> saveProfile(EqualizerProfile profile) async {
    final trimmed = profile.name.trim();
    if (trimmed.isEmpty) {
      return const Result.failure(
        ValidationFailure('Profile name cannot be empty.'),
      );
    }
    try {
      final db = await _databaseHelper.database;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final updated = profile.copyWith(name: trimmed, updatedAtMs: nowMs);
      await db.insert(
        'equalizer_profiles',
        updated.toSqliteRow(nowMs: nowMs),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return Result.success(updated);
    } catch (error, stack) {
      _logger.error(
        'Equalizer',
        'Failed to save equalizer profile',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not save equalizer profile.', cause: error),
      );
    }
  }

  /// Creates a new custom profile with a unique ID from [name] and [base].
  Future<Result<EqualizerProfile>> saveCustomProfile({
    required String name,
    required EqualizerProfile base,
  }) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final id = 'custom_${nowMs}_${name.trim().hashCode.abs()}';
    return saveProfile(
      base.copyWith(id: id, name: name, isPreset: false, updatedAtMs: nowMs),
    );
  }

  /// Deletes a user-created custom profile by [profileId].
  Future<Result<void>> deleteCustomProfile(String profileId) async {
    try {
      final db = await _databaseHelper.database;
      final rows = await db.query(
        'equalizer_profiles',
        columns: const <String>['is_preset'],
        where: 'id = ?',
        whereArgs: <Object?>[profileId],
        limit: 1,
      );
      if (rows.isNotEmpty &&
          ((rows.first['is_preset'] as num?)?.toInt() == 1)) {
        return const Result.failure(
          ValidationFailure('Built-in presets cannot be deleted.'),
        );
      }
      await db.delete(
        'equalizer_profiles',
        where: 'id = ?',
        whereArgs: <Object?>[profileId],
      );
      return const Result.success(null);
    } catch (error, stack) {
      _logger.error(
        'Equalizer',
        'Failed to delete equalizer profile',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        DatabaseFailure('Could not delete equalizer profile.', cause: error),
      );
    }
  }

  /// Queries platform DSP capabilities.
  Future<AudioEffectsCapabilities> getCapabilities() =>
      _backend.getCapabilities();

  /// Applies [profile], normalization, and ReplayGain to the native Android DSP
  /// channel and `just_audio` [OrbituneAudioHandler].
  ///
  /// Returns the applied loudness gain in decibels.
  Future<double> applyAudioEffects({
    required OrbituneAudioHandler audioHandler,
    required int? audioSessionId,
    required bool equalizerEnabled,
    required EqualizerProfile profile,
    required bool volumeNormalization,
    required bool replayGainEnabled,
    required double replayGainPreampDb,
    required double? trackReplayGainDb,
    AudioEffectsCapabilities? knownCapabilities,
  }) async {
    final caps = knownCapabilities ?? await _backend.getCapabilities();
    final sessionId = audioSessionId ?? 0;

    if (sessionId > 0) {
      await _backend.applyConfig(
        audioSessionId: sessionId,
        enabled: equalizerEnabled,
        bandsDb: profile.bandGainsDb,
        bassBoost: profile.bassBoost,
        virtualizer: profile.virtualizer,
        trebleDb: profile.trebleDb,
        balance: profile.balance,
      );
    }

    // Use just_audio's AndroidEqualizer only when API < 28 DynamicsProcessing
    // is unavailable so two EQ instances never fight on the same session and
    // API 28+ devices never wake the disabled fallback equalizer mid-load.
    final useFallbackEq = equalizerEnabled && !caps.supportsDynamicsProcessing;
    if (!caps.supportsDynamicsProcessing) {
      final effectiveBands = _mergeTrebleIntoBands(
        profile.bandGainsDb,
        profile.trebleDb,
      );
      await audioHandler.applyFallbackEqualizer(
        enabled: useFallbackEq,
        bandGainsDb: effectiveBands,
      );
    }

    final loudness = ReplayGainCalculator.compute(
      trackReplayGainDb: trackReplayGainDb,
      replayGainEnabled: replayGainEnabled,
      volumeNormalization: volumeNormalization,
      preampDb: replayGainPreampDb,
    );
    await audioHandler.applyLoudnessEnhancer(
      enabled: loudness.enabled,
      targetGainDb: loudness.targetGainDb,
    );
    return loudness.enabled ? loudness.targetGainDb : 0.0;
  }

  static List<double> _mergeTrebleIntoBands(
    List<double> bandsDb,
    double trebleDb,
  ) {
    return List<double>.generate(bandsDb.length, (int i) {
      final weight = switch (i) {
        7 => 0.45,
        8 => 0.75,
        9 => 1.0,
        _ => 0.0,
      };
      return (bandsDb[i] + trebleDb * weight).clamp(-15.0, 15.0);
    });
  }
}
