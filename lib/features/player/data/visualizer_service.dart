import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:orbitune/core/constants/app_constants.dart';

/// Streams normalized FFT visualizer bars (`0.0..1.0`) from Android's
/// `AudioVisualizerChannel` when available, with a smooth deterministic
/// fallback when permission is not granted or running off-device.
final class VisualizerService {
  /// Creates a [VisualizerService].
  const VisualizerService({this._channel});

  final EventChannel? _channel;

  static const EventChannel _defaultChannel = EventChannel(
    AppConstants.visualizerChannelName,
  );

  /// Subscribes to live native FFT bands for [audioSessionId].
  ///
  /// Returns an empty stream cleanly if the native channel is unavailable.
  Stream<List<double>> watchNativeBands(int? audioSessionId) {
    if (audioSessionId == null || audioSessionId <= 0) {
      return const Stream<List<double>>.empty();
    }
    final channel = _channel ?? _defaultChannel;
    return channel
        .receiveBroadcastStream(<String, Object?>{
          'audioSessionId': audioSessionId,
        })
        .map((dynamic event) {
          if (event is! List<dynamic>) {
            return const <double>[];
          }
          return event
              .whereType<num>()
              .map((num n) => n.toDouble().clamp(0.05, 1.0))
              .toList(growable: false);
        })
        .handleError((Object _) {
          // Swallow MissingPluginException / permission fallbacks cleanly.
        });
  }

  /// Generates smooth deterministic fallback magnitudes driven by playback
  /// [position], [playing] state, and [speed].
  static List<double> deterministicBands({
    required Duration position,
    required bool playing,
    double speed = 1.0,
    int barCount = AppConstants.visualizerBarCount,
  }) {
    if (!playing) {
      return List<double>.filled(barCount, 0.12, growable: false);
    }
    final phase = (position.inMilliseconds / 1000.0) * speed * 3.4;
    return List<double>.generate(barCount, (int index) {
      final freq = 0.45 + (index * 0.27);
      final wave =
          0.5 * sin(phase * freq + index * 0.6) +
          0.35 * cos(phase * (freq * 0.7) - index * 0.35) +
          0.15 * sin(phase * 1.9 + index);
      final normalized = ((wave + 1.0) / 2.0).clamp(0.14, 0.98);
      return normalized;
    }, growable: false);
  }
}
