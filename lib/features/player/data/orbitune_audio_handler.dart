import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/data/dual_audio_playback_engine.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:rxdart/rxdart.dart';

/// Abstraction over `audio_session` for deterministic unit testing of call
/// interruptions, ducking, and headphone-disconnect pauses.
abstract interface class AudioSessionAdapter {
  /// Configures the platform audio session for music playback.
  Future<void> configureForMusic();

  /// Requests audio focus before active playback starts.
  Future<bool> setActive(bool active);

  /// Emits when headphones or Bluetooth audio devices disconnect.
  Stream<void> get becomingNoisyStream;

  /// Emits OS audio interruption events (calls, navigation prompts, ducking).
  Stream<AudioInterruptionEvent> get interruptionStream;
}

/// Production [AudioSessionAdapter] backed by `audio_session`.
final class PlatformAudioSessionAdapter implements AudioSessionAdapter {
  AudioSession? _session;

  Future<AudioSession> _ensureSession() async {
    final existing = _session;
    if (existing != null) {
      return existing;
    }
    final instance = await AudioSession.instance;
    _session = instance;
    return instance;
  }

  @override
  Future<void> configureForMusic() async {
    final session = await _ensureSession();
    await session.configure(const AudioSessionConfiguration.music());
  }

  @override
  Future<bool> setActive(bool active) async {
    final session = await _ensureSession();
    return session.setActive(active);
  }

  @override
  Stream<void> get becomingNoisyStream async* {
    final session = await _ensureSession();
    yield* session.becomingNoisyEventStream;
  }

  @override
  Stream<AudioInterruptionEvent> get interruptionStream async* {
    final session = await _ensureSession();
    yield* session.interruptionEventStream;
  }
}

/// Immutable state of Orbitune's playback sleep timer.
final class SleepTimerState {
  /// Creates a [SleepTimerState].
  const SleepTimerState({this.endsAt, this.stopAfterCurrentTrack = false});

  /// Wall-clock deadline when playback will pause, or `null` if timed sleep is off.
  final DateTime? endsAt;

  /// Whether playback should pause automatically when the current track ends.
  final bool stopAfterCurrentTrack;

  /// Whether either a countdown timer or end-of-track stop is active.
  bool get isActive => endsAt != null || stopAfterCurrentTrack;
}

/// Orbitune's `audio_service` [BaseAudioHandler] managing foreground Android
/// media controls, lock-screen metadata, Bluetooth/headset buttons, audio focus
/// interruptions, and persistent queue recovery.
class OrbituneAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  /// Creates an [OrbituneAudioHandler].
  OrbituneAudioHandler({
    required this._engine,
    required this._persistence,
    required this._logger,
    AudioSessionAdapter? sessionAdapter,
  }) : _session = sessionAdapter ?? PlatformAudioSessionAdapter() {
    _stateSub = _engine.stateStream.listen(_onEngineStateChanged);
  }

  final DualAudioPlaybackEngine _engine;
  final QueuePersistenceRepository _persistence;
  final AppLogger _logger;
  final AudioSessionAdapter _session;

  late final StreamSubscription<PlaybackStateSnapshot> _stateSub;
  StreamSubscription<void>? _noisySub;
  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;
  final BehaviorSubject<SleepTimerState> _sleepSubject =
      BehaviorSubject<SleepTimerState>.seeded(const SleepTimerState());
  Timer? _sleepTimer;
  int _sleepTrackedIndex = -1;

  bool _sessionConfigured = false;
  bool _resumeAfterInterruption = false;
  bool _showNotifications = true;
  bool _backgroundPlaybackEnabled = true;
  DateTime _lastPositionPersistAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _lastPersistedIndex = -1;
  int _lastPersistedQueueLength = -1;
  List<Track>? _lastBroadcastQueue;
  String? _lastBroadcastTrackId;
  int _lastBroadcastIndex = -1;
  String? _lastBroadcastLiveTitle;
  Duration _lastBroadcastDuration = Duration.zero;

  /// Reactive stream of Orbitune [PlaybackStateSnapshot]s.
  ValueStream<PlaybackStateSnapshot> get snapshotStream => _engine.stateStream;

  /// Latest Orbitune [PlaybackStateSnapshot].
  PlaybackStateSnapshot get currentSnapshot => _engine.state;

  /// Reactive stream of active [SleepTimerState] updates.
  ValueStream<SleepTimerState> get sleepTimerStream => _sleepSubject.stream;

  /// Latest [SleepTimerState].
  SleepTimerState get sleepTimerState => _sleepSubject.value;

  /// Configures `audio_session` focus & interruption listeners safely.
  Future<void> ensureSessionInitialized() async {
    if (_sessionConfigured) {
      return;
    }
    try {
      await _session.configureForMusic();
      _sessionConfigured = true;
      _noisySub = _session.becomingNoisyStream.listen((_) {
        _logger.info(
          'AudioSession',
          'Audio output became noisy (headphones disconnected); pausing',
        );
        _resumeAfterInterruption = false;
        unawaited(pause());
      });
      _interruptionSub = _session.interruptionStream.listen(
        _handleInterruption,
      );
    } catch (error) {
      _logger.warning(
        'AudioSession',
        'AudioSession initialization skipped: $error',
      );
    }
  }

  /// Restores the last persisted queue and position from SQLite if nothing is
  /// currently loaded.
  Future<void> restorePersistedQueueIfEmpty() async {
    if (_engine.state.queue.isNotEmpty) {
      return;
    }
    final restored = await _persistence.restoreQueueState();
    if (restored case Success<RestoredQueueState>(:final value)) {
      if (value.queue.isNotEmpty) {
        await _engine.setQueue(
          value.queue,
          initialIndex: value.currentIndex,
          initialPosition: value.position,
          autoPlay: false,
        );
      }
    }
  }

  /// Applies live [AppSettings] updates to the playback engine and background
  /// notification behavior.
  Future<void> applySettings(AppSettings settings) async {
    final notificationsEnabledChanged =
        _showNotifications != settings.showNotifications;
    _showNotifications = settings.showNotifications;
    _backgroundPlaybackEnabled = settings.backgroundPlaybackEnabled;
    if (notificationsEnabledChanged && _showNotifications) {
      _lastBroadcastQueue = null;
      _lastBroadcastTrackId = null;
      _onEngineStateChanged(_engine.state);
    }
    await _engine.applySettings(
      crossfadeSeconds: settings.crossfadeSeconds,
      gaplessPlayback: settings.gaplessPlayback,
      audioQuality: settings.audioQuality,
      playbackSpeed: settings.playbackSpeed,
      networkMode: settings.streamingNetworkMode,
      bufferProfile: settings.bufferProfile,
      maxCacheSizeMb: settings.maxCacheSizeMb,
    );
    _broadcastPlaybackState(_engine.state);
  }

  /// Called by app lifecycle observers when the app enters background.
  Future<void> handleAppBackgrounded() async {
    await persistPositionNow();
    if (!_backgroundPlaybackEnabled && _engine.state.playing) {
      _logger.info(
        'AudioHandler',
        'Pausing playback because background playback is disabled in Settings',
      );
      await pause();
    }
    if (!_engine.state.playing) {
      await _engine.releaseIdleResources();
    }
  }

  /// Starts a single-shot sleep timer pausing playback after [duration].
  void startSleepTimer(Duration duration) {
    _sleepTimer?.cancel();
    if (duration <= Duration.zero) {
      cancelSleepTimer();
      return;
    }
    final endsAt = DateTime.now().add(duration);
    _sleepSubject.add(SleepTimerState(endsAt: endsAt));
    _sleepTimer = Timer(duration, () {
      _sleepTimer = null;
      if (!_sleepSubject.isClosed) {
        _sleepSubject.add(const SleepTimerState());
      }
      _logger.info('AudioHandler', 'Sleep timer expired; pausing playback');
      unawaited(pause().then((_) => _deactivateAudioFocus()));
    });
  }

  /// Configures playback to pause automatically when the active track ends.
  void setStopAfterCurrentTrack(bool enabled) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    if (!enabled) {
      _sleepTrackedIndex = -1;
      _sleepSubject.add(const SleepTimerState());
      return;
    }
    _sleepTrackedIndex = _engine.state.currentIndex;
    _sleepSubject.add(const SleepTimerState(stopAfterCurrentTrack: true));
  }

  /// Cancels any active countdown or end-of-track sleep timer.
  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTrackedIndex = -1;
    if (!_sleepSubject.isClosed) {
      _sleepSubject.add(const SleepTimerState());
    }
  }

  /// Loads and plays [tracks] starting at [initialIndex].
  Future<Result<void>> playTracks(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) async {
    await ensureSessionInitialized();
    if (autoPlay) {
      await _activateAudioFocus();
    }
    final result = await _engine.setQueue(
      tracks,
      initialIndex: initialIndex,
      initialPosition: initialPosition,
      autoPlay: autoPlay,
    );
    await persistQueueNow();
    return result;
  }

  /// Inserts [track] immediately after the current track.
  Future<Result<void>> playTrackNext(Track track) async {
    await ensureSessionInitialized();
    final res = await _engine.playNext(track);
    await persistQueueNow();
    return res;
  }

  /// Appends [track] to the end of the queue.
  Future<Result<void>> enqueueTrack(
    Track track, {
    bool isAutoplay = false,
  }) async {
    await ensureSessionInitialized();
    final res = await _engine.addToQueue(track, isAutoplay: isAutoplay);
    await persistQueueNow();
    return res;
  }

  /// Moves a queue item from [oldIndex] to [newIndex].
  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    await _engine.reorderQueue(oldIndex, newIndex);
    await persistQueueNow();
  }

  /// Clears all items from the active queue.
  Future<void> clearQueue() async {
    await _engine.clearQueue();
    await persistQueueNow();
  }

  /// Retries the currently selected track after a stream/network failure.
  Future<Result<void>> retryActiveTrack() async {
    await ensureSessionInitialized();
    await _activateAudioFocus();
    return _engine.retryActiveTrack();
  }

  /// Seeks forward by [AppConstants.seekStepSeconds].
  @override
  Future<void> fastForward() => _engine.seekForward();

  /// Seeks backward by [AppConstants.seekStepSeconds].
  @override
  Future<void> rewind() => _engine.seekBackward();

  @override
  Future<void> play() async {
    await ensureSessionInitialized();
    _resumeAfterInterruption = false;
    await _activateAudioFocus();
    await _engine.play();
  }

  @override
  Future<void> pause() async {
    _resumeAfterInterruption = false;
    await _engine.pause();
    await persistPositionNow();
  }

  @override
  Future<void> stop() async {
    _resumeAfterInterruption = false;
    await _engine.stop();
    await _deactivateAudioFocus();
    await persistPositionNow();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _engine.seek(position);
    await persistPositionNow();
  }

  @override
  Future<void> skipToNext() async {
    await ensureSessionInitialized();
    await _engine.skipToNext();
    await persistQueueNow();
  }

  @override
  Future<void> skipToPrevious() async {
    await ensureSessionInitialized();
    await _engine.skipToPrevious();
    await persistQueueNow();
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    await ensureSessionInitialized();
    await _activateAudioFocus();
    await _engine.skipToIndex(index);
    await persistQueueNow();
  }

  @override
  Future<void> setSpeed(double speed) => _engine.setSpeed(speed);

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) {
    final mapped = switch (repeatMode) {
      AudioServiceRepeatMode.none => OrbituneRepeatMode.off,
      AudioServiceRepeatMode.one => OrbituneRepeatMode.one,
      AudioServiceRepeatMode.all ||
      AudioServiceRepeatMode.group => OrbituneRepeatMode.all,
    };
    return _engine.setRepeatMode(mapped);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) =>
      _engine.setShuffleEnabled(shuffleMode != AudioServiceShuffleMode.none);

  @override
  Future<void> addQueueItem(MediaItem mediaItem) =>
      enqueueTrack(Track.fromMediaItem(mediaItem));

  @override
  Future<void> insertQueueItem(int index, MediaItem mediaItem) async {
    final track = Track.fromMediaItem(mediaItem);
    if (index == currentSnapshot.currentIndex + 1) {
      await playTrackNext(track);
    } else {
      await enqueueTrack(track);
    }
  }

  @override
  Future<void> removeQueueItemAt(int index) async {
    await _engine.removeFromQueue(index);
    await persistQueueNow();
  }

  @override
  Future<void> updateQueue(List<MediaItem> queue) =>
      playTracks(queue.map(Track.fromMediaItem).toList(), autoPlay: false);

  /// Persists current queue and position to SQLite immediately.
  Future<void> persistQueueNow() {
    final snap = _engine.state;
    _lastPositionPersistAt = DateTime.now();
    _lastPersistedIndex = snap.currentIndex;
    _lastPersistedQueueLength = snap.queue.length;
    return _persistence.saveQueueState(
      queue: snap.queue,
      currentIndex: snap.currentIndex,
      position: snap.position,
    );
  }

  /// Persists playback position to SQLite immediately.
  Future<void> persistPositionNow() => persistQueueNow();

  void _handleInterruption(AudioInterruptionEvent event) {
    if (event.begin) {
      switch (event.type) {
        case AudioInterruptionType.duck:
          unawaited(_engine.setDucked(true));
        case AudioInterruptionType.pause:
        case AudioInterruptionType.unknown:
          if (_engine.state.playing) {
            _resumeAfterInterruption = true;
            unawaited(_engine.pause());
          }
      }
      return;
    }

    switch (event.type) {
      case AudioInterruptionType.duck:
        unawaited(_engine.setDucked(false));
      case AudioInterruptionType.pause:
        if (_resumeAfterInterruption) {
          _resumeAfterInterruption = false;
          unawaited(play());
        }
      case AudioInterruptionType.unknown:
        _resumeAfterInterruption = false;
    }
  }

  Future<void> _activateAudioFocus() async {
    try {
      await _session.setActive(true);
    } catch (_) {
      // Safe fallback in environments without audio focus support.
    }
  }

  Future<void> _deactivateAudioFocus() async {
    try {
      await _session.setActive(false);
    } catch (_) {
      // Safe fallback in environments without audio focus support.
    }
  }

  void _onEngineStateChanged(PlaybackStateSnapshot snap) {
    if (_showNotifications) {
      if (!identical(_lastBroadcastQueue, snap.queue)) {
        _lastBroadcastQueue = snap.queue;
        queue.add(
          snap.queue.map((Track t) => t.toMediaItem()).toList(growable: false),
        );
      }

      final current = snap.currentTrack;
      final trackChanged =
          current?.id != _lastBroadcastTrackId ||
          snap.currentIndex != _lastBroadcastIndex ||
          snap.liveStreamTitle != _lastBroadcastLiveTitle ||
          snap.duration != _lastBroadcastDuration;

      if (trackChanged) {
        _lastBroadcastTrackId = current?.id;
        _lastBroadcastIndex = snap.currentIndex;
        _lastBroadcastLiveTitle = snap.liveStreamTitle;
        _lastBroadcastDuration = snap.duration;
        if (current != null) {
          var item = current.toMediaItem();
          final liveTitle = snap.liveStreamTitle;
          if (liveTitle != null &&
              liveTitle.isNotEmpty &&
              (current.isLiveStream ||
                  current.sourceType == TrackSourceType.radio)) {
            item = item.copyWith(
              displayTitle: current.title,
              displaySubtitle: liveTitle,
              artist: liveTitle,
            );
          }
          mediaItem.add(
            snap.duration > Duration.zero
                ? item.copyWith(duration: snap.duration)
                : item,
          );
        } else {
          mediaItem.add(null);
        }
      }
    }

    _broadcastPlaybackState(snap);

    final sleepState = _sleepSubject.value;
    if (sleepState.stopAfterCurrentTrack) {
      final trackChanged =
          _sleepTrackedIndex >= 0 && snap.currentIndex != _sleepTrackedIndex;
      if (snap.status == PlayerStatus.completed || trackChanged) {
        cancelSleepTimer();
        unawaited(pause().then((_) => _deactivateAudioFocus()));
      }
    }

    final indexOrLengthChanged =
        snap.currentIndex != _lastPersistedIndex ||
        snap.queue.length != _lastPersistedQueueLength;
    final now = DateTime.now();
    if (indexOrLengthChanged ||
        now.difference(_lastPositionPersistAt) >=
            AppConstants.positionPersistInterval) {
      unawaited(persistQueueNow());
    }
  }

  void _broadcastPlaybackState(PlaybackStateSnapshot snap) {
    if (!_showNotifications) {
      playbackState.add(
        PlaybackState(
          controls: const <MediaControl>[],
          processingState: AudioProcessingState.idle,
          playing: false,
        ),
      );
      return;
    }

    final processingState = switch (snap.status) {
      PlayerStatus.idle => AudioProcessingState.idle,
      PlayerStatus.loading => AudioProcessingState.loading,
      PlayerStatus.buffering => AudioProcessingState.buffering,
      PlayerStatus.ready => AudioProcessingState.ready,
      PlayerStatus.completed => AudioProcessingState.completed,
      PlayerStatus.error => AudioProcessingState.error,
    };

    final repeatMode = switch (snap.repeatMode) {
      OrbituneRepeatMode.off => AudioServiceRepeatMode.none,
      OrbituneRepeatMode.one => AudioServiceRepeatMode.one,
      OrbituneRepeatMode.all => AudioServiceRepeatMode.all,
    };

    playbackState.add(
      PlaybackState(
        controls: <MediaControl>[
          MediaControl.skipToPrevious,
          if (snap.playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const <MediaAction>{
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.setSpeed,
          MediaAction.setRepeatMode,
          MediaAction.setShuffleMode,
        },
        androidCompactActionIndices: const <int>[0, 1, 2],
        processingState: processingState,
        playing: snap.playing,
        updatePosition: snap.position,
        bufferedPosition: snap.bufferedPosition,
        speed: snap.speed,
        queueIndex: snap.currentIndex >= 0 ? snap.currentIndex : null,
        repeatMode: repeatMode,
        shuffleMode: snap.shuffleEnabled
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
        errorMessage: snap.activeFailure?.message,
      ),
    );
  }

  /// Updates `AndroidLoudnessEnhancer` normalization / ReplayGain on the engine.
  Future<void> applyLoudnessEnhancer({
    required bool enabled,
    required double targetGainDb,
  }) => _engine.applyLoudnessEnhancer(
    enabled: enabled,
    targetGainDb: targetGainDb,
  );

  /// Updates `AndroidEqualizer` fallback bands on the engine (API < 28).
  Future<void> applyFallbackEqualizer({
    required bool enabled,
    required List<double> bandGainsDb,
  }) => _engine.applyFallbackEqualizer(
    enabled: enabled,
    bandGainsDb: bandGainsDb,
  );

  /// Releases subscriptions, engine players, and streams.
  Future<void> disposeHandler() async {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    await _stateSub.cancel();
    await _noisySub?.cancel();
    await _interruptionSub?.cancel();
    if (!_sleepSubject.isClosed) {
      await _sleepSubject.close();
    }
    await _engine.dispose();
  }
}
