import 'dart:async';
import 'dart:math';

import 'package:flutter/animation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/data/audio_engine_player.dart';
import 'package:orbitune/features/player/data/streaming_source_builder.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:rxdart/rxdart.dart';

/// Factory creating [AudioEnginePlayer] instances for [BufferProfile]s.
typedef AudioEnginePlayerFactory =
    AudioEnginePlayer Function(BufferProfile profile);

/// Callback notified when a track reaches meaningful play or completion.
typedef TrackPlayRecordedCallback =
    Future<void> Function(
      Track track, {
      required int durationPlayedMs,
      required bool completed,
    });

/// Dual-player audio playback coordinator supporting gapless `setAudioSources`
/// queues (`crossfadeSeconds == 0`), synchronized dual-player volume crossfade
/// (`crossfadeSeconds > 0`), shuffle, repeat, playback speed, and exponential
/// network reconnection.
final class DualAudioPlaybackEngine {
  /// Creates a [DualAudioPlaybackEngine].
  DualAudioPlaybackEngine({
    required this._streamResolver,
    required this._sourceBuilder,
    required this._logger,
    AudioEnginePlayerFactory? playerFactory,
    Duration Function(int attempt)? retryDelayBuilder,
    Duration Function(int seconds)? crossfadeDurationBuilder,
    this._crossfadeTickInterval = const Duration(milliseconds: 50),
    this.onTrackPlayRecorded,
    this.onTrackPlayQualified,
  }) : _playerFactory =
           playerFactory ??
           ((BufferProfile profile) =>
               JustAudioEnginePlayer(bufferProfile: profile)),
       _retryDelayBuilder =
           retryDelayBuilder ??
           ((int attempt) => Duration(seconds: 1 << (attempt - 1))),
       _crossfadeDurationBuilder =
           crossfadeDurationBuilder ??
           ((int seconds) => Duration(seconds: seconds)) {
    _initPlayers();
  }

  final TrackStreamResolver _streamResolver;
  final StreamingSourceBuilder _sourceBuilder;
  final AppLogger _logger;
  final AudioEnginePlayerFactory _playerFactory;
  final Duration Function(int attempt) _retryDelayBuilder;
  final Duration Function(int seconds) _crossfadeDurationBuilder;
  final Duration _crossfadeTickInterval;

  /// Optional callback invoked when a track starts/completes for history logs.
  final TrackPlayRecordedCallback? onTrackPlayRecorded;

  /// Optional callback invoked once a track crosses the listen threshold
  /// (`>= 30s`, `>= 50%`, or completed) to increment SQLite `play_count`.
  final TrackPlayRecordedCallback? onTrackPlayQualified;

  final BehaviorSubject<PlaybackStateSnapshot> _stateSubject =
      BehaviorSubject<PlaybackStateSnapshot>.seeded(
        const PlaybackStateSnapshot(),
      );

  late AudioEnginePlayer _primaryPlayer;
  late AudioEnginePlayer _secondaryPlayer;
  bool _primaryIsActive = true;

  final List<StreamSubscription<dynamic>> _playerSubs =
      <StreamSubscription<dynamic>>[];

  Timer? _crossfadeTimer;
  bool _isCrossfading = false;
  bool _isDisposed = false;
  bool _isReconnecting = false;
  bool _ducked = false;
  int _loadGeneration = 0;
  String? _lastRecordedTrackId;
  String? _playCountQualifiedTrackId;
  final Set<int> _unresolvedGaplessIndices = <int>{};
  final List<AudioSource> _gaplessSources = <AudioSource>[];
  final Map<String, ({String? clientName, AudioCodec codec})>
  _lastResolvedMeta = <String, ({String? clientName, AudioCodec codec})>{};

  AudioQualityPreference _audioQuality = AudioQualityPreference.high;
  StreamingNetworkMode _networkMode = StreamingNetworkMode.all;
  BufferProfile _bufferProfile = BufferProfile.balanced;
  int _maxCacheSizeMb = AppConstants.defaultMaxCacheSizeMb;
  final Random _random = Random();

  /// Reactive stream of [PlaybackStateSnapshot]s.
  ValueStream<PlaybackStateSnapshot> get stateStream => _stateSubject.stream;

  /// Latest [PlaybackStateSnapshot].
  PlaybackStateSnapshot get state => _stateSubject.value;

  AudioEnginePlayer get _activePlayer =>
      _primaryIsActive ? _primaryPlayer : _secondaryPlayer;

  AudioEnginePlayer get _standbyPlayer =>
      _primaryIsActive ? _secondaryPlayer : _primaryPlayer;

  bool get _usesSingleGaplessQueue =>
      state.crossfadeSeconds == 0 && state.gaplessEnabled;

  void _initPlayers() {
    _primaryPlayer = _playerFactory(_bufferProfile);
    _secondaryPlayer = _playerFactory(_bufferProfile);
    _attachPlayerListeners(_primaryPlayer, isPrimary: true);
    _attachPlayerListeners(_secondaryPlayer, isPrimary: false);
  }

  void _attachPlayerListeners(
    AudioEnginePlayer player, {
    required bool isPrimary,
  }) {
    bool isActive() => !_isDisposed && _primaryIsActive == isPrimary;

    _playerSubs.add(
      player.playerStateStream.listen((EnginePlayerState ps) {
        if (!isActive()) {
          return;
        }
        final mappedStatus = switch (ps.processingState) {
          EngineProcessingState.idle =>
            state.queue.isEmpty ? PlayerStatus.idle : PlayerStatus.ready,
          EngineProcessingState.loading => PlayerStatus.loading,
          EngineProcessingState.buffering => PlayerStatus.buffering,
          EngineProcessingState.ready => PlayerStatus.ready,
          EngineProcessingState.completed => PlayerStatus.completed,
        };

        _emit(
          state.copyWith(
            playing: ps.playing,
            status: _isReconnecting ? PlayerStatus.buffering : mappedStatus,
          ),
        );

        if (ps.processingState == EngineProcessingState.completed) {
          unawaited(_handleTrackCompleted());
        }
      }),
    );

    _playerSubs.add(
      player.positionStream.listen((Duration pos) {
        if (!isActive()) {
          return;
        }
        _emit(state.copyWith(position: pos));
        _maybeQualifyPlayCount(pos);
        _maybeStartCrossfade(pos);
      }),
    );

    _playerSubs.add(
      player.bufferedPositionStream.listen((Duration buffered) {
        if (!isActive()) {
          return;
        }
        _emit(state.copyWith(bufferedPosition: buffered));
      }),
    );

    _playerSubs.add(
      player.durationStream.listen((Duration? dur) {
        if (!isActive() || dur == null) {
          return;
        }
        _emit(state.copyWith(duration: dur));
      }),
    );

    _playerSubs.add(
      player.currentIndexStream.listen((int? idx) {
        if (!isActive() || idx == null || !_usesSingleGaplessQueue) {
          return;
        }
        if (idx >= 0 && idx < state.queue.length && idx != state.currentIndex) {
          _emit(state.copyWith(currentIndex: idx, position: Duration.zero));
          unawaited(_recordPlayIfNeeded(state.queue[idx], completed: false));
        }
      }),
    );

    _playerSubs.add(
      player.androidAudioSessionIdStream.listen((int? sessionId) {
        if (!isActive()) {
          return;
        }
        _emit(state.copyWith(audioSessionId: sessionId));
      }),
    );

    _playerSubs.add(
      player.icyStreamTitleStream.listen((String? title) {
        if (!isActive()) {
          return;
        }
        final current = state.currentTrack;
        if (current == null ||
            (!current.isLiveStream &&
                current.sourceType != TrackSourceType.radio)) {
          return;
        }
        final normalized = title?.trim();
        _emit(
          state.copyWith(
            liveStreamTitle: (normalized != null && normalized.isNotEmpty)
                ? normalized
                : null,
          ),
        );
      }),
    );

    _playerSubs.add(
      player.errorStream.listen((Object error) {
        if (!isActive()) {
          return;
        }
        unawaited(_handlePlaybackError(error));
      }),
    );
  }

  /// Updates live audio configuration from [AppSettings].
  Future<void> applySettings({
    required int crossfadeSeconds,
    required bool gaplessPlayback,
    required AudioQualityPreference audioQuality,
    required double playbackSpeed,
    required StreamingNetworkMode networkMode,
    required BufferProfile bufferProfile,
    required int maxCacheSizeMb,
  }) async {
    final clampedCrossfade = crossfadeSeconds.clamp(
      0,
      AppConstants.maxCrossfadeSeconds,
    );
    final clampedSpeed = playbackSpeed.clamp(0.5, 2.0);
    _audioQuality = audioQuality;
    _networkMode = networkMode;
    _bufferProfile = bufferProfile;
    _maxCacheSizeMb = maxCacheSizeMb;

    final wasGaplessQueue = _usesSingleGaplessQueue;
    _emit(
      state.copyWith(
        crossfadeSeconds: clampedCrossfade,
        gaplessEnabled: gaplessPlayback,
        speed: clampedSpeed,
      ),
    );

    await _activePlayer.setSpeed(clampedSpeed);

    // If gapless vs crossfade mode switched while a queue is loaded, align
    // standby state safely without interrupting current playback.
    if (wasGaplessQueue != _usesSingleGaplessQueue &&
        clampedCrossfade == 0 &&
        _isCrossfading) {
      await _cancelCrossfade();
    }
  }

  /// Loads [tracks] starting at [initialIndex] and optional [initialPosition].
  Future<Result<void>> setQueue(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) async {
    if (tracks.isEmpty) {
      await clearQueue();
      return const Result.success(null);
    }

    await _cancelCrossfade();
    final safeIndex = initialIndex.clamp(0, tracks.length - 1);
    final generation = ++_loadGeneration;
    _unresolvedGaplessIndices.clear();

    _emit(
      state.copyWith(
        queue: List<Track>.unmodifiable(tracks),
        currentIndex: safeIndex,
        position: initialPosition,
        duration: tracks[safeIndex].duration,
        playing: false,
        status: PlayerStatus.loading,
        activeFailure: null,
        isReconnecting: false,
        reconnectAttempt: 0,
        liveStreamTitle: null,
      ),
    );

    final result = await _loadCurrentMode(
      tracks: tracks,
      targetIndex: safeIndex,
      initialPosition: initialPosition,
      generation: generation,
      autoPlay: autoPlay,
    );

    if (result.isSuccess && autoPlay) {
      await _recordPlayIfNeeded(
        tracks[safeIndex],
        completed: false,
        durationPlayedMs: initialPosition.inMilliseconds,
      );
    }
    return result;
  }

  /// Replaces the queue with a single [track] and begins playback.
  Future<Result<void>> playTrack(
    Track track, {
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) => setQueue(
    <Track>[track],
    initialIndex: 0,
    initialPosition: initialPosition,
    autoPlay: autoPlay,
  );

  Future<Result<void>> _loadCurrentMode({
    required List<Track> tracks,
    required int targetIndex,
    required Duration initialPosition,
    required int generation,
    required bool autoPlay,
  }) async {
    var targetTrack = tracks[targetIndex];

    if (_usesSingleGaplessQueue) {
      final targetResolved = await _resolveWithTimeout(targetTrack);
      if (generation != _loadGeneration) {
        return const Result.success(null);
      }
      final targetSourceValue = switch (targetResolved) {
        Success<ResolvedTrackSource>(:final value) => value,
        FailureResult<ResolvedTrackSource>(:final failure) => () {
          _emit(
            state.copyWith(
              status: PlayerStatus.error,
              playing: false,
              activeFailure: failure,
            ),
          );
          return null;
        }(),
      };
      if (targetSourceValue == null) {
        return targetResolved as FailureResult<ResolvedTrackSource>;
      }

      targetTrack = _applyResolvedMetadata(
        targetTrack,
        targetSourceValue,
        queueIndex: targetIndex,
      );

      final sources = <AudioSource>[];
      _unresolvedGaplessIndices.clear();
      _gaplessSources.clear();
      for (var i = 0; i < tracks.length; i++) {
        if (i == targetIndex) {
          sources.add(
            await _sourceBuilder.buildAudioSource(
              track: targetTrack,
              resolved: targetSourceValue,
              maxCacheSizeMb: _maxCacheSizeMb,
            ),
          );
          continue;
        }

        final item = tracks[i];
        final isLazyRemote =
            item.sourceType == TrackSourceType.youtubeMusic &&
            (item.streamUri == null || item.streamUri!.isEmpty);
        if (isLazyRemote) {
          _unresolvedGaplessIndices.add(i);
          sources.add(
            AudioSource.uri(
              Uri.parse('https://invalid.orbitune.local/track'),
              tag: item.toMediaItem(),
            ),
          );
          continue;
        }

        final resolved = await _resolveWithTimeout(item);
        if (generation != _loadGeneration) {
          return const Result.success(null);
        }
        switch (resolved) {
          case Success<ResolvedTrackSource>(:final value):
            sources.add(
              await _sourceBuilder.buildAudioSource(
                track: item,
                resolved: value,
                maxCacheSizeMb: _maxCacheSizeMb,
              ),
            );
          case FailureResult<ResolvedTrackSource>():
            _unresolvedGaplessIndices.add(i);
            sources.add(
              AudioSource.uri(
                Uri.parse(
                  item.streamUri ?? 'https://invalid.orbitune.local/track',
                ),
                tag: item.toMediaItem(),
              ),
            );
        }
      }

      try {
        await _activePlayer.setVolume(_ducked ? 0.25 : 1.0);
        await _activePlayer.setSpeed(state.speed);
        await _activePlayer.setLoopMode(_toEngineLoopMode(state.repeatMode));
        await _activePlayer.setShuffleModeEnabled(state.shuffleEnabled);
        final duration = await _activePlayer.setAudioSources(
          sources,
          initialIndex: targetIndex,
          initialPosition: initialPosition,
        );
        _gaplessSources
          ..clear()
          ..addAll(sources);
        if (generation != _loadGeneration) {
          return const Result.success(null);
        }
        _emit(
          state.copyWith(
            duration: duration ?? targetTrack.duration,
            status: PlayerStatus.ready,
            activeFailure: null,
          ),
        );
        if (autoPlay) {
          await _activePlayer.play();
        }
        if (_unresolvedGaplessIndices.isNotEmpty) {
          unawaited(
            _preResolveNextGaplessSources(
              generation: generation,
              aroundIndex: targetIndex,
            ),
          );
        }
        return const Result.success(null);
      } catch (error, stack) {
        return _failAndRecoverOrReturn(
          error,
          stack,
          track: targetTrack,
          resumePosition: initialPosition,
          autoPlay: autoPlay,
        );
      }
    }

    // Crossfade / single-source mode
    final resolved = await _resolveWithTimeout(targetTrack);
    if (generation != _loadGeneration) {
      return const Result.success(null);
    }
    switch (resolved) {
      case FailureResult<ResolvedTrackSource>(:final failure):
        _emit(
          state.copyWith(
            status: PlayerStatus.error,
            playing: false,
            activeFailure: failure,
          ),
        );
        return Result.failure(failure);
      case Success<ResolvedTrackSource>(:final value):
        targetTrack = _applyResolvedMetadata(
          targetTrack,
          value,
          queueIndex: targetIndex,
        );
        try {
          final source = await _sourceBuilder.buildAudioSource(
            track: targetTrack,
            resolved: value,
            maxCacheSizeMb: _maxCacheSizeMb,
          );
          await _activePlayer.setVolume(_ducked ? 0.25 : 1.0);
          await _activePlayer.setSpeed(state.speed);
          await _activePlayer.setLoopMode(
            state.repeatMode == OrbituneRepeatMode.one
                ? EngineLoopMode.one
                : EngineLoopMode.off,
          );
          final duration = await _activePlayer.setAudioSources(
            <AudioSource>[source],
            initialIndex: 0,
            initialPosition: initialPosition,
          );
          if (generation != _loadGeneration) {
            return const Result.success(null);
          }
          _emit(
            state.copyWith(
              duration: duration ?? targetTrack.duration,
              status: PlayerStatus.ready,
              activeFailure: null,
            ),
          );
          if (autoPlay) {
            await _activePlayer.play();
          }
          return const Result.success(null);
        } catch (error, stack) {
          return _failAndRecoverOrReturn(
            error,
            stack,
            track: targetTrack,
            resumePosition: initialPosition,
            autoPlay: autoPlay,
          );
        }
    }
  }

  Future<void> _preResolveNextGaplessSources({
    required int generation,
    required int aroundIndex,
  }) async {
    final candidates = <int>[
      if (aroundIndex + 1 < state.queue.length) aroundIndex + 1,
      if (aroundIndex + 2 < state.queue.length) aroundIndex + 2,
    ];
    for (final index in candidates) {
      if (_isDisposed ||
          generation != _loadGeneration ||
          !_usesSingleGaplessQueue ||
          !_unresolvedGaplessIndices.contains(index) ||
          index >= state.queue.length) {
        continue;
      }
      await _resolveAndSwapGaplessIndex(index, generation: generation);
    }
  }

  Future<Result<void>> _resolveAndSwapGaplessIndex(
    int index, {
    required int generation,
  }) async {
    if (index < 0 || index >= state.queue.length) {
      return const Result.success(null);
    }
    final track = state.queue[index];
    final resolved = await _resolveWithTimeout(track);
    if (_isDisposed || generation != _loadGeneration) {
      return const Result.success(null);
    }
    switch (resolved) {
      case FailureResult<ResolvedTrackSource>(:final failure):
        return Result.failure(failure);
      case Success<ResolvedTrackSource>(:final value):
        final updatedTrack = _applyResolvedMetadata(
          track,
          value,
          queueIndex: index,
        );
        final source = await _sourceBuilder.buildAudioSource(
          track: updatedTrack,
          resolved: value,
          maxCacheSizeMb: _maxCacheSizeMb,
        );
        if (_isDisposed || generation != _loadGeneration) {
          return const Result.success(null);
        }
        _unresolvedGaplessIndices.remove(index);
        if (index >= 0 && index < _gaplessSources.length) {
          _gaplessSources[index] = source;
        }
        await _activePlayer.removeAudioSourceAt(index);
        await _activePlayer.insertAudioSource(index, source);
        return const Result.success(null);
    }
  }

  Future<Result<ResolvedTrackSource>> _resolveWithTimeout(
    Track track, {
    bool forceRefresh = false,
  }) async {
    try {
      return await _streamResolver
          .resolve(
            track,
            quality: _audioQuality,
            networkMode: _networkMode,
            forceRefresh: forceRefresh,
          )
          .timeout(AppConstants.streamResolutionTimeout);
    } on TimeoutException catch (error) {
      return Result.failure(
        NetworkFailure('Stream connection timed out.', cause: error),
      );
    } catch (error) {
      return Result.failure(
        UnexpectedFailure('Could not prepare audio stream.', cause: error),
      );
    }
  }

  /// Starts or resumes playback.
  Future<void> play() async {
    if (state.queue.isEmpty) {
      return;
    }
    if (state.status == PlayerStatus.error && state.currentTrack != null) {
      await retryActiveTrack();
      return;
    }
    if (state.status == PlayerStatus.completed && state.currentTrack != null) {
      await skipToIndex(0);
      return;
    }
    await _activePlayer.play();
  }

  /// Pauses active playback (cancelling any running crossfade cleanly).
  Future<void> pause() async {
    if (_isCrossfading) {
      await _cancelCrossfade();
    }
    await _activePlayer.pause();
  }

  /// Stops playback and resets position to zero while keeping the queue loaded.
  Future<void> stop() async {
    await _cancelCrossfade();
    await _activePlayer.stop();
    await _standbyPlayer.stop();
    await _standbyPlayer.clearAudioSources();
    _emit(state.copyWith(playing: false, position: Duration.zero));
  }

  /// Releases standby player buffers when idle or backgrounded without active
  /// playback so background memory overhead stays minimal.
  Future<void> releaseIdleResources() async {
    if (_isDisposed || _isCrossfading || state.playing) {
      return;
    }
    await _standbyPlayer.stop();
    await _standbyPlayer.clearAudioSources();
  }

  /// Seeks to [position].
  Future<void> seek(Duration position) async {
    final maxDur = state.duration;
    final clamped = maxDur > Duration.zero && position > maxDur
        ? maxDur
        : (position < Duration.zero ? Duration.zero : position);
    if (_isCrossfading) {
      await _cancelCrossfade();
    }
    await _activePlayer.seek(clamped);
    _emit(state.copyWith(position: clamped));
  }

  /// Seeks forward by [step] (default `+10s`).
  Future<void> seekForward([
    Duration step = const Duration(seconds: AppConstants.seekStepSeconds),
  ]) => seek(state.position + step);

  /// Seeks backward by [step] (default `-10s`).
  Future<void> seekBackward([
    Duration step = const Duration(seconds: AppConstants.seekStepSeconds),
  ]) => seek(state.position - step);

  /// Skips to the next track according to shuffle/repeat rules.
  Future<Result<void>> skipToNext() async {
    if (state.queue.isEmpty) {
      return const Result.success(null);
    }
    final next = _computeNextIndex(ignoreRepeatOne: true);
    if (next == null) {
      await stop();
      _emit(state.copyWith(status: PlayerStatus.completed));
      return const Result.success(null);
    }
    return skipToIndex(next);
  }

  /// Restarts the active track if past 3 seconds, or skips to the previous
  /// track otherwise.
  Future<Result<void>> skipToPrevious() async {
    if (state.queue.isEmpty) {
      return const Result.success(null);
    }
    if (state.position > const Duration(seconds: 3)) {
      await seek(Duration.zero);
      return const Result.success(null);
    }
    final prev = _computePreviousIndex();
    return skipToIndex(prev);
  }

  /// Jumps directly to [index] in the queue.
  Future<Result<void>> skipToIndex(
    int index, {
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) async {
    if (index < 0 || index >= state.queue.length) {
      return const Result.success(null);
    }
    await _cancelCrossfade();
    final target = state.queue[index];

    if (_usesSingleGaplessQueue && state.status != PlayerStatus.error) {
      final generation = _loadGeneration;
      if (_unresolvedGaplessIndices.contains(index)) {
        _emit(
          state.copyWith(
            currentIndex: index,
            position: initialPosition,
            duration: target.duration,
            playing: false,
            status: PlayerStatus.loading,
            activeFailure: null,
            liveStreamTitle: null,
          ),
        );
        final swapRes = await _resolveAndSwapGaplessIndex(
          index,
          generation: generation,
        );
        if (generation != _loadGeneration) {
          return const Result.success(null);
        }
        if (swapRes case FailureResult<void>(:final failure)) {
          _emit(
            state.copyWith(
              status: PlayerStatus.error,
              playing: false,
              activeFailure: failure,
            ),
          );
          return Result.failure(failure);
        }
        _emit(state.copyWith(status: PlayerStatus.ready));
        if (_unresolvedGaplessIndices.isNotEmpty) {
          unawaited(
            _preResolveNextGaplessSources(
              generation: generation,
              aroundIndex: index,
            ),
          );
        }
      } else {
        _emit(
          state.copyWith(
            currentIndex: index,
            position: initialPosition,
            duration: target.duration,
            activeFailure: null,
            liveStreamTitle: null,
          ),
        );
      }
      await _activePlayer.seek(initialPosition, index: index);
      if (autoPlay && !state.playing) {
        await _activePlayer.play();
      }
      await _recordPlayIfNeeded(target, completed: false);
      return const Result.success(null);
    }

    final generation = ++_loadGeneration;
    _emit(
      state.copyWith(
        currentIndex: index,
        position: initialPosition,
        duration: target.duration,
        playing: false,
        status: PlayerStatus.loading,
        activeFailure: null,
        liveStreamTitle: null,
      ),
    );
    final res = await _loadCurrentMode(
      tracks: state.queue,
      targetIndex: index,
      initialPosition: initialPosition,
      generation: generation,
      autoPlay: autoPlay,
    );
    if (res.isSuccess && autoPlay) {
      await _recordPlayIfNeeded(target, completed: false);
    }
    return res;
  }

  /// Toggles shuffle mode.
  Future<void> setShuffleEnabled(bool enabled) async {
    _emit(state.copyWith(shuffleEnabled: enabled));
    if (_usesSingleGaplessQueue) {
      await _activePlayer.setShuffleModeEnabled(enabled);
    }
  }

  /// Sets repeat mode (`off`, `one`, `all`).
  Future<void> setRepeatMode(OrbituneRepeatMode mode) async {
    _emit(state.copyWith(repeatMode: mode));
    if (_usesSingleGaplessQueue) {
      await _activePlayer.setLoopMode(_toEngineLoopMode(mode));
    } else {
      await _activePlayer.setLoopMode(
        mode == OrbituneRepeatMode.one
            ? EngineLoopMode.one
            : EngineLoopMode.off,
      );
    }
  }

  /// Updates playback speed (`0.5x`–`2.0x`).
  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(0.5, 2.0);
    _emit(state.copyWith(speed: clamped));
    await _activePlayer.setSpeed(clamped);
  }

  /// Inserts [track] immediately after the currently playing track (or starts
  /// playback if the queue is empty).
  Future<Result<void>> playNext(Track track) async {
    if (state.queue.isEmpty) {
      return playTrack(track);
    }
    final insertAt = (state.currentIndex + 1).clamp(0, state.queue.length);
    final updated = List<Track>.of(state.queue)..insert(insertAt, track);
    _emit(state.copyWith(queue: List<Track>.unmodifiable(updated)));

    if (_usesSingleGaplessQueue) {
      final resolved = await _resolveWithTimeout(track);
      if (resolved case Success<ResolvedTrackSource>(:final value)) {
        final source = await _sourceBuilder.buildAudioSource(
          track: track,
          resolved: value,
          maxCacheSizeMb: _maxCacheSizeMb,
        );
        if (insertAt <= _gaplessSources.length) {
          _gaplessSources.insert(insertAt, source);
        }
        await _activePlayer.insertAudioSource(insertAt, source);
      }
    }
    return const Result.success(null);
  }

  /// Appends [track] to the end of the queue (or starts playback if empty).
  Future<Result<void>> addToQueue(Track track) async {
    if (state.queue.isEmpty) {
      return playTrack(track);
    }
    final updated = List<Track>.of(state.queue)..add(track);
    _emit(state.copyWith(queue: List<Track>.unmodifiable(updated)));

    if (_usesSingleGaplessQueue) {
      final resolved = await _resolveWithTimeout(track);
      if (resolved case Success<ResolvedTrackSource>(:final value)) {
        final source = await _sourceBuilder.buildAudioSource(
          track: track,
          resolved: value,
          maxCacheSizeMb: _maxCacheSizeMb,
        );
        _gaplessSources.add(source);
        await _activePlayer.addAudioSource(source);
      }
    }
    return const Result.success(null);
  }

  /// Removes the track at [index] from the queue.
  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= state.queue.length) {
      return;
    }
    if (state.queue.length == 1) {
      await clearQueue();
      return;
    }

    final updated = List<Track>.of(state.queue)..removeAt(index);
    final wasCurrent = index == state.currentIndex;
    var nextIndex = state.currentIndex;
    if (index < state.currentIndex) {
      nextIndex -= 1;
    } else if (wasCurrent && nextIndex >= updated.length) {
      nextIndex = updated.length - 1;
    }

    _emit(
      state.copyWith(
        queue: List<Track>.unmodifiable(updated),
        currentIndex: nextIndex,
      ),
    );

    if (_usesSingleGaplessQueue) {
      if (index < _gaplessSources.length) {
        _gaplessSources.removeAt(index);
      }
      await _activePlayer.removeAudioSourceAt(index);
    } else if (wasCurrent) {
      await skipToIndex(nextIndex, autoPlay: state.playing);
    }
  }

  /// Reorders a queued track from [oldIndex] to [newIndex].
  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    if (oldIndex < 0 ||
        oldIndex >= state.queue.length ||
        newIndex < 0 ||
        newIndex >= state.queue.length ||
        oldIndex == newIndex) {
      return;
    }
    final updated = List<Track>.of(state.queue);
    final moved = updated.removeAt(oldIndex);
    updated.insert(newIndex, moved);

    var nextCurrent = state.currentIndex;
    if (oldIndex == state.currentIndex) {
      nextCurrent = newIndex;
    } else if (oldIndex < state.currentIndex &&
        newIndex >= state.currentIndex) {
      nextCurrent -= 1;
    } else if (oldIndex > state.currentIndex &&
        newIndex <= state.currentIndex) {
      nextCurrent += 1;
    }

    _emit(
      state.copyWith(
        queue: List<Track>.unmodifiable(updated),
        currentIndex: nextCurrent,
      ),
    );

    if (_usesSingleGaplessQueue) {
      if (oldIndex < _gaplessSources.length &&
          newIndex < _gaplessSources.length) {
        final movedSource = _gaplessSources.removeAt(oldIndex);
        _gaplessSources.insert(newIndex, movedSource);
      }
      await _activePlayer.moveAudioSource(oldIndex, newIndex);
    }
  }

  /// Stops playback and empties the active queue.
  Future<void> clearQueue() async {
    _loadGeneration++;
    await _cancelCrossfade();
    await _primaryPlayer.stop();
    await _secondaryPlayer.stop();
    await _primaryPlayer.clearAudioSources();
    await _secondaryPlayer.clearAudioSources();
    _lastRecordedTrackId = null;
    _emit(
      state.copyWith(
        queue: const <Track>[],
        currentIndex: -1,
        status: PlayerStatus.idle,
        playing: false,
        position: Duration.zero,
        bufferedPosition: Duration.zero,
        duration: Duration.zero,
        activeFailure: null,
        isReconnecting: false,
        reconnectAttempt: 0,
        liveStreamTitle: null,
        audioSessionId: null,
      ),
    );
  }

  /// Applies `AndroidLoudnessEnhancer` normalization / ReplayGain gain across
  /// both players so crossfades remain level-matched.
  Future<void> applyLoudnessEnhancer({
    required bool enabled,
    required double targetGainDb,
  }) async {
    await _primaryPlayer.setLoudnessEnhancer(
      enabled: enabled,
      targetGainDb: targetGainDb,
    );
    await _secondaryPlayer.setLoudnessEnhancer(
      enabled: enabled,
      targetGainDb: targetGainDb,
    );
  }

  /// Applies `AndroidEqualizer` fallback band gains across both players when
  /// Android API < 28 `DynamicsProcessing` is unavailable.
  Future<void> applyFallbackEqualizer({
    required bool enabled,
    required List<double> bandGainsDb,
  }) async {
    await _primaryPlayer.setFallbackEqualizer(
      enabled: enabled,
      bandGainsDb: bandGainsDb,
    );
    await _secondaryPlayer.setFallbackEqualizer(
      enabled: enabled,
      bandGainsDb: bandGainsDb,
    );
  }

  /// Adjusts output volume temporarily during transient audio-focus ducking.
  Future<void> setDucked(bool ducked) async {
    _ducked = ducked;
    if (!_isCrossfading) {
      await _activePlayer.setVolume(ducked ? 0.25 : 1.0);
    }
  }

  /// Retries loading the currently selected track from its saved position.
  Future<Result<void>> retryActiveTrack() async {
    final track = state.currentTrack;
    if (track == null) {
      return const Result.success(null);
    }
    final generation = ++_loadGeneration;
    return _loadCurrentMode(
      tracks: state.queue,
      targetIndex: state.currentIndex,
      initialPosition: state.position,
      generation: generation,
      autoPlay: true,
    );
  }

  void _maybeStartCrossfade(Duration position) {
    final crossfadeSec = state.crossfadeSeconds;
    if (crossfadeSec <= 0 ||
        _isCrossfading ||
        !state.playing ||
        state.repeatMode == OrbituneRepeatMode.one) {
      return;
    }

    final currentTrack = state.currentTrack;
    if (currentTrack == null || currentTrack.isLiveStream) {
      return;
    }

    final total = state.duration;
    final fadeDuration = _crossfadeDurationBuilder(crossfadeSec);
    if (total <= fadeDuration * 2) {
      return;
    }

    final remaining = total - position;
    if (remaining > fadeDuration || remaining <= Duration.zero) {
      return;
    }

    final nextIndex = _computeNextIndex(ignoreRepeatOne: false);
    if (nextIndex == null || nextIndex == state.currentIndex) {
      return;
    }

    unawaited(_beginCrossfadeTo(nextIndex, fadeDuration));
  }

  Future<void> _beginCrossfadeTo(int nextIndex, Duration fadeDuration) async {
    if (_isCrossfading || _isDisposed) {
      return;
    }
    _isCrossfading = true;
    final nextTrack = state.queue[nextIndex];
    final outgoing = _activePlayer;
    final incoming = _standbyPlayer;

    final resolved = await _resolveWithTimeout(nextTrack);
    if (_isDisposed || !_isCrossfading) {
      return;
    }

    switch (resolved) {
      case FailureResult<ResolvedTrackSource>():
        _isCrossfading = false;
        return;
      case Success<ResolvedTrackSource>(:final value):
        try {
          final source = await _sourceBuilder.buildAudioSource(
            track: nextTrack,
            resolved: value,
            maxCacheSizeMb: _maxCacheSizeMb,
          );
          await incoming.setVolume(0.0);
          await incoming.setSpeed(state.speed);
          await incoming.setAudioSources(<AudioSource>[source]);
          await incoming.play();
        } catch (_) {
          _isCrossfading = false;
          return;
        }
    }

    final totalTicks = max(
      1,
      (fadeDuration.inMilliseconds / _crossfadeTickInterval.inMilliseconds)
          .round(),
    );
    var tick = 0;

    _crossfadeTimer?.cancel();
    _crossfadeTimer = Timer.periodic(_crossfadeTickInterval, (Timer timer) {
      if (_isDisposed || !_isCrossfading) {
        timer.cancel();
        return;
      }

      tick++;
      final linear = (tick / totalTicks).clamp(0.0, 1.0);
      final eased = Curves.easeInOut.transform(linear);
      final targetGain = _ducked ? 0.25 : 1.0;

      unawaited(outgoing.setVolume((1.0 - eased) * targetGain));
      unawaited(incoming.setVolume(eased * targetGain));

      if (tick >= totalTicks) {
        timer.cancel();
        _isCrossfading = false;
        _primaryIsActive = !_primaryIsActive;
        unawaited(outgoing.pause());
        unawaited(outgoing.clearAudioSources());
        unawaited(outgoing.setVolume(1.0));
        _emit(
          state.copyWith(
            currentIndex: nextIndex,
            position: incoming.position,
            duration: incoming.duration ?? nextTrack.duration,
            status: PlayerStatus.ready,
          ),
        );
        unawaited(_recordPlayIfNeeded(nextTrack, completed: false));
      }
    });
  }

  Future<void> _cancelCrossfade() async {
    _crossfadeTimer?.cancel();
    _crossfadeTimer = null;
    if (_isCrossfading) {
      _isCrossfading = false;
      await _standbyPlayer.pause();
      await _standbyPlayer.clearAudioSources();
      await _standbyPlayer.setVolume(1.0);
      await _activePlayer.setVolume(_ducked ? 0.25 : 1.0);
    }
  }

  Future<void> _handleTrackCompleted() async {
    final current = state.currentTrack;
    if (current != null) {
      await _recordPlayIfNeeded(
        current,
        completed: true,
        force: true,
        durationPlayedMs: state.duration.inMilliseconds,
      );
      await _notifyPlayQualified(
        current,
        durationPlayedMs: state.duration.inMilliseconds,
        completed: true,
      );
    }

    if (_usesSingleGaplessQueue) {
      _emit(state.copyWith(playing: false, status: PlayerStatus.completed));
      return;
    }

    final nextIndex = _computeNextIndex(ignoreRepeatOne: false);
    if (nextIndex == null) {
      _emit(state.copyWith(playing: false, status: PlayerStatus.completed));
      return;
    }
    await skipToIndex(nextIndex, autoPlay: true);
  }

  Future<void> _handlePlaybackError(Object error) async {
    final track = state.currentTrack;
    if (track == null) {
      return;
    }
    await _failAndRecoverOrReturn(
      error,
      StackTrace.current,
      track: track,
      resumePosition: state.position,
      autoPlay: true,
    );
  }

  Future<Result<void>> _failAndRecoverOrReturn(
    Object error,
    StackTrace stack, {
    required Track track,
    required Duration resumePosition,
    required bool autoPlay,
  }) async {
    _logger.warning('AudioEngine', 'Playback error on ${track.id}: $error');
    _logger.debug('AudioEngine', stack.toString());

    if (track.isRemoteSource && !_isReconnecting) {
      _isReconnecting = true;
      final generation = _loadGeneration;
      for (
        var attempt = 1;
        attempt <= AppConstants.maxReconnectAttempts;
        attempt++
      ) {
        if (_isDisposed || generation != _loadGeneration) {
          _isReconnecting = false;
          return const Result.success(null);
        }
        _emit(
          state.copyWith(
            isReconnecting: true,
            reconnectAttempt: attempt,
            status: PlayerStatus.buffering,
          ),
        );
        await Future<void>.delayed(_retryDelayBuilder(attempt));
        if (_isDisposed || generation != _loadGeneration) {
          _isReconnecting = false;
          return const Result.success(null);
        }
        if (_maxCacheSizeMb > 0) {
          await _sourceBuilder.invalidateCache(track.id);
        }
        _reportTrackFailure(track);
        final resolved = await _resolveWithTimeout(track, forceRefresh: true);
        if (resolved case Success<ResolvedTrackSource>(:final value)) {
          try {
            final enrichedTrack = _applyResolvedMetadata(
              track,
              value,
              queueIndex: state.currentIndex,
            );
            final source = await _sourceBuilder.buildAudioSource(
              track: enrichedTrack,
              resolved: value,
              maxCacheSizeMb: _maxCacheSizeMb,
            );
            final targetPos = enrichedTrack.isLiveStream
                ? Duration.zero
                : resumePosition;
            Duration? duration;
            if (_usesSingleGaplessQueue &&
                state.queue.length > 1 &&
                _gaplessSources.length == state.queue.length) {
              final idx = state.currentIndex.clamp(0, state.queue.length - 1);
              _unresolvedGaplessIndices.remove(idx);
              _gaplessSources[idx] = source;
              duration = await _activePlayer.setAudioSources(
                _gaplessSources,
                initialIndex: idx,
                initialPosition: targetPos,
              );
            } else {
              duration = await _activePlayer.setAudioSources(
                <AudioSource>[source],
                initialIndex: 0,
                initialPosition: targetPos,
              );
            }
            _isReconnecting = false;
            _emit(
              state.copyWith(
                isReconnecting: false,
                reconnectAttempt: 0,
                status: PlayerStatus.ready,
                duration: duration ?? enrichedTrack.duration,
                activeFailure: null,
              ),
            );
            if (autoPlay) {
              await _activePlayer.play();
            }
            return const Result.success(null);
          } catch (_) {
            // Continue to next exponential retry attempt.
          }
        }
      }
      _isReconnecting = false;
    }

    final failure = error is AppFailure
        ? error
        : NetworkFailure(
            'Playback interrupted. Check your connection and retry.',
            cause: error,
          );
    _emit(
      state.copyWith(
        isReconnecting: false,
        reconnectAttempt: 0,
        playing: false,
        status: PlayerStatus.error,
        activeFailure: failure,
      ),
    );
    return Result.failure(failure);
  }

  int? _computeNextIndex({required bool ignoreRepeatOne}) {
    if (state.queue.isEmpty) {
      return null;
    }
    if (!ignoreRepeatOne && state.repeatMode == OrbituneRepeatMode.one) {
      return state.currentIndex;
    }
    if (state.shuffleEnabled && state.queue.length > 1) {
      var candidate = _random.nextInt(state.queue.length);
      if (candidate == state.currentIndex) {
        candidate = (candidate + 1) % state.queue.length;
      }
      return candidate;
    }
    if (state.currentIndex < state.queue.length - 1) {
      return state.currentIndex + 1;
    }
    if (state.repeatMode == OrbituneRepeatMode.all) {
      return 0;
    }
    return null;
  }

  int _computePreviousIndex() {
    if (state.queue.isEmpty) {
      return -1;
    }
    if (state.currentIndex > 0) {
      return state.currentIndex - 1;
    }
    if (state.repeatMode == OrbituneRepeatMode.all) {
      return state.queue.length - 1;
    }
    return 0;
  }

  EngineLoopMode _toEngineLoopMode(OrbituneRepeatMode mode) => switch (mode) {
    OrbituneRepeatMode.off => EngineLoopMode.off,
    OrbituneRepeatMode.one => EngineLoopMode.one,
    OrbituneRepeatMode.all => EngineLoopMode.all,
  };

  void _maybeQualifyPlayCount(Duration position) {
    final track = state.currentTrack;
    if (track == null ||
        !state.playing ||
        _playCountQualifiedTrackId == track.id) {
      return;
    }
    final playedMs = position.inMilliseconds;
    final totalMs = state.duration.inMilliseconds > 0
        ? state.duration.inMilliseconds
        : track.durationMs;
    final qualified =
        playedMs >= AppConstants.playCountMinListenMs ||
        (totalMs > 0 && playedMs * 2 >= totalMs);
    if (qualified) {
      _playCountQualifiedTrackId = track.id;
      final cb = onTrackPlayQualified;
      if (cb != null) {
        unawaited(cb(track, durationPlayedMs: playedMs, completed: false));
      }
    }
  }

  Future<void> _notifyPlayQualified(
    Track track, {
    required int durationPlayedMs,
    required bool completed,
  }) async {
    if (_playCountQualifiedTrackId == track.id) {
      return;
    }
    _playCountQualifiedTrackId = track.id;
    final cb = onTrackPlayQualified;
    if (cb != null) {
      await cb(track, durationPlayedMs: durationPlayedMs, completed: completed);
    }
  }

  Future<void> _recordPlayIfNeeded(
    Track track, {
    required bool completed,
    bool force = false,
    int? durationPlayedMs,
  }) async {
    final callback = onTrackPlayRecorded;
    if (callback == null) {
      return;
    }
    if (!force && _lastRecordedTrackId == track.id) {
      return;
    }
    if (!completed) {
      _playCountQualifiedTrackId = null;
    }
    _lastRecordedTrackId = track.id;
    await callback(
      track,
      durationPlayedMs: durationPlayedMs ?? 0,
      completed: completed,
    );
  }

  Track _applyResolvedMetadata(
    Track track,
    ResolvedTrackSource resolved, {
    required int queueIndex,
  }) {
    _lastResolvedMeta[track.id] = (
      clientName: resolved.clientName,
      codec: resolved.codec,
    );

    var updated = track;
    if (updated.codec == AudioCodec.unknown &&
        resolved.codec != AudioCodec.unknown) {
      updated = updated.copyWith(codec: resolved.codec);
    }
    final resolvedArtist = resolved.artist?.trim();
    if ((updated.artist.trim().isEmpty || updated.artist == 'Unknown Artist') &&
        resolvedArtist != null &&
        resolvedArtist.isNotEmpty) {
      updated = updated.copyWith(artist: resolvedArtist);
    }
    final resolvedDurationMs = resolved.durationMs;
    if (updated.durationMs <= 0 &&
        resolvedDurationMs != null &&
        resolvedDurationMs > 0) {
      updated = updated.copyWith(durationMs: resolvedDurationMs);
    }

    if (updated != track &&
        queueIndex >= 0 &&
        queueIndex < state.queue.length) {
      final updatedQueue = List<Track>.of(state.queue);
      updatedQueue[queueIndex] = updated;
      _emit(
        state.copyWith(
          queue: List<Track>.unmodifiable(updatedQueue),
          duration: queueIndex == state.currentIndex && updated.durationMs > 0
              ? updated.duration
              : state.duration,
        ),
      );
    }
    return updated;
  }

  void _reportTrackFailure(Track track) {
    final lastMeta = _lastResolvedMeta[track.id];
    _streamResolver.reportStreamFailure(
      track.id,
      clientName: lastMeta?.clientName,
      codec: lastMeta?.codec,
    );
    if (track.externalId != null && track.externalId!.isNotEmpty) {
      _streamResolver.reportStreamFailure(
        track.externalId!,
        clientName: lastMeta?.clientName,
        codec: lastMeta?.codec,
      );
    }
  }

  void _emit(PlaybackStateSnapshot next) {
    if (!_isDisposed) {
      _stateSubject.add(next);
    }
  }

  /// Disposes both players, timers, and subscriptions.
  Future<void> dispose() async {
    _isDisposed = true;
    _crossfadeTimer?.cancel();
    for (final sub in _playerSubs) {
      await sub.cancel();
    }
    await _primaryPlayer.dispose();
    await _secondaryPlayer.dispose();
    await _stateSubject.close();
  }
}
