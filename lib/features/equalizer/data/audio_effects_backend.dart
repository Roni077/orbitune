import 'package:flutter/services.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/features/equalizer/domain/equalizer_models.dart';

/// Platform abstraction over native Android DSP effects (`DynamicsProcessing`,
/// `BassBoost`, `Virtualizer`) for clean unit and widget testing.
abstract interface class AudioEffectsBackend {
  /// Queries native DSP capabilities for the active platform.
  Future<AudioEffectsCapabilities> getCapabilities();

  /// Attaches effects to [audioSessionId].
  Future<void> attachSession(int audioSessionId);

  /// Applies live equalizer, bass boost, virtualizer, treble, and balance.
  Future<void> applyConfig({
    required int audioSessionId,
    required bool enabled,
    required List<double> bandsDb,
    required int bassBoost,
    required int virtualizer,
    required double trebleDb,
    required double balance,
  });

  /// Releases native effect instances.
  Future<void> disposeEffects();
}

/// Production [AudioEffectsBackend] backed by `AudioEffectsChannel.kt`.
final class MethodChannelAudioEffectsBackend implements AudioEffectsBackend {
  /// Creates a [MethodChannelAudioEffectsBackend].
  const MethodChannelAudioEffectsBackend({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel(AppConstants.audioEffectsChannelName);

  final MethodChannel _channel;

  @override
  Future<AudioEffectsCapabilities> getCapabilities() async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'getCapabilities',
      );
      if (raw == null) {
        return const AudioEffectsCapabilities();
      }
      final rawFreqs = raw['bandFrequenciesHz'];
      final freqs = rawFreqs is List<Object?>
          ? rawFreqs
                .whereType<num>()
                .map((num n) => n.toInt())
                .toList(growable: false)
          : AppConstants.eqBandFrequenciesHz;
      return AudioEffectsCapabilities(
        supportsDynamicsProcessing: raw['supportsDynamicsProcessing'] == true,
        supportsBassBoost: raw['supportsBassBoost'] != false,
        supportsVirtualizer: raw['supportsVirtualizer'] != false,
        supportsBalance: raw['supportsBalance'] == true,
        bandFrequenciesHz: freqs.isEmpty
            ? AppConstants.eqBandFrequenciesHz
            : freqs,
      );
    } on MissingPluginException {
      return const AudioEffectsCapabilities();
    } on PlatformException {
      return const AudioEffectsCapabilities();
    }
  }

  @override
  Future<void> attachSession(int audioSessionId) async {
    if (audioSessionId <= 0) return;
    try {
      await _channel.invokeMethod<void>('attachSession', <String, Object?>{
        'audioSessionId': audioSessionId,
      });
    } on MissingPluginException {
      // Safe no-op on non-Android host environments.
    } on PlatformException {
      // Ignore OEM audio HAL session attachment issues.
    }
  }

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
    if (audioSessionId <= 0) return;
    try {
      await _channel.invokeMethod<void>('applyConfig', <String, Object?>{
        'audioSessionId': audioSessionId,
        'enabled': enabled,
        'bandsDb': bandsDb,
        'bassBoost': bassBoost.clamp(0, 1000),
        'virtualizer': virtualizer.clamp(0, 1000),
        'trebleDb': trebleDb.clamp(-12.0, 12.0),
        'balance': balance.clamp(-1.0, 1.0),
      });
    } on MissingPluginException {
      // Safe no-op on non-Android host environments.
    } on PlatformException {
      // Ignore OEM audio HAL errors.
    }
  }

  @override
  Future<void> disposeEffects() async {
    try {
      await _channel.invokeMethod<void>('disposeEffects');
    } on MissingPluginException {
      // Safe no-op.
    } on PlatformException {
      // Safe no-op.
    }
  }
}
