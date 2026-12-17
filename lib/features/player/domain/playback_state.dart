import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/player/domain/track.dart';

part 'playback_state.freezed.dart';

/// Queue repeat behavior supported by Orbitune's playback engine.
enum OrbituneRepeatMode {
  /// Stop after the queue finishes.
  off,

  /// Loop the active track indefinitely.
  one,

  /// Loop the entire queue from start after the final track.
  all,
}

/// Lifecycle state of the audio playback engine.
enum PlayerStatus {
  /// No active track loaded.
  idle,

  /// Resolving stream URI or preparing the audio source.
  loading,

  /// Temporarily waiting for remote audio buffer replenishment.
  buffering,

  /// Track prepared and playing or paused cleanly.
  ready,

  /// Playback reached the end of the queue.
  completed,

  /// Playback encountered a recoverable or terminal [AppFailure].
  error,
}

/// Immutable UI and service snapshot of the audio player state.
@freezed
sealed class PlaybackStateSnapshot with _$PlaybackStateSnapshot {
  const PlaybackStateSnapshot._();

  /// Creates a [PlaybackStateSnapshot].
  const factory PlaybackStateSnapshot({
    @Default(<Track>[]) List<Track> queue,
    @Default(-1) int currentIndex,
    @Default(PlayerStatus.idle) PlayerStatus status,
    @Default(false) bool playing,
    @Default(Duration.zero) Duration position,
    @Default(Duration.zero) Duration bufferedPosition,
    @Default(Duration.zero) Duration duration,
    @Default(1.0) double speed,
    @Default(false) bool shuffleEnabled,
    @Default(OrbituneRepeatMode.off) OrbituneRepeatMode repeatMode,
    @Default(AppConstants.defaultCrossfadeSeconds) int crossfadeSeconds,
    @Default(true) bool gaplessEnabled,
    @Default(false) bool isReconnecting,
    @Default(0) int reconnectAttempt,
    AppFailure? activeFailure,
    int? audioSessionId,
    String? liveStreamTitle,
  }) = _PlaybackStateSnapshot;

  /// Currently selected [Track], or `null` when the queue is empty.
  Track? get currentTrack => currentIndex >= 0 && currentIndex < queue.length
      ? queue[currentIndex]
      : null;

  /// Whether a subsequent track can be skipped to right now.
  bool get hasNext =>
      queue.isNotEmpty &&
      (currentIndex < queue.length - 1 ||
          repeatMode == OrbituneRepeatMode.all ||
          shuffleEnabled);

  /// Whether a previous track or track restart is available.
  bool get hasPrevious => queue.isNotEmpty;

  /// Whether the engine is actively loading, buffering, or reconnecting.
  bool get isBuffering =>
      status == PlayerStatus.loading ||
      status == PlayerStatus.buffering ||
      isReconnecting;
}
