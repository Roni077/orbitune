import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/player/data/visualizer_service.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';

/// 24-bar audio spectrum visualizer driven by Android native FFT when
/// permitted and falling back smoothly to playback-synchronized waves.
///
/// Automatically freezes to a calm baseline when paused or when
/// `MediaQuery.disableAnimationsOf(context)` is enabled.
class AudioVisualizer extends ConsumerStatefulWidget {
  /// Creates an [AudioVisualizer].
  const AudioVisualizer({
    required this.playing,
    required this.position,
    required this.speed,
    required this.audioSessionId,
    this.accentColor,
    this.height = 36,
    super.key,
  });

  /// Whether audio playback is currently active.
  final bool playing;

  /// Current playback position driving deterministic fallback motion.
  final Duration position;

  /// Active playback speed multiplier.
  final double speed;

  /// Android audio session ID for optional native FFT attachment.
  final int? audioSessionId;

  /// Optional bar accent color; defaults to `Theme.of(context).colorScheme.primary`.
  final Color? accentColor;

  /// Height of the visualizer container.
  final double height;

  @override
  ConsumerState<AudioVisualizer> createState() => _AudioVisualizerState();
}

class _AudioVisualizerState extends ConsumerState<AudioVisualizer> {
  StreamSubscription<List<double>>? _nativeSub;
  List<double>? _nativeBands;

  @override
  void initState() {
    super.initState();
    _subscribeIfNeeded();
  }

  @override
  void didUpdateWidget(covariant AudioVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioSessionId != widget.audioSessionId ||
        oldWidget.playing != widget.playing) {
      _subscribeIfNeeded();
    }
  }

  void _subscribeIfNeeded() {
    _nativeSub?.cancel();
    _nativeSub = null;
    _nativeBands = null;

    if (!widget.playing ||
        widget.audioSessionId == null ||
        widget.audioSessionId! <= 0) {
      return;
    }

    final service = ref.read(visualizerServiceProvider);
    _nativeSub = service.watchNativeBands(widget.audioSessionId).listen((
      List<double> bands,
    ) {
      if (!mounted || bands.isEmpty) {
        return;
      }
      setState(() {
        _nativeBands = bands;
      });
    });
  }

  @override
  void dispose() {
    _nativeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final color = widget.accentColor ?? Theme.of(context).colorScheme.primary;

    final List<double> bars = disableMotion
        ? List<double>.filled(AppConstants.visualizerBarCount, 0.25)
        : (_nativeBands ??
              VisualizerService.deterministicBands(
                position: widget.position,
                playing: widget.playing,
                speed: widget.speed,
              ));

    final animDuration = OrbituneDurations.resolve(
      context,
      const Duration(milliseconds: 110),
    );

    return ExcludeSemantics(
      child: SizedBox(
        height: widget.height,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List<Widget>.generate(bars.length, (int i) {
            final barHeight = (bars[i] * widget.height).clamp(
              4.0,
              widget.height,
            );
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedContainer(
                duration: animDuration,
                curve: Curves.easeOut,
                width: 4,
                height: barHeight,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: widget.playing ? 0.9 : 0.45),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
