import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/data/streaming_source_builder.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

/// Platform-agnostic processing lifecycle state for an [AudioEnginePlayer].
enum EngineProcessingState {
  /// No audio source is loaded.
  idle,

  /// Initial source loading is in progress.
  loading,

  /// Network or decoder buffer is replenishing.
  buffering,

  /// Ready for immediate playback or paused cleanly.
  ready,

  /// Playback reached the end of the active source list.
  completed,
}

/// Platform-agnostic repeat mode mirrored onto [AudioEnginePlayer].
enum EngineLoopMode {
  /// Stop after the queue completes.
  off,

  /// Repeat the current source.
  one,

  /// Loop the entire source list.
  all,
}

/// Structured playback error preserving ExoPlayer/AVPlayer error code,
/// message, queue index, and processing state for diagnostics.
final class EnginePlaybackException implements Exception {
  /// Creates an [EnginePlaybackException].
  const EnginePlaybackException({
    required this.code,
    required this.message,
    required this.processingState,
    this.index,
    this.cause,
  });

  /// Native player exception code (e.g., ExoPlayer `PlaybackException` code).
  final int code;

  /// Human-readable error message from the underlying player.
  final String? message;

  /// Active queue index when the error occurred, if known.
  final int? index;

  /// Processing state active when the error was emitted.
  final EngineProcessingState processingState;

  /// Original [PlayerException], when emitted by `just_audio`.
  final PlayerException? cause;

  @override
  String toString() =>
      'EnginePlaybackException(code=$code, index=$index, '
      'state=${processingState.name}, message=$message)';
}

/// Snapshot emitted by [AudioEnginePlayer.playerStateStream].
final class EnginePlayerState {
  /// Creates an [EnginePlayerState].
  const EnginePlayerState({
    required this.playing,
    required this.processingState,
  });

  /// Whether audio is actively playing (or intended to play once ready).
  final bool playing;

  /// Current buffering/readiness state.
  final EngineProcessingState processingState;
}

/// Testable player abstraction decoupling Orbitune's dual-player engine from
/// `just_audio` platform channels.
abstract interface class AudioEnginePlayer {
  /// Stream of combined playing + processing state updates.
  Stream<EnginePlayerState> get playerStateStream;

  /// Stream of current playback position updates.
  Stream<Duration> get positionStream;

  /// Stream of buffered ahead position updates.
  Stream<Duration> get bufferedPositionStream;

  /// Stream of active source duration updates.
  Stream<Duration?> get durationStream;

  /// Stream of active source index updates.
  Stream<int?> get currentIndexStream;

  /// Stream of Android audio session IDs for native visualizer/EQ attachment.
  Stream<int?> get androidAudioSessionIdStream;

  /// Stream of ICY radio stream titles (`StreamTitle`), if emitted by source.
  Stream<String?> get icyStreamTitleStream;

  /// Stream of asynchronous player playback errors.
  Stream<Object> get errorStream;

  /// Current playback position.
  Duration get position;

  /// Current buffered position.
  Duration get bufferedPosition;

  /// Current track duration, if known.
  Duration? get duration;

  /// Whether playback is currently active.
  bool get playing;

  /// Current processing state.
  EngineProcessingState get processingState;

  /// Active source index inside the loaded playlist.
  int? get currentIndex;

  /// Current volume multiplier (`0.0` to `1.0`).
  double get volume;

  /// Loads [sources] into the player with gapless queue support.
  Future<Duration?> setAudioSources(
    List<AudioSource> sources, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool preload = true,
  });

  /// Appends [source] to the loaded playlist.
  Future<void> addAudioSource(AudioSource source);

  /// Inserts [source] at [index] in the loaded playlist.
  Future<void> insertAudioSource(int index, AudioSource source);

  /// Removes the source at [index] from the loaded playlist.
  Future<void> removeAudioSourceAt(int index);

  /// Moves a source from [currentIndex] to [newIndex].
  Future<void> moveAudioSource(int currentIndex, int newIndex);

  /// Clears all sources from the loaded playlist.
  Future<void> clearAudioSources();

  /// Starts or resumes playback.
  Future<void> play();

  /// Pauses playback.
  Future<void> pause();

  /// Stops playback and releases active buffers.
  Future<void> stop();

  /// Seeks to [position], optionally targeting a specific queue [index].
  Future<void> seek(Duration? position, {int? index});

  /// Sets playback volume (`0.0`–`1.0`).
  Future<void> setVolume(double volume);

  /// Sets playback speed multiplier (`0.5`–`2.0`).
  Future<void> setSpeed(double speed);

  /// Sets loop mode (`off`, `one`, `all`).
  Future<void> setLoopMode(EngineLoopMode mode);

  /// Enables or disables player-level shuffle indices.
  Future<void> setShuffleModeEnabled(bool enabled);

  /// Updates `AndroidLoudnessEnhancer` normalization / ReplayGain target gain.
  Future<void> setLoudnessEnhancer({
    required bool enabled,
    required double targetGainDb,
  });

  /// Updates `AndroidEqualizer` fallback band gains when native
  /// `DynamicsProcessing` (API 28+) is unavailable.
  Future<void> setFallbackEqualizer({
    required bool enabled,
    required List<double> bandGainsDb,
  });

  /// Releases all underlying native resources.
  Future<void> dispose();
}

/// Production [AudioEnginePlayer] backed by `just_audio`'s [AudioPlayer] and
/// a shared [AudioPipeline] hosting [AndroidEqualizer] and
/// [AndroidLoudnessEnhancer].
final class JustAudioEnginePlayer implements AudioEnginePlayer {
  /// Creates a [JustAudioEnginePlayer] configured for [bufferProfile].
  factory JustAudioEnginePlayer({
    BufferProfile bufferProfile = BufferProfile.balanced,
    AudioPipeline? audioPipeline,
    AppLogger? logger,
  }) {
    final equalizer = Platform.isAndroid ? AndroidEqualizer() : null;
    final loudnessEnhancer = Platform.isAndroid
        ? AndroidLoudnessEnhancer()
        : null;
    final pipeline =
        audioPipeline ??
        AudioPipeline(
          androidAudioEffects: <AndroidAudioEffect>[
            ?equalizer,
            ?loudnessEnhancer,
          ],
        );
    final player = AudioPlayer(
      audioLoadConfiguration: StreamingSourceBuilder.buildLoadConfiguration(
        bufferProfile,
      ),
      audioPipeline: pipeline,
    );
    return JustAudioEnginePlayer._(
      pipeline,
      player,
      equalizer,
      loudnessEnhancer,
      logger,
    );
  }

  /// Creates a [JustAudioEnginePlayer] with injected effects for unit tests.
  @visibleForTesting
  JustAudioEnginePlayer.forTesting({
    required AudioPipeline audioPipeline,
    required AudioPlayer player,
    AndroidEqualizer? equalizer,
    AndroidLoudnessEnhancer? loudnessEnhancer,
    AppLogger? logger,
  }) : this._(audioPipeline, player, equalizer, loudnessEnhancer, logger);

  JustAudioEnginePlayer._(
    this._pipeline,
    this._player,
    this._equalizer,
    this._loudnessEnhancer,
    this._logger,
  ) {
    _errorSub = _player.errorStream.listen((PlayerException error) {
      final enriched = EnginePlaybackException(
        code: error.code,
        message: error.message,
        index: error.index,
        processingState: _mapState(_player.processingState),
        cause: error,
      );
      _logger?.warning('AudioEnginePlayer', enriched.toString());
      _errorController.add(enriched);
    });
  }

  final AudioPipeline _pipeline;
  final AudioPlayer _player;
  final AndroidEqualizer? _equalizer;
  final AndroidLoudnessEnhancer? _loudnessEnhancer;
  final AppLogger? _logger;
  bool _fallbackEqEnabled = false;
  bool _loudnessEnhancerEnabled = false;
  final StreamController<Object> _errorController =
      StreamController<Object>.broadcast();
  late final StreamSubscription<PlayerException> _errorSub;

  /// Underlying [AudioPipeline] exposed for equalizer/loudness attachment.
  AudioPipeline get audioPipeline => _pipeline;

  static EngineProcessingState _mapState(ProcessingState state) =>
      switch (state) {
        ProcessingState.idle => EngineProcessingState.idle,
        ProcessingState.loading => EngineProcessingState.loading,
        ProcessingState.buffering => EngineProcessingState.buffering,
        ProcessingState.ready => EngineProcessingState.ready,
        ProcessingState.completed => EngineProcessingState.completed,
      };

  static LoopMode _mapLoopMode(EngineLoopMode mode) => switch (mode) {
    EngineLoopMode.off => LoopMode.off,
    EngineLoopMode.one => LoopMode.one,
    EngineLoopMode.all => LoopMode.all,
  };

  @override
  Stream<EnginePlayerState> get playerStateStream =>
      _player.playerStateStream.map(
        (PlayerState s) => EnginePlayerState(
          playing: s.playing,
          processingState: _mapState(s.processingState),
        ),
      );

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration> get bufferedPositionStream => _player.bufferedPositionStream;

  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  @override
  Stream<int?> get currentIndexStream => _player.currentIndexStream;

  @override
  Stream<int?> get androidAudioSessionIdStream =>
      _player.androidAudioSessionIdStream;

  @override
  Stream<String?> get icyStreamTitleStream => _player.icyMetadataStream.map(
    (IcyMetadata? meta) => meta?.info?.title?.trim(),
  );

  @override
  Stream<Object> get errorStream => _errorController.stream;

  @override
  Duration get position => _player.position;

  @override
  Duration get bufferedPosition => _player.bufferedPosition;

  @override
  Duration? get duration => _player.duration;

  @override
  bool get playing => _player.playing;

  @override
  EngineProcessingState get processingState =>
      _mapState(_player.processingState);

  @override
  int? get currentIndex => _player.currentIndex;

  @override
  double get volume => _player.volume;

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> sources, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool preload = true,
  }) => _player.setAudioSources(
    sources,
    initialIndex: initialIndex,
    initialPosition: initialPosition,
    preload: preload,
  );

  @override
  Future<void> addAudioSource(AudioSource source) =>
      _player.addAudioSource(source);

  @override
  Future<void> insertAudioSource(int index, AudioSource source) =>
      _player.insertAudioSource(index, source);

  @override
  Future<void> removeAudioSourceAt(int index) =>
      _player.removeAudioSourceAt(index);

  @override
  Future<void> moveAudioSource(int currentIndex, int newIndex) =>
      _player.moveAudioSource(currentIndex, newIndex);

  @override
  Future<void> clearAudioSources() => _player.clearAudioSources();

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> seek(Duration? position, {int? index}) =>
      _player.seek(position, index: index);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setLoopMode(EngineLoopMode mode) =>
      _player.setLoopMode(_mapLoopMode(mode));

  @override
  Future<void> setShuffleModeEnabled(bool enabled) =>
      _player.setShuffleModeEnabled(enabled);

  @override
  Future<void> setLoudnessEnhancer({
    required bool enabled,
    required double targetGainDb,
  }) async {
    final enhancer = _loudnessEnhancer;
    if (enhancer == null) return;
    if (!enabled && !_loudnessEnhancerEnabled && !enhancer.enabled) {
      return;
    }
    try {
      if (enabled != _loudnessEnhancerEnabled || enhancer.enabled != enabled) {
        await enhancer.setEnabled(enabled);
        _loudnessEnhancerEnabled = enabled;
      }
      if (enabled) {
        await enhancer.setTargetGain(targetGainDb.clamp(-15.0, 15.0));
      }
    } catch (error) {
      _logger?.debug(
        'AudioEnginePlayer',
        'setLoudnessEnhancer ignored (enabled=$enabled, gain=$targetGainDb): $error',
      );
    }
  }

  @override
  Future<void> setFallbackEqualizer({
    required bool enabled,
    required List<double> bandGainsDb,
  }) async {
    final eq = _equalizer;
    if (eq == null) return;
    if (!enabled && !_fallbackEqEnabled && !eq.enabled) {
      return;
    }
    try {
      if (enabled != _fallbackEqEnabled || eq.enabled != enabled) {
        await eq.setEnabled(enabled);
        _fallbackEqEnabled = enabled;
      }
      if (!enabled || bandGainsDb.isEmpty) {
        return;
      }
      final params = await eq.parameters.timeout(const Duration(seconds: 2));
      final bands = params.bands;
      if (bands.isEmpty) return;
      for (var i = 0; i < bands.length; i++) {
        // Sample 10-band curve evenly across hardware band count (usually 5).
        final mappedIdx = bands.length == 1
            ? 0
            : ((i * (bandGainsDb.length - 1)) / (bands.length - 1)).round();
        final gain = bandGainsDb[mappedIdx].clamp(
          params.minDecibels,
          params.maxDecibels,
        );
        await bands[i].setGain(gain);
      }
    } catch (error) {
      _logger?.debug(
        'AudioEnginePlayer',
        'setFallbackEqualizer ignored (enabled=$enabled): $error',
      );
    }
  }

  @override
  Future<void> dispose() async {
    await _errorSub.cancel();
    await _errorController.close();
    await _player.dispose();
  }
}
