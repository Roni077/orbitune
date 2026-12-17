import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbitune/core/constants/app_constants.dart';

part 'equalizer_models.freezed.dart';
part 'equalizer_models.g.dart';

/// Device DSP capabilities reported by `AudioEffectsChannel.kt`.
@freezed
sealed class AudioEffectsCapabilities with _$AudioEffectsCapabilities {
  /// Creates an [AudioEffectsCapabilities].
  const factory AudioEffectsCapabilities({
    @Default(false) bool supportsDynamicsProcessing,
    @Default(true) bool supportsBassBoost,
    @Default(true) bool supportsVirtualizer,
    @Default(false) bool supportsBalance,
    @Default(AppConstants.eqBandFrequenciesHz) List<int> bandFrequenciesHz,
  }) = _AudioEffectsCapabilities;
}

/// Persisted equalizer and DSP profile stored in SQLite `equalizer_profiles`.
@freezed
sealed class EqualizerProfile with _$EqualizerProfile {
  const EqualizerProfile._();

  /// Creates an [EqualizerProfile].
  const factory EqualizerProfile({
    required String id,
    required String name,
    @Default(false) bool isPreset,
    required List<double> bandGainsDb,
    @Default(0) int bassBoost,
    @Default(0) int virtualizer,
    @Default(0.0) double trebleDb,
    @Default(0.0) double balance,
    @Default(0) int loudnessGainMb,
    @Default(0) int updatedAtMs,
  }) = _EqualizerProfile;

  /// Deserializes an [EqualizerProfile] from JSON.
  factory EqualizerProfile.fromJson(Map<String, Object?> json) =>
      _$EqualizerProfileFromJson(json);

  /// Reconstructs an [EqualizerProfile] from an SQLite `equalizer_profiles` row.
  factory EqualizerProfile.fromSqliteRow(Map<String, Object?> row) {
    var bands = List<double>.filled(
      AppConstants.eqBandFrequenciesHz.length,
      0.0,
    );
    final rawBandsJson = row['bands_json'] as String?;
    if (rawBandsJson != null && rawBandsJson.isNotEmpty) {
      final decoded = jsonDecode(rawBandsJson);
      if (decoded is List<Object?>) {
        bands = List<double>.generate(AppConstants.eqBandFrequenciesHz.length, (
          int i,
        ) {
          if (i < decoded.length && decoded[i] is num) {
            return (decoded[i]! as num).toDouble().clamp(-12.0, 12.0);
          }
          return 0.0;
        });
      }
    }

    return EqualizerProfile(
      id: row['id'] as String,
      name: row['name'] as String? ?? 'Custom',
      isPreset: ((row['is_preset'] as num?)?.toInt() ?? 0) == 1,
      bandGainsDb: bands,
      bassBoost: ((row['bass_boost'] as num?)?.toInt() ?? 0).clamp(0, 1000),
      virtualizer: ((row['virtualizer'] as num?)?.toInt() ?? 0).clamp(0, 1000),
      trebleDb: ((row['treble_db'] as num?)?.toDouble() ?? 0.0).clamp(
        -12.0,
        12.0,
      ),
      balance: ((row['balance'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
      loudnessGainMb: (row['loudness_gain_mb'] as num?)?.toInt() ?? 0,
      updatedAtMs: (row['updated_at_ms'] as num?)?.toInt() ?? 0,
    );
  }

  /// Converts this profile into an SQLite `equalizer_profiles` row map.
  Map<String, Object?> toSqliteRow({int? nowMs}) {
    return <String, Object?>{
      'id': id,
      'name': name,
      'is_preset': isPreset ? 1 : 0,
      'bands_json': jsonEncode(bandGainsDb),
      'bass_boost': bassBoost.clamp(0, 1000),
      'virtualizer': virtualizer.clamp(0, 1000),
      'treble_db': trebleDb.clamp(-12.0, 12.0),
      'balance': balance.clamp(-1.0, 1.0),
      'loudness_gain_mb': loudnessGainMb,
      'updated_at_ms': nowMs ?? DateTime.now().millisecondsSinceEpoch,
    };
  }
}

/// Combined reactive state exposed to [EqualizerScreen].
@freezed
sealed class EqualizerState with _$EqualizerState {
  /// Creates an [EqualizerState].
  const factory EqualizerState({
    required EqualizerProfile activeProfile,
    @Default(<EqualizerProfile>[]) List<EqualizerProfile> profiles,
    @Default(AudioEffectsCapabilities()) AudioEffectsCapabilities capabilities,
    @Default(0.0) double appliedLoudnessDb,
    double? activeTrackReplayGainDb,
    int? audioSessionId,
  }) = _EqualizerState;
}
