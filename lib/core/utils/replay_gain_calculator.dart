/// Computed ReplayGain / volume normalization output applied to
/// `AndroidLoudnessEnhancer`.
final class LoudnessNormalizationResult {
  /// Creates a [LoudnessNormalizationResult].
  const LoudnessNormalizationResult({
    required this.enabled,
    required this.targetGainDb,
  });

  /// Whether `AndroidLoudnessEnhancer` should be enabled.
  final bool enabled;

  /// Gain adjustment in decibels (`-15.0` to `+15.0` dB).
  final double targetGainDb;
}

/// Pure Dart ReplayGain and volume normalization gain calculator (`FEAT-12-07`,
/// `FEAT-12-08`).
abstract final class ReplayGainCalculator {
  /// Minimum loudness enhancer gain in dB.
  static const double minGainDb = -15.0;

  /// Maximum loudness enhancer gain in dB.
  static const double maxGainDb = 15.0;

  /// Default gentle boost in dB when volume normalization is enabled on tracks
  /// without embedded ReplayGain tags.
  static const double defaultNormalizationBoostDb = 2.5;

  /// Computes the target loudness gain in dB for an active track.
  ///
  /// When [replayGainEnabled] is `true` and [trackReplayGainDb] is present,
  /// uses `trackReplayGainDb + preampDb`. Otherwise, when [volumeNormalization]
  /// is `true`, applies [defaultNormalizationBoostDb] plus [preampDb].
  static LoudnessNormalizationResult compute({
    required double? trackReplayGainDb,
    required bool replayGainEnabled,
    required bool volumeNormalization,
    double preampDb = 0.0,
  }) {
    if (replayGainEnabled && trackReplayGainDb != null) {
      final combined = (trackReplayGainDb + preampDb).clamp(
        minGainDb,
        maxGainDb,
      );
      return LoudnessNormalizationResult(enabled: true, targetGainDb: combined);
    }

    if (volumeNormalization) {
      final combined = (defaultNormalizationBoostDb + preampDb).clamp(
        minGainDb,
        maxGainDb,
      );
      return LoudnessNormalizationResult(enabled: true, targetGainDb: combined);
    }

    return const LoudnessNormalizationResult(enabled: false, targetGainDb: 0.0);
  }
}
