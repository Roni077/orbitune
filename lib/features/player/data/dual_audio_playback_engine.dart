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

/// Callback notified when stream resolution normalizes or backfills metadata
/// (`artist`, `durationMs`, or `codec`) for a track.
typedef TrackMetadataBackfilledCallback = Future<void> Function(Track track);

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
    this._streamResolutionTimeout = AppConstants.streamResolutionTimeout,
    this.onTrackPlayRecorded,
    this.onTrackPlayQualified,
    this.onTrackMetadataBackfilled,
    Random? random,
  }) : _playerFactory =
           playerFactory ??
           ((BufferProfile profile) =>
               JustAudioEnginePlayer(bufferProfile: profile, logger: _logger)),
       _retryDelayBuilder =
           retryDelayBuilder ??
           ((int attempt) => Duration(seconds: 1 << (attempt - 1))),
       _crossfadeDurationBuilder =
           crossfadeDurationBuilder ??
           ((int seconds) => Duration(seconds: seconds)),
       _random = random ?? Random() {
    _initPlayers();
  }

  final TrackStreamResolver _streamResolver;
  final StreamingSourceBuilder _sourceBuilder;
  final AppLogger _logger;
  final AudioEnginePlayerFactory _playerFactory;
  final Duration Function(int attempt) _retryDelayBuilder;
  final Duration Function(int seconds) _crossfadeDurationBuilder;
  final Duration _crossfadeTickInterval;
  final Duration _streamResolutionTimeout;

  /// Optional callback invoked when a track starts/completes for history logs.
  final TrackPlayRecordedCallback? onTrackPlayRecorded;

  /// Optional callback invoked once a track crosses the listen threshold
  /// (`>= 30s`, `>= 50%`, or completed) to increment SQLite `play_count`.
  final TrackPlayRecordedCallback? onTrackPlayQualified;

  /// Optional callback invoked whenever `_applyResolvedMetadata` normalizes
  /// or backfills `artist`, `durationMs`, or `codec` for a track.
  final TrackMetadataBackfilledCallback? onTrackMetadataBackfilled;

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
  final Map<int, _InFlightGaplessResolve> _resolvingGaplessIndices =
      <int, _InFlightGaplessResolve>{};
  final List<_LoadedGaplessEntry> _loadedGaplessEntries =
      <_LoadedGaplessEntry>[];
  List<Track>? _unshuffledQueue;
  final Set<String> _manualQueueIds = <String>{};
  String? _standbyPreloadedTrackId;
  bool _standbyPreloaded = false;
  final Map<
    String,
    ({String? clientName, AudioCodec codec, bool usedBoundedRanges})
  >
  _lastResolvedMeta =
      <
        String,
        ({String? clientName, AudioCodec codec, bool usedBoundedRanges})
      >{};
  final Set<String> _boundedRangeFallbackIds = <String>{};
  final Map<String, int> _reconnectAttemptsByTrackId = <String, int>{};
  static const int _maxBoundedRangeFallbackIds = 200;
  String? _milestoneTrackId;
  final Set<int> _loggedMilestonesSec = <int>{};
  bool _allowMilestoneReset = false;

  AudioQualityPreference _audioQuality = AudioQualityPreference.high;
  StreamingNetworkMode _networkMode = StreamingNetworkMode.all;
  BufferProfile _bufferProfile = BufferProfile.balanced;
  int _maxCacheSizeMb = AppConstants.defaultMaxCacheSizeMb;
  final Random _random;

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
        _maybeLogPlaybackMilestone(pos);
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
        if (!isActive() ||
            idx == null ||
            !_usesSingleGaplessQueue ||
            _isReconnecting) {
          return;
        }
        final queueIdx = _queueIndexForPlayerIndex(idx);
        if (queueIdx != null &&
            queueIdx >= 0 &&
            queueIdx < state.queue.length &&
            queueIdx != state.currentIndex) {
          _milestoneTrackId = state.queue[queueIdx].id;
          _loggedMilestonesSec.clear();
          _allowMilestoneReset = false;
          _emit(
            state.copyWith(currentIndex: queueIdx, position: Duration.zero),
          );
          unawaited(
            _recordPlayIfNeeded(state.queue[queueIdx], completed: false),
          );
          if (_unresolvedGaplessIndices.isNotEmpty) {
            unawaited(
              _preResolveNextGaplessSources(
                generation: _loadGeneration,
                aroundIndex: queueIdx,
              ),
            );
          }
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
    _resolvingGaplessIndices.clear();
    _manualQueueIds.clear();
    _reconnectAttemptsByTrackId.clear();
    _allowMilestoneReset = false;
    _clearStandbyPreloadMarker();

    List<Track> effectiveTracks;
    int effectiveIndex;
    if (state.shuffleEnabled && tracks.length > 1) {
      _unshuffledQueue = List<Track>.of(tracks);
      final current = tracks[safeIndex];
      final rest = List<Track>.of(tracks)..removeAt(safeIndex);
      rest.shuffle(_random);
      effectiveTracks = List<Track>.unmodifiable(<Track>[current, ...rest]);
      effectiveIndex = 0;
    } else {
      _unshuffledQueue = null;
      effectiveTracks = List<Track>.unmodifiable(tracks);
      effectiveIndex = safeIndex;
    }

    _emit(
      state.copyWith(
        queue: effectiveTracks,
        currentIndex: effectiveIndex,
        position: initialPosition,
        duration: effectiveTracks[effectiveIndex].duration,
        playing: false,
        status: PlayerStatus.loading,
        activeFailure: null,
        isReconnecting: false,
        reconnectAttempt: 0,
        liveStreamTitle: null,
      ),
    );

    final result = await _loadCurrentMode(
      tracks: effectiveTracks,
      targetIndex: effectiveIndex,
      initialPosition: initialPosition,
      generation: generation,
      autoPlay: autoPlay,
    );

    if (result.isSuccess && autoPlay) {
      await _recordPlayIfNeeded(
        effectiveTracks[effectiveIndex],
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

      final targetUseBounded = _shouldForceBoundedRanges(
        targetTrack,
        targetSourceValue,
      );
      targetTrack = _applyResolvedMetadata(
        targetTrack,
        targetSourceValue,
        queueIndex: targetIndex,
        usedBoundedRanges:
            targetSourceValue.requiresBoundedRanges || targetUseBounded,
      );

      final sources = <AudioSource>[];
      final loadedEntries = <_LoadedGaplessEntry>[];
      var playerInitialIndex = 0;
      _unresolvedGaplessIndices.clear();
      _resolvingGaplessIndices.clear();
      _loadedGaplessEntries.clear();
      for (var i = 0; i < tracks.length; i++) {
        if (i == targetIndex) {
          playerInitialIndex = sources.length;
          final source = await _sourceBuilder.buildAudioSource(
            track: targetTrack,
            resolved: targetSourceValue,
            maxCacheSizeMb: _maxCacheSizeMb,
            forceBoundedRanges: targetUseBounded,
          );
          sources.add(source);
          loadedEntries.add(
            _LoadedGaplessEntry(
              queueIndex: i,
              trackId: targetTrack.id,
              source: source,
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
          continue;
        }

        final resolved = await _resolveWithTimeout(item);
        if (generation != _loadGeneration) {
          return const Result.success(null);
        }
        switch (resolved) {
          case Success<ResolvedTrackSource>(:final value):
            final source = await _sourceBuilder.buildAudioSource(
              track: item,
              resolved: value,
              maxCacheSizeMb: _maxCacheSizeMb,
              forceBoundedRanges: _shouldForceBoundedRanges(item, value),
            );
            sources.add(source);
            loadedEntries.add(
              _LoadedGaplessEntry(
                queueIndex: i,
                trackId: item.id,
                source: source,
              ),
            );
          case FailureResult<ResolvedTrackSource>():
            _unresolvedGaplessIndices.add(i);
        }
      }

      try {
        await _activePlayer.setVolume(_ducked ? 0.25 : 1.0);
        await _activePlayer.setSpeed(state.speed);
        await _activePlayer.setLoopMode(_effectivePlayerLoopMode());
        // Orbitune permutes the queue list itself when shuffle is active so
        // visible queue order always matches playback order.
        await _activePlayer.setShuffleModeEnabled(false);
        final duration = await _activePlayer.setAudioSources(
          sources,
          initialIndex: playerInitialIndex,
          initialPosition: initialPosition,
        );
        if (generation != _loadGeneration) {
          return const Result.success(null);
        }
        _loadedGaplessEntries
          ..clear()
          ..addAll(loadedEntries);
        await _reconcileLoadedEntriesWithQueue();
        if (generation != _loadGeneration) {
          return const Result.success(null);
        }
        await _activePlayer.setLoopMode(_effectivePlayerLoopMode());
        _emit(
          state.copyWith(
            duration: duration ?? targetTrack.duration,
            status: PlayerStatus.ready,
            activeFailure: null,
          ),
        );
        if (autoPlay) {
          _logPlaybackMilestone(
            targetTrack,
            milestoneSec: 0,
            pos: initialPosition,
          );
          _startPlaybackFireAndForget(generation: generation);
        }
        if (_unresolvedGaplessIndices.isNotEmpty) {
          unawaited(
            _preResolveNextGaplessSources(
              generation: generation,
              aroundIndex: state.currentIndex,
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
        final useBounded = _shouldForceBoundedRanges(targetTrack, value);
        targetTrack = _applyResolvedMetadata(
          targetTrack,
          value,
          queueIndex: targetIndex,
          usedBoundedRanges: value.requiresBoundedRanges || useBounded,
        );
        try {
          final source = await _sourceBuilder.buildAudioSource(
            track: targetTrack,
            resolved: value,
            maxCacheSizeMb: _maxCacheSizeMb,
            forceBoundedRanges: useBounded,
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
            _logPlaybackMilestone(
              targetTrack,
              milestoneSec: 0,
              pos: initialPosition,
            );
            _startPlaybackFireAndForget(generation: generation);
            unawaited(_preloadStandbyNext(generation: generation));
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
          state.status == PlayerStatus.loading ||
          !_unresolvedGaplessIndices.contains(index) ||
          index >= state.queue.length) {
        continue;
      }
      final res = await _resolveAndInsertGaplessIndex(
        index,
        generation: generation,
      );
      if (res.isFailure) {
        break;
      }
    }
  }

  Future<Result<void>> _resolveAndInsertGaplessIndex(
    int index, {
    required int generation,
    bool awaitInFlight = false,
  }) async {
    if (index < 0 || index >= state.queue.length) {
      return const Result.success(null);
    }
    if (_playerIndexForQueueIndex(index) != null) {
      _unresolvedGaplessIndices.remove(index);
      return const Result.success(null);
    }
    final inFlight = _resolvingGaplessIndices[index];
    if (inFlight != null) {
      return awaitInFlight ? inFlight.future : const Result.success(null);
    }
    final token = Object();
    final completer = Completer<Result<void>>();
    _resolvingGaplessIndices[index] = (token: token, future: completer.future);
    try {
      final result = await _runResolveAndInsertGaplessIndex(
        index,
        generation: generation,
      );
      completer.complete(result);
      return result;
    } catch (error, stack) {
      completer.completeError(error, stack);
      rethrow;
    } finally {
      _resolvingGaplessIndices.removeWhere(
        (_, _InFlightGaplessResolve entry) => identical(entry.token, token),
      );
    }
  }

  Future<Result<void>> _runResolveAndInsertGaplessIndex(
    int index, {
    required int generation,
  }) async {
    if (index < 0 || index >= state.queue.length) {
      return const Result.success(null);
    }
    if (_playerIndexForQueueIndex(index) != null) {
      _unresolvedGaplessIndices.remove(index);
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
        final currentIdx = _findUnresolvedQueueIndex(index, track.id);
        if (currentIdx == null) {
          return const Result.success(null);
        }
        final useBounded = _shouldForceBoundedRanges(track, value);
        final updatedTrack = _applyResolvedMetadata(
          state.queue[currentIdx],
          value,
          queueIndex: currentIdx,
          usedBoundedRanges: value.requiresBoundedRanges || useBounded,
        );
        final source = await _sourceBuilder.buildAudioSource(
          track: updatedTrack,
          resolved: value,
          maxCacheSizeMb: _maxCacheSizeMb,
          forceBoundedRanges: useBounded,
        );
        if (_isDisposed ||
            generation != _loadGeneration ||
            !_usesSingleGaplessQueue ||
            (state.status == PlayerStatus.loading &&
                currentIdx != state.currentIndex)) {
          return const Result.success(null);
        }
        final insertIdx = _findUnresolvedQueueIndex(
          currentIdx,
          updatedTrack.id,
        );
        if (insertIdx == null) {
          return const Result.success(null);
        }
        final insertSlot = _playerInsertSlotForQueueIndex(insertIdx);
        _unresolvedGaplessIndices.remove(insertIdx);
        _loadedGaplessEntries.insert(
          insertSlot,
          _LoadedGaplessEntry(
            queueIndex: insertIdx,
            trackId: updatedTrack.id,
            source: source,
          ),
        );
        await _activePlayer.insertAudioSource(insertSlot, source);
        if (_unresolvedGaplessIndices.isEmpty &&
            state.repeatMode == OrbituneRepeatMode.all) {
          await _activePlayer.setLoopMode(EngineLoopMode.all);
        }
        return const Result.success(null);
    }
  }

  int? _findUnresolvedQueueIndex(int preferredIndex, String trackId) {
    if (preferredIndex >= 0 &&
        preferredIndex < state.queue.length &&
        state.queue[preferredIndex].id == trackId &&
        _playerIndexForQueueIndex(preferredIndex) == null) {
      return preferredIndex;
    }
    for (var i = 0; i < state.queue.length; i++) {
      if (state.queue[i].id == trackId &&
          _playerIndexForQueueIndex(i) == null) {
        return i;
      }
    }
    return null;
  }

  Future<Result<ResolvedTrackSource>> _resolveWithTimeout(
    Track track, {
    bool forceRefresh = false,
  }) async {
    var timedOut = false;
    final generation = _loadGeneration;
    try {
      return await _streamResolver
          .resolve(
            track,
            quality: _audioQuality,
            networkMode: _networkMode,
            forceRefresh: forceRefresh,
            isCancelled: () =>
                timedOut || _isDisposed || generation != _loadGeneration,
          )
          .timeout(_streamResolutionTimeout);
    } on TimeoutException catch (error, stack) {
      timedOut = true;
      _logger.warning(
        'AudioEngine',
        'Stream resolution timed out for ${track.id} '
            '(forceRefresh=$forceRefresh).',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        NetworkFailure('Stream connection timed out.', cause: error),
      );
    } catch (error, stack) {
      _logger.warning(
        'AudioEngine',
        'Stream resolution failed unexpectedly for ${track.id} '
            '(forceRefresh=$forceRefresh): $error',
        error: error,
        stackTrace: stack,
      );
      return Result.failure(
        UnexpectedFailure('Could not prepare audio stream.', cause: error),
      );
    }
  }

  /// Starts playback without awaiting `just_audio`'s `play()` future, which
  /// only completes on pause/stop/EOF on real devices.
  void _startPlaybackFireAndForget({int? generation}) {
    final activeGeneration = generation ?? _loadGeneration;
    unawaited(
      _activePlayer.play().catchError((Object error, StackTrace stack) {
        if (_isDisposed || activeGeneration != _loadGeneration) {
          return;
        }
        unawaited(_handlePlaybackError(error));
      }),
    );
  }

  int? _queueIndexForPlayerIndex(int playerIndex) {
    if (playerIndex < 0 || playerIndex >= _loadedGaplessEntries.length) {
      return null;
    }
    return _loadedGaplessEntries[playerIndex].queueIndex;
  }

  int? _playerIndexForQueueIndex(int queueIndex) {
    for (var i = 0; i < _loadedGaplessEntries.length; i++) {
      if (_loadedGaplessEntries[i].queueIndex == queueIndex) {
        return i;
      }
    }
    return null;
  }

  int _playerInsertSlotForQueueIndex(int queueIndex) {
    for (var i = 0; i < _loadedGaplessEntries.length; i++) {
      if (_loadedGaplessEntries[i].queueIndex >= queueIndex) {
        return i;
      }
    }
    return _loadedGaplessEntries.length;
  }

  EngineLoopMode _effectivePlayerLoopMode() {
    if (_usesSingleGaplessQueue &&
        state.repeatMode == OrbituneRepeatMode.all &&
        _unresolvedGaplessIndices.isNotEmpty) {
      return EngineLoopMode.off;
    }
    return _toEngineLoopMode(state.repeatMode);
  }

  Future<void> _reconcileLoadedEntriesWithQueue() async {
    final queue = state.queue;
    final usedQueueIndices = <int>{};
    final removedPlayerSlots = <int>[];

    for (var slot = 0; slot < _loadedGaplessEntries.length; slot++) {
      final entry = _loadedGaplessEntries[slot];
      var matched = -1;
      if (entry.queueIndex >= 0 &&
          entry.queueIndex < queue.length &&
          !usedQueueIndices.contains(entry.queueIndex) &&
          queue[entry.queueIndex].id == entry.trackId) {
        matched = entry.queueIndex;
      } else {
        for (var qi = 0; qi < queue.length; qi++) {
          if (!usedQueueIndices.contains(qi) && queue[qi].id == entry.trackId) {
            matched = qi;
            break;
          }
        }
      }
      if (matched == -1) {
        removedPlayerSlots.add(slot);
      } else {
        entry.queueIndex = matched;
        usedQueueIndices.add(matched);
      }
    }

    for (var i = removedPlayerSlots.length - 1; i >= 0; i--) {
      final slot = removedPlayerSlots[i];
      _loadedGaplessEntries.removeAt(slot);
      await _activePlayer.removeAudioSourceAt(slot);
    }

    await _sortLoadedEntriesByQueueIndex();

    _unresolvedGaplessIndices
      ..clear()
      ..addAll(<int>[
        for (var qi = 0; qi < queue.length; qi++)
          if (!usedQueueIndices.contains(qi)) qi,
      ]);
    _resolvingGaplessIndices.clear();
  }

  Future<void> _sortLoadedEntriesByQueueIndex() async {
    for (var i = 0; i < _loadedGaplessEntries.length; i++) {
      var minSlot = i;
      for (var j = i + 1; j < _loadedGaplessEntries.length; j++) {
        if (_loadedGaplessEntries[j].queueIndex <
            _loadedGaplessEntries[minSlot].queueIndex) {
          minSlot = j;
        }
      }
      if (minSlot != i) {
        final moved = _loadedGaplessEntries.removeAt(minSlot);
        _loadedGaplessEntries.insert(i, moved);
        await _activePlayer.moveAudioSource(minSlot, i);
      }
    }
  }

  void _shiftLoadedEntriesOnInsert(int insertAt) {
    for (final entry in _loadedGaplessEntries) {
      if (entry.queueIndex >= insertAt) {
        entry.queueIndex += 1;
      }
    }
  }

  void _shiftLoadedEntriesOnRemove(int removedAt) {
    for (final entry in _loadedGaplessEntries) {
      if (entry.queueIndex > removedAt) {
        entry.queueIndex -= 1;
      }
    }
  }

  void _shiftLoadedEntriesOnMove(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) {
      return;
    }
    for (final entry in _loadedGaplessEntries) {
      final idx = entry.queueIndex;
      if (idx == oldIndex) {
        entry.queueIndex = newIndex;
      } else if (oldIndex < idx && newIndex >= idx) {
        entry.queueIndex = idx - 1;
      } else if (oldIndex > idx && newIndex <= idx) {
        entry.queueIndex = idx + 1;
      }
    }
  }

  void _shiftUnresolvedOnInsert(int insertAt) {
    if (_unresolvedGaplessIndices.isNotEmpty) {
      final shifted = <int>{
        for (final idx in _unresolvedGaplessIndices)
          idx >= insertAt ? idx + 1 : idx,
      };
      _unresolvedGaplessIndices
        ..clear()
        ..addAll(shifted);
    }
    if (_resolvingGaplessIndices.isNotEmpty) {
      final shifted = <int, _InFlightGaplessResolve>{
        for (final entry in _resolvingGaplessIndices.entries)
          (entry.key >= insertAt ? entry.key + 1 : entry.key): entry.value,
      };
      _resolvingGaplessIndices
        ..clear()
        ..addAll(shifted);
    }
  }

  void _shiftUnresolvedOnRemove(int removedAt) {
    if (_unresolvedGaplessIndices.isNotEmpty) {
      final shifted = <int>{
        for (final idx in _unresolvedGaplessIndices)
          if (idx < removedAt) idx else if (idx > removedAt) idx - 1,
      };
      _unresolvedGaplessIndices
        ..clear()
        ..addAll(shifted);
    }
    if (_resolvingGaplessIndices.isNotEmpty) {
      final shifted = <int, _InFlightGaplessResolve>{
        for (final entry in _resolvingGaplessIndices.entries)
          if (entry.key < removedAt)
            entry.key: entry.value
          else if (entry.key > removedAt)
            (entry.key - 1): entry.value,
      };
      _resolvingGaplessIndices
        ..clear()
        ..addAll(shifted);
    }
  }

  void _shiftUnresolvedOnMove(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) {
      return;
    }
    int remapIndex(int idx) {
      if (idx == oldIndex) {
        return newIndex;
      } else if (oldIndex < idx && newIndex >= idx) {
        return idx - 1;
      } else if (oldIndex > idx && newIndex <= idx) {
        return idx + 1;
      }
      return idx;
    }

    if (_unresolvedGaplessIndices.isNotEmpty) {
      final shifted = <int>{
        for (final idx in _unresolvedGaplessIndices) remapIndex(idx),
      };
      _unresolvedGaplessIndices
        ..clear()
        ..addAll(shifted);
    }
    if (_resolvingGaplessIndices.isNotEmpty) {
      final shifted = <int, _InFlightGaplessResolve>{
        for (final entry in _resolvingGaplessIndices.entries)
          remapIndex(entry.key): entry.value,
      };
      _resolvingGaplessIndices
        ..clear()
        ..addAll(shifted);
    }
  }

  void _clearStandbyPreloadMarker() {
    _standbyPreloaded = false;
    _standbyPreloadedTrackId = null;
  }

  /// Resolves and loads the next track onto the standby player (muted) when in
  /// crossfade/single-source mode so skips and crossfades start instantaneously.
  Future<void> _preloadStandbyNext({required int generation}) async {
    if (_isDisposed ||
        generation != _loadGeneration ||
        _usesSingleGaplessQueue ||
        _isCrossfading) {
      return;
    }
    final current = state.currentTrack;
    if (current == null || current.isLiveStream) {
      return;
    }
    final nextIndex = _computeNextIndex(ignoreRepeatOne: false);
    if (nextIndex == null || nextIndex == state.currentIndex) {
      return;
    }
    final nextTrack = state.queue[nextIndex];
    if (_standbyPreloaded && _standbyPreloadedTrackId == nextTrack.id) {
      return;
    }

    final resolved = await _resolveWithTimeout(nextTrack);
    if (_isDisposed ||
        generation != _loadGeneration ||
        _usesSingleGaplessQueue ||
        _isCrossfading) {
      return;
    }
    final currentNextIndex = _computeNextIndex(ignoreRepeatOne: false);
    if (currentNextIndex == null ||
        currentNextIndex >= state.queue.length ||
        state.queue[currentNextIndex].id != nextTrack.id) {
      return;
    }
    if (resolved case Success<ResolvedTrackSource>(:final value)) {
      try {
        final useBounded = _shouldForceBoundedRanges(nextTrack, value);
        final enriched = _applyResolvedMetadata(
          nextTrack,
          value,
          queueIndex: currentNextIndex,
          usedBoundedRanges: value.requiresBoundedRanges || useBounded,
        );
        final source = await _sourceBuilder.buildAudioSource(
          track: enriched,
          resolved: value,
          maxCacheSizeMb: _maxCacheSizeMb,
          forceBoundedRanges: useBounded,
        );
        if (_isDisposed || generation != _loadGeneration || _isCrossfading) {
          return;
        }
        await _standbyPlayer.setVolume(0.0);
        await _standbyPlayer.setSpeed(state.speed);
        await _standbyPlayer.setAudioSources(
          <AudioSource>[source],
          initialIndex: 0,
          initialPosition: Duration.zero,
        );
        _standbyPreloaded = true;
        _standbyPreloadedTrackId = nextTrack.id;
      } catch (error, stack) {
        _logger.warning(
          'AudioEngine',
          'Standby preload failed for ${nextTrack.id}: $error',
          error: error,
          stackTrace: stack,
        );
        _clearStandbyPreloadMarker();
      }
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
    _startPlaybackFireAndForget();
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
    _clearStandbyPreloadMarker();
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
    _clearStandbyPreloadMarker();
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
    _allowMilestoneReset = clamped <= const Duration(seconds: 1);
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
    if (state.currentTrack?.id != target.id) {
      _reconnectAttemptsByTrackId.remove(target.id);
    }

    if (_usesSingleGaplessQueue && state.status != PlayerStatus.error) {
      final generation = _loadGeneration;
      var playerSlot = _playerIndexForQueueIndex(index);
      if (playerSlot == null) {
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
        final swapRes = await _resolveAndInsertGaplessIndex(
          index,
          generation: generation,
          awaitInFlight: true,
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
        playerSlot = _playerIndexForQueueIndex(index);
        if (playerSlot == null) {
          return _loadCurrentMode(
            tracks: state.queue,
            targetIndex: index,
            initialPosition: initialPosition,
            generation: generation,
            autoPlay: autoPlay,
          );
        }
        _emit(state.copyWith(status: PlayerStatus.ready));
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
      await _activePlayer.seek(initialPosition, index: playerSlot);
      if (autoPlay && !state.playing) {
        _startPlaybackFireAndForget(generation: generation);
      }
      if (_unresolvedGaplessIndices.isNotEmpty) {
        unawaited(
          _preResolveNextGaplessSources(
            generation: generation,
            aroundIndex: index,
          ),
        );
      }
      await _recordPlayIfNeeded(target, completed: false);
      return const Result.success(null);
    }

    // Reuse preloaded standby player in single/crossfade mode when skipping to
    // the already-buffered next track.
    if (_standbyPreloaded &&
        _standbyPreloadedTrackId == target.id &&
        state.status != PlayerStatus.error) {
      final generation = ++_loadGeneration;
      final outgoing = _activePlayer;
      final incoming = _standbyPlayer;
      _clearStandbyPreloadMarker();
      _primaryIsActive = !_primaryIsActive;
      await incoming.setVolume(_ducked ? 0.25 : 1.0);
      await incoming.setSpeed(state.speed);
      await incoming.setLoopMode(
        state.repeatMode == OrbituneRepeatMode.one
            ? EngineLoopMode.one
            : EngineLoopMode.off,
      );
      if (initialPosition > Duration.zero) {
        await incoming.seek(initialPosition);
      }
      unawaited(outgoing.pause());
      unawaited(outgoing.clearAudioSources());
      _emit(
        state.copyWith(
          currentIndex: index,
          position: initialPosition,
          duration: incoming.duration ?? target.duration,
          status: PlayerStatus.ready,
          activeFailure: null,
          liveStreamTitle: null,
        ),
      );
      if (autoPlay) {
        _startPlaybackFireAndForget(generation: generation);
        unawaited(_preloadStandbyNext(generation: generation));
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

  /// Toggles shuffle mode by permuting the visible queue itself (current
  /// track first, unplayed manual `playNext` items next, remaining tracks
  /// shuffled) and restoring the original order when disabled.
  Future<void> setShuffleEnabled(bool enabled) async {
    final wasEnabled = state.shuffleEnabled;
    if (enabled == wasEnabled) {
      return;
    }

    if (state.queue.length < 2 ||
        state.currentIndex < 0 ||
        state.currentIndex >= state.queue.length) {
      if (!enabled) {
        _unshuffledQueue = null;
      } else {
        _unshuffledQueue = List<Track>.of(state.queue);
      }
      _emit(state.copyWith(shuffleEnabled: enabled));
      return;
    }

    final oldQueue = state.queue;
    final current = oldQueue[state.currentIndex];
    final unplayedManual = <Track>[
      for (var i = state.currentIndex + 1; i < oldQueue.length; i++)
        if (_manualQueueIds.contains(oldQueue[i].id)) oldQueue[i],
    ];
    final unplayedManualIds = unplayedManual.map((Track t) => t.id).toSet();

    late final List<Track> nextQueue;
    late final int nextCurrentIndex;

    if (enabled) {
      _unshuffledQueue = List<Track>.of(oldQueue);
      final rest = <Track>[];
      for (var i = 0; i < oldQueue.length; i++) {
        if (i == state.currentIndex) continue;
        final item = oldQueue[i];
        if (unplayedManualIds.contains(item.id)) continue;
        rest.add(item);
      }
      rest.shuffle(_random);
      nextQueue = <Track>[current, ...unplayedManual, ...rest];
      nextCurrentIndex = 0;
    } else {
      final original = _unshuffledQueue;
      _unshuffledQueue = null;
      if (original == null || original.isEmpty) {
        _emit(state.copyWith(shuffleEnabled: false));
        return;
      }
      final available = List<Track>.of(oldQueue);
      final restored = <Track>[];
      for (final orig in original) {
        if (unplayedManualIds.contains(orig.id)) continue;
        final matchIdx = available.indexWhere((Track t) => t.id == orig.id);
        if (matchIdx != -1) {
          restored.add(available.removeAt(matchIdx));
        }
      }
      // Append any non-manual tracks added while shuffle was enabled.
      for (final leftover in available) {
        if (!unplayedManualIds.contains(leftover.id)) {
          restored.add(leftover);
        }
      }
      var curIdx = restored.indexWhere((Track t) => t.id == current.id);
      if (curIdx == -1) {
        restored.insert(0, current);
        curIdx = 0;
      }
      if (unplayedManual.isNotEmpty) {
        restored.insertAll(curIdx + 1, unplayedManual);
      }
      nextQueue = restored;
      nextCurrentIndex = curIdx;
    }

    _emit(
      state.copyWith(
        queue: List<Track>.unmodifiable(nextQueue),
        currentIndex: nextCurrentIndex,
        shuffleEnabled: enabled,
      ),
    );

    if (_usesSingleGaplessQueue) {
      await _activePlayer.setShuffleModeEnabled(false);
      await _syncGaplessSourcesToOrder(oldQueue, nextQueue);
    } else {
      _clearStandbyPreloadMarker();
      unawaited(_preloadStandbyNext(generation: _loadGeneration));
    }
  }

  Future<void> _syncGaplessSourcesToOrder(
    List<Track> oldQueue,
    List<Track> newQueue,
  ) async {
    if (oldQueue.length != newQueue.length || _loadedGaplessEntries.isEmpty) {
      return;
    }
    final usedNewIndices = <int>{};
    for (final entry in _loadedGaplessEntries) {
      var matched = -1;
      for (var i = 0; i < newQueue.length; i++) {
        if (!usedNewIndices.contains(i) && newQueue[i].id == entry.trackId) {
          matched = i;
          break;
        }
      }
      if (matched != -1) {
        entry.queueIndex = matched;
        usedNewIndices.add(matched);
      }
    }
    await _sortLoadedEntriesByQueueIndex();
    _unresolvedGaplessIndices
      ..clear()
      ..addAll(<int>[
        for (var i = 0; i < newQueue.length; i++)
          if (!usedNewIndices.contains(i)) i,
      ]);
    if (_resolvingGaplessIndices.isNotEmpty) {
      final remapped = <int, _InFlightGaplessResolve>{};
      final usedResolvingIndices = <int>{};
      for (final entry in _resolvingGaplessIndices.entries) {
        final oldIdx = entry.key;
        if (oldIdx < 0 || oldIdx >= oldQueue.length) {
          continue;
        }
        final trackId = oldQueue[oldIdx].id;
        for (var i = 0; i < newQueue.length; i++) {
          if (!usedResolvingIndices.contains(i) &&
              !usedNewIndices.contains(i) &&
              newQueue[i].id == trackId) {
            remapped[i] = entry.value;
            usedResolvingIndices.add(i);
            break;
          }
        }
      }
      _resolvingGaplessIndices
        ..clear()
        ..addAll(remapped);
    }
  }

  /// Sets repeat mode (`off`, `one`, `all`).
  Future<void> setRepeatMode(OrbituneRepeatMode mode) async {
    _emit(state.copyWith(repeatMode: mode));
    if (_usesSingleGaplessQueue) {
      await _activePlayer.setLoopMode(_effectivePlayerLoopMode());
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
  /// playback if the queue is empty) without blocking on stream resolution.
  ///
  /// If an unplayed or already-queued copy of [track] exists at another
  /// index, it is moved immediately after the current track instead of
  /// duplicating it.
  Future<Result<void>> playNext(Track track) async {
    if (state.queue.isEmpty) {
      return playTrack(track);
    }
    final existingIdx = state.queue.indexWhere((Track t) => t.id == track.id);
    if (existingIdx == state.currentIndex) {
      return const Result.success(null);
    }

    _manualQueueIds.add(track.id);

    if (existingIdx != -1) {
      final targetIndex = existingIdx < state.currentIndex
          ? state.currentIndex
          : (state.currentIndex + 1).clamp(0, state.queue.length - 1);
      await reorderQueue(existingIdx, targetIndex);
      if (_unshuffledQueue != null) {
        _insertPlayNextIntoUnshuffled(track);
      }
      return const Result.success(null);
    }

    final insertAt = (state.currentIndex + 1).clamp(0, state.queue.length);
    final updated = List<Track>.of(state.queue)..insert(insertAt, track);
    _emit(state.copyWith(queue: List<Track>.unmodifiable(updated)));
    if (_unshuffledQueue != null) {
      _insertPlayNextIntoUnshuffled(track);
    }

    if (_usesSingleGaplessQueue) {
      _shiftUnresolvedOnInsert(insertAt);
      _unresolvedGaplessIndices.add(insertAt);
      if (state.status != PlayerStatus.loading) {
        _shiftLoadedEntriesOnInsert(insertAt);
        if (state.repeatMode == OrbituneRepeatMode.all) {
          await _activePlayer.setLoopMode(_effectivePlayerLoopMode());
        }
        if (track.sourceType != TrackSourceType.youtubeMusic) {
          await _resolveAndInsertGaplessIndex(
            insertAt,
            generation: _loadGeneration,
          );
        } else {
          unawaited(
            _preResolveNextGaplessSources(
              generation: _loadGeneration,
              aroundIndex: state.currentIndex,
            ),
          );
        }
      }
    } else {
      _clearStandbyPreloadMarker();
      unawaited(_preloadStandbyNext(generation: _loadGeneration));
    }
    return const Result.success(null);
  }

  void _insertPlayNextIntoUnshuffled(Track track) {
    final original = _unshuffledQueue;
    if (original == null) return;
    final currentId = state.currentTrack?.id;
    original.removeWhere((Track t) => t.id == track.id && t.id != currentId);
    final anchor = currentId == null
        ? -1
        : original.indexWhere((Track t) => t.id == currentId);
    final insertAt = anchor == -1 ? original.length : anchor + 1;
    original.insert(insertAt, track);
  }

  /// Appends [track] to the end of the queue (or starts playback if empty)
  /// without blocking on stream resolution.
  Future<Result<void>> addToQueue(
    Track track, {
    bool isAutoplay = false,
  }) async {
    if (state.queue.isEmpty) {
      return playTrack(track);
    }
    if (!isAutoplay) {
      _manualQueueIds.add(track.id);
    }
    final insertAt = state.queue.length;
    final updated = List<Track>.of(state.queue)..add(track);
    _emit(state.copyWith(queue: List<Track>.unmodifiable(updated)));
    _unshuffledQueue?.add(track);

    if (_usesSingleGaplessQueue) {
      _unresolvedGaplessIndices.add(insertAt);
      if (state.status != PlayerStatus.loading) {
        if (state.repeatMode == OrbituneRepeatMode.all) {
          await _activePlayer.setLoopMode(_effectivePlayerLoopMode());
        }
        if (track.sourceType != TrackSourceType.youtubeMusic) {
          await _resolveAndInsertGaplessIndex(
            insertAt,
            generation: _loadGeneration,
          );
        } else if (insertAt <= state.currentIndex + 2) {
          unawaited(
            _preResolveNextGaplessSources(
              generation: _loadGeneration,
              aroundIndex: state.currentIndex,
            ),
          );
        }
      }
    } else if (insertAt == state.currentIndex + 1) {
      unawaited(_preloadStandbyNext(generation: _loadGeneration));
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

    final updated = List<Track>.of(state.queue);
    final removed = updated.removeAt(index);
    if (!updated.any((Track t) => t.id == removed.id)) {
      _manualQueueIds.remove(removed.id);
      _unshuffledQueue?.removeWhere((Track t) => t.id == removed.id);
    }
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
      final playerSlot = _playerIndexForQueueIndex(index);
      _shiftUnresolvedOnRemove(index);
      _shiftLoadedEntriesOnRemove(index);
      if (playerSlot != null) {
        _loadedGaplessEntries.removeAt(playerSlot);
        if (_loadedGaplessEntries.isEmpty && updated.isNotEmpty) {
          final generation = ++_loadGeneration;
          await _loadCurrentMode(
            tracks: updated,
            targetIndex: nextIndex,
            initialPosition: Duration.zero,
            generation: generation,
            autoPlay: state.playing,
          );
        } else {
          await _activePlayer.removeAudioSourceAt(playerSlot);
          if (_unresolvedGaplessIndices.isEmpty &&
              state.repeatMode == OrbituneRepeatMode.all) {
            await _activePlayer.setLoopMode(EngineLoopMode.all);
          }
        }
      } else if (wasCurrent) {
        await skipToIndex(nextIndex, autoPlay: state.playing);
      }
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
      _shiftUnresolvedOnMove(oldIndex, newIndex);
      _shiftLoadedEntriesOnMove(oldIndex, newIndex);
      await _sortLoadedEntriesByQueueIndex();
    }
  }

  /// Stops playback and empties the active queue.
  Future<void> clearQueue() async {
    _loadGeneration++;
    await _cancelCrossfade();
    _clearStandbyPreloadMarker();
    _unresolvedGaplessIndices.clear();
    _resolvingGaplessIndices.clear();
    _loadedGaplessEntries.clear();
    _unshuffledQueue = null;
    _manualQueueIds.clear();
    _reconnectAttemptsByTrackId.clear();
    _milestoneTrackId = null;
    _loggedMilestonesSec.clear();
    _allowMilestoneReset = false;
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
    _reconnectAttemptsByTrackId.remove(track.id);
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
    final usingPreloaded =
        _standbyPreloaded && _standbyPreloadedTrackId == nextTrack.id;

    if (usingPreloaded) {
      _clearStandbyPreloadMarker();
      try {
        await incoming.setVolume(0.0);
        await incoming.setSpeed(state.speed);
        unawaited(incoming.play());
      } catch (error, stack) {
        _logger.warning(
          'AudioEngine',
          'Crossfade start failed (preloaded) for ${nextTrack.id}: $error',
          error: error,
          stackTrace: stack,
        );
        _isCrossfading = false;
        return;
      }
    } else {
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
            final useBounded = _shouldForceBoundedRanges(nextTrack, value);
            final source = await _sourceBuilder.buildAudioSource(
              track: nextTrack,
              resolved: value,
              maxCacheSizeMb: _maxCacheSizeMb,
              forceBoundedRanges: useBounded,
            );
            await incoming.setVolume(0.0);
            await incoming.setSpeed(state.speed);
            await incoming.setAudioSources(<AudioSource>[source]);
            unawaited(incoming.play());
          } catch (error, stack) {
            _logger.warning(
              'AudioEngine',
              'Crossfade start failed (fresh resolve) for ${nextTrack.id}: $error',
              error: error,
              stackTrace: stack,
            );
            _isCrossfading = false;
            return;
          }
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
        unawaited(_preloadStandbyNext(generation: _loadGeneration));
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
      final isLive = current.isLiveStream;
      final dur = state.duration;
      final pos = state.position;
      final endedEarly =
          !isLive &&
          dur > Duration.zero &&
          (dur - pos) > const Duration(seconds: 2);
      final endedUnplayed =
          !isLive && dur <= Duration.zero && pos <= Duration.zero;
      final meta = _lastResolvedMeta[current.id];
      if (endedEarly || endedUnplayed) {
        _logger.warning(
          'AudioEngine',
          'Abnormal EOF on ${current.id}: posMs=${pos.inMilliseconds} '
              'durMs=${dur.inMilliseconds} isLive=$isLive '
              'endedEarly=$endedEarly endedUnplayed=$endedUnplayed '
              'client=${meta?.clientName ?? "<none>"} '
              'codec=${meta?.codec.name ?? current.codec.name}',
        );
        await _handlePlaybackError(
          const NetworkFailure('Audio stream ended prematurely.'),
        );
        return;
      }

      _reconnectAttemptsByTrackId.remove(current.id);
      _logger.info(
        'AudioEngine',
        'Playback milestone completed trackId=${current.id} '
            'posMs=${pos.inMilliseconds} durMs=${dur.inMilliseconds} '
            'bufferedMs=${state.bufferedPosition.inMilliseconds} '
            'isLive=$isLive '
            'client=${meta?.clientName ?? "<none>"} '
            'codec=${meta?.codec.name ?? current.codec.name} '
            'transport=${meta?.usedBoundedRanges == true ? "boundedRange" : "directUri"}',
      );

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

    if (state.repeatMode == OrbituneRepeatMode.one) {
      _allowMilestoneReset = true;
    }

    if (_usesSingleGaplessQueue) {
      final nextIndex = _computeNextIndex(ignoreRepeatOne: false);
      if (nextIndex != null &&
          nextIndex != state.currentIndex &&
          _playerIndexForQueueIndex(nextIndex) == null) {
        await skipToIndex(nextIndex, autoPlay: true);
        return;
      }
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
    if (error is EnginePlaybackException &&
        error.index != null &&
        _usesSingleGaplessQueue) {
      final errorQueueIndex = _queueIndexForPlayerIndex(error.index!);
      final isAdjacentLoaded =
          errorQueueIndex != null && errorQueueIndex != state.currentIndex;
      final isUnresolvedIndex =
          errorQueueIndex == null &&
          _unresolvedGaplessIndices.contains(error.index!);
      if (isAdjacentLoaded || isUnresolvedIndex) {
        _logger.warning(
          'AudioEngine',
          'Ignoring non-active playback error '
              'code=${error.code} playerIndex=${error.index} '
              'queueIndex=$errorQueueIndex currentIndex=${state.currentIndex} '
              'state=${error.processingState.name} message=${error.message}',
        );
        if (isAdjacentLoaded) {
          final slot = error.index!;
          if (slot >= 0 && slot < _loadedGaplessEntries.length) {
            _loadedGaplessEntries.removeAt(slot);
            _unresolvedGaplessIndices.add(errorQueueIndex);
            try {
              await _activePlayer.removeAudioSourceAt(slot);
            } catch (removeError) {
              _logger.debug(
                'AudioEngine',
                'Failed removing errored adjacent source at slot=$slot: '
                    '$removeError',
              );
            }
          }
        }
        final retryIndex = errorQueueIndex ?? error.index!;
        if (_unresolvedGaplessIndices.contains(retryIndex) &&
            retryIndex != state.currentIndex &&
            retryIndex < state.queue.length) {
          unawaited(
            _resolveAndInsertGaplessIndex(
              retryIndex,
              generation: _loadGeneration,
            ),
          );
        }
        return;
      }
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
    var lastError = error;
    final initialMeta = _lastResolvedMeta[track.id];
    _logger.warning(
      'AudioEngine',
      'Playback error trackId=${track.id} '
          '${_formatPlaybackErrorDetails(error, track, initialMeta, resumePosition, _reconnectAttemptsByTrackId[track.id] ?? 0)}',
    );
    _logger.debug('AudioEngine', stack.toString());

    if (track.isRemoteSource && !_isReconnecting) {
      _isReconnecting = true;
      final generation = _loadGeneration;
      var usedAttempts = _reconnectAttemptsByTrackId[track.id] ?? 0;

      if (usedAttempts >= AppConstants.maxReconnectAttempts) {
        _logger.warning(
          'AudioEngine',
          'Reconnect budget exhausted ($usedAttempts/'
              '${AppConstants.maxReconnectAttempts}) for ${track.id}; '
              'not retrying again.',
        );
      }

      while (usedAttempts < AppConstants.maxReconnectAttempts) {
        final attempt = ++usedAttempts;
        _reconnectAttemptsByTrackId[track.id] = attempt;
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
        final delay = _retryDelayBuilder(attempt);
        _logger.info(
          'AudioEngine',
          'Reconnect attempt $attempt/${AppConstants.maxReconnectAttempts} '
              'for ${track.id} in ${delay.inMilliseconds}ms '
              'resumePosMs=${resumePosition.inMilliseconds}',
        );
        await Future<void>.delayed(delay);
        if (_isDisposed || generation != _loadGeneration) {
          _isReconnecting = false;
          return const Result.success(null);
        }
        if (_maxCacheSizeMb > 0) {
          await _sourceBuilder.invalidateCache(track.id);
        }
        _reportTrackFailure(track, lastError);
        final resolved = await _resolveWithTimeout(track, forceRefresh: true);
        if (resolved case Success<ResolvedTrackSource>(:final value)) {
          try {
            final useBounded = _shouldForceBoundedRanges(track, value);
            final effectiveBounded = value.requiresBoundedRanges || useBounded;
            final enrichedTrack = _applyResolvedMetadata(
              track,
              value,
              queueIndex: state.currentIndex,
              usedBoundedRanges: effectiveBounded,
            );
            final source = await _sourceBuilder.buildAudioSource(
              track: enrichedTrack,
              resolved: value,
              maxCacheSizeMb: _maxCacheSizeMb,
              forceBoundedRanges: useBounded,
            );
            final targetPos = enrichedTrack.isLiveStream
                ? Duration.zero
                : resumePosition;
            Duration? duration;
            if (_usesSingleGaplessQueue && state.queue.length > 1) {
              final idx = state.currentIndex.clamp(0, state.queue.length - 1);
              final rebuiltSources = <AudioSource>[];
              final rebuiltEntries = <_LoadedGaplessEntry>[];
              final rebuiltUnresolved = <int>{};
              var playerInitialIndex = 0;
              for (var i = 0; i < state.queue.length; i++) {
                if (i == idx) {
                  playerInitialIndex = rebuiltSources.length;
                  rebuiltSources.add(source);
                  rebuiltEntries.add(
                    _LoadedGaplessEntry(
                      queueIndex: i,
                      trackId: enrichedTrack.id,
                      source: source,
                    ),
                  );
                  continue;
                }
                final item = state.queue[i];
                if (item.sourceType == TrackSourceType.youtubeMusic) {
                  rebuiltUnresolved.add(i);
                  continue;
                }
                final itemResolved = await _resolveWithTimeout(item);
                if (_isDisposed || generation != _loadGeneration) {
                  _isReconnecting = false;
                  return const Result.success(null);
                }
                if (itemResolved case Success<ResolvedTrackSource>(
                  value: final itemSourceVal,
                )) {
                  final itemSource = await _sourceBuilder.buildAudioSource(
                    track: item,
                    resolved: itemSourceVal,
                    maxCacheSizeMb: _maxCacheSizeMb,
                    forceBoundedRanges: _shouldForceBoundedRanges(
                      item,
                      itemSourceVal,
                    ),
                  );
                  rebuiltSources.add(itemSource);
                  rebuiltEntries.add(
                    _LoadedGaplessEntry(
                      queueIndex: i,
                      trackId: item.id,
                      source: itemSource,
                    ),
                  );
                } else {
                  rebuiltUnresolved.add(i);
                }
              }
              final prevUnresolved = Set<int>.of(_unresolvedGaplessIndices);
              final prevResolving = Map<int, _InFlightGaplessResolve>.of(
                _resolvingGaplessIndices,
              );
              final prevLoaded = List<_LoadedGaplessEntry>.of(
                _loadedGaplessEntries,
              );
              _unresolvedGaplessIndices
                ..clear()
                ..addAll(rebuiltUnresolved);
              _resolvingGaplessIndices.clear();
              _loadedGaplessEntries
                ..clear()
                ..addAll(rebuiltEntries);
              try {
                duration = await _activePlayer.setAudioSources(
                  rebuiltSources,
                  initialIndex: playerInitialIndex,
                  initialPosition: targetPos,
                );
              } catch (_) {
                _unresolvedGaplessIndices
                  ..clear()
                  ..addAll(prevUnresolved);
                _resolvingGaplessIndices
                  ..clear()
                  ..addAll(prevResolving);
                _loadedGaplessEntries
                  ..clear()
                  ..addAll(prevLoaded);
                rethrow;
              }
              await _reconcileLoadedEntriesWithQueue();
              await _activePlayer.setLoopMode(_effectivePlayerLoopMode());
              if (_unresolvedGaplessIndices.isNotEmpty) {
                unawaited(
                  _preResolveNextGaplessSources(
                    generation: generation,
                    aroundIndex: state.currentIndex,
                  ),
                );
              }
            } else {
              final prevLoaded = List<_LoadedGaplessEntry>.of(
                _loadedGaplessEntries,
              );
              _loadedGaplessEntries
                ..clear()
                ..add(
                  _LoadedGaplessEntry(
                    queueIndex: state.currentIndex.clamp(
                      0,
                      state.queue.isEmpty ? 0 : state.queue.length - 1,
                    ),
                    trackId: enrichedTrack.id,
                    source: source,
                  ),
                );
              try {
                duration = await _activePlayer.setAudioSources(
                  <AudioSource>[source],
                  initialIndex: 0,
                  initialPosition: targetPos,
                );
              } catch (_) {
                _loadedGaplessEntries
                  ..clear()
                  ..addAll(prevLoaded);
                rethrow;
              }
            }
            _isReconnecting = false;
            _logger.info(
              'AudioEngine',
              'Reconnect attempt $attempt succeeded for ${track.id}: '
                  'client=${value.clientName ?? "<none>"} '
                  'codec=${value.codec.name} '
                  'transport=${effectiveBounded ? "boundedRange" : "directUri"} '
                  'durMs=${(duration ?? enrichedTrack.duration).inMilliseconds} '
                  'resumePosMs=${targetPos.inMilliseconds}',
            );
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
              _startPlaybackFireAndForget(generation: generation);
            }
            return const Result.success(null);
          } catch (retryError, retryStack) {
            lastError = retryError;
            _logger.warning(
              'AudioEngine',
              'Reconnect attempt $attempt reload failed for ${track.id}: '
                  '$retryError',
              error: retryError,
              stackTrace: retryStack,
            );
          }
        } else if (resolved case FailureResult<ResolvedTrackSource>(
          :final failure,
        )) {
          lastError = failure;
        }
      }
      _isReconnecting = false;
    }

    final finalMeta = _lastResolvedMeta[track.id];
    final finalAttempts = _reconnectAttemptsByTrackId[track.id] ?? 0;
    _logger.warning(
      'AudioEngine',
      'Playback failed trackId=${track.id} '
          '${_formatPlaybackErrorDetails(lastError, track, finalMeta, resumePosition, finalAttempts)}',
    );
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
      _manualQueueIds.remove(track.id);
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
    bool? usedBoundedRanges,
  }) {
    _lastResolvedMeta[track.id] = (
      clientName: resolved.clientName,
      codec: resolved.codec,
      usedBoundedRanges: usedBoundedRanges ?? resolved.requiresBoundedRanges,
    );

    var updated = track;
    final backfilledFields = <String>[];
    final normalizedExistingArtist = Track.normalizeArtistName(updated.artist);
    if (normalizedExistingArtist != updated.artist) {
      updated = updated.copyWith(
        artist: normalizedExistingArtist.isEmpty
            ? 'Unknown Artist'
            : normalizedExistingArtist,
      );
      backfilledFields.add('artist="${updated.artist}"');
    }
    if (updated.codec == AudioCodec.unknown &&
        resolved.codec != AudioCodec.unknown) {
      updated = updated.copyWith(codec: resolved.codec);
      backfilledFields.add('codec=${resolved.codec.name}');
    }
    final resolvedArtist = Track.normalizeArtistName(resolved.artist ?? '');
    if ((updated.artist.trim().isEmpty ||
            updated.artist.trim().toLowerCase() == 'unknown artist') &&
        resolvedArtist.isNotEmpty &&
        resolvedArtist.toLowerCase() != 'unknown artist') {
      updated = updated.copyWith(artist: resolvedArtist);
      backfilledFields.add('artist="$resolvedArtist"');
    }
    final resolvedDurationMs = resolved.durationMs;
    if (updated.durationMs <= 0 &&
        resolvedDurationMs != null &&
        resolvedDurationMs > 0) {
      updated = updated.copyWith(durationMs: resolvedDurationMs);
      backfilledFields.add('durationMs=$resolvedDurationMs');
    }

    if (backfilledFields.isNotEmpty) {
      _logger.info(
        'AudioEngine',
        'Backfilled metadata for ${track.id}: ${backfilledFields.join(", ")} '
            '(client=${resolved.clientName ?? "<none>"})',
      );
    }
    if (updated.artist.trim().isEmpty ||
        updated.artist.trim().toLowerCase() == 'unknown artist') {
      _logger.warning(
        'AudioEngine',
        'Track ${track.id} still has unresolved artist="${updated.artist}" '
            'after stream resolution (client=${resolved.clientName ?? "<none>"}).',
      );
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
    if (updated != track) {
      final backfillCb = onTrackMetadataBackfilled;
      if (backfillCb != null) {
        unawaited(
          backfillCb(updated).catchError((Object error, StackTrace stack) {
            _logger.warning(
              'AudioEngine',
              'Failed to persist backfilled metadata for ${track.id}: $error',
              error: error,
              stackTrace: stack,
            );
          }),
        );
      }
    }
    return updated;
  }

  bool _shouldForceBoundedRanges(Track track, ResolvedTrackSource resolved) {
    if (resolved.isLiveStream ||
        track.sourceType != TrackSourceType.youtubeMusic) {
      return false;
    }
    if (_boundedRangeFallbackIds.contains(track.id)) {
      return true;
    }
    final extId = track.externalId;
    return extId != null &&
        extId.isNotEmpty &&
        _boundedRangeFallbackIds.contains(extId);
  }

  void _markBoundedRangeFallback(Track track) {
    for (final id in <String>[
      track.id,
      if (track.externalId != null && track.externalId!.isNotEmpty)
        track.externalId!,
    ]) {
      if (_boundedRangeFallbackIds.length >= _maxBoundedRangeFallbackIds &&
          !_boundedRangeFallbackIds.contains(id)) {
        _boundedRangeFallbackIds.remove(_boundedRangeFallbackIds.first);
      }
      _boundedRangeFallbackIds.add(id);
    }
  }

  static bool _isDecoderOrFormatError(Object error) {
    if (error is EnginePlaybackException) {
      final code = error.code;
      if ((code >= 3001 && code <= 3004) ||
          (code >= 4001 && code <= 4005) ||
          (code >= 5001 && code <= 5002)) {
        return true;
      }
    }
    final text = error.toString().toLowerCase();
    return text.contains('decoder') ||
        text.contains('decoding') ||
        text.contains('unrecognized input') ||
        text.contains('unsupported format') ||
        text.contains('unsupported container') ||
        text.contains('malformed') ||
        text.contains('codec');
  }

  String _formatPlaybackErrorDetails(
    Object error,
    Track track,
    ({String? clientName, AudioCodec codec, bool usedBoundedRanges})? meta,
    Duration pos,
    int attempt,
  ) {
    final code = error is EnginePlaybackException ? error.code : null;
    final index = error is EnginePlaybackException ? error.index : null;
    final errState = error is EnginePlaybackException
        ? error.processingState.name
        : state.status.name;
    final message = error is EnginePlaybackException
        ? (error.message ?? '<none>')
        : error.toString();
    final transport = meta?.usedBoundedRanges == true
        ? 'boundedRange'
        : 'directUri';
    return 'code=$code index=$index state=$errState message=$message '
        'client=${meta?.clientName ?? "<none>"} '
        'codec=${meta?.codec.name ?? track.codec.name} '
        'transport=$transport '
        'posMs=${pos.inMilliseconds} '
        'durMs=${state.duration.inMilliseconds} '
        'bufferedMs=${state.bufferedPosition.inMilliseconds} '
        'attempt=$attempt/${AppConstants.maxReconnectAttempts}';
  }

  static bool _isRangeOrForbiddenError(
    Object error, {
    bool isYouTubeDirectUri = false,
  }) {
    if (error is EnginePlaybackException) {
      if (error.code == 2003 || error.code == 2004) {
        return true;
      }
      if (isYouTubeDirectUri &&
          (error.code == 2000 || error.code == 2001 || error.code == 2002)) {
        return true;
      }
      if (isYouTubeDirectUri &&
          error.code == 0 &&
          (error.message?.toLowerCase().contains('source error') ?? false)) {
        return true;
      }
    }
    final text = error.toString().toLowerCase();
    return text.contains('403') ||
        text.contains('416') ||
        text.contains('forbidden') ||
        text.contains('range') ||
        text.contains('invalid response code') ||
        text.contains('requested range not satisfiable') ||
        (isYouTubeDirectUri && text.contains('source error'));
  }

  void _reportTrackFailure(Track track, Object error) {
    final lastMeta = _lastResolvedMeta[track.id];
    final isDecoderError = _isDecoderOrFormatError(error);
    final codecToBlacklist = isDecoderError ? lastMeta?.codec : null;
    final isYouTubeDirectUri =
        track.sourceType == TrackSourceType.youtubeMusic &&
        !(lastMeta?.usedBoundedRanges ?? false);

    if (isYouTubeDirectUri &&
        _isRangeOrForbiddenError(error, isYouTubeDirectUri: true)) {
      _markBoundedRangeFallback(track);
      _logger.info(
        'AudioEngine',
        'Switching ${track.id} from directUri to boundedRange fallback after '
            'error: $error',
      );
    }

    _streamResolver.reportStreamFailure(
      track.id,
      clientName: lastMeta?.clientName,
      codec: codecToBlacklist,
    );
    if (track.externalId != null && track.externalId!.isNotEmpty) {
      _streamResolver.reportStreamFailure(
        track.externalId!,
        clientName: lastMeta?.clientName,
        codec: codecToBlacklist,
      );
    }
  }

  void _maybeLogPlaybackMilestone(Duration pos) {
    final track = state.currentTrack;
    if (track == null || !state.playing) {
      return;
    }
    if (_milestoneTrackId != track.id) {
      _milestoneTrackId = track.id;
      _loggedMilestonesSec.clear();
    }
    if (!_isReconnecting &&
        _allowMilestoneReset &&
        pos.inMilliseconds <= 1000) {
      _loggedMilestonesSec.clear();
      _allowMilestoneReset = false;
    }
    for (final sec in const <int>[0, 30, 60]) {
      if (pos.inSeconds >= sec && !_loggedMilestonesSec.contains(sec)) {
        _logPlaybackMilestone(track, milestoneSec: sec, pos: pos);
      }
    }
  }

  void _logPlaybackMilestone(
    Track track, {
    required int milestoneSec,
    required Duration pos,
  }) {
    if (_milestoneTrackId != track.id) {
      _milestoneTrackId = track.id;
      _loggedMilestonesSec.clear();
    }
    if (!_loggedMilestonesSec.add(milestoneSec)) {
      return;
    }
    final meta = _lastResolvedMeta[track.id];
    _logger.info(
      'AudioEngine',
      'Playback milestone ${milestoneSec}s trackId=${track.id} '
          'posMs=${pos.inMilliseconds} '
          'durMs=${state.duration.inMilliseconds} '
          'bufferedMs=${state.bufferedPosition.inMilliseconds} '
          'client=${meta?.clientName ?? "<none>"} '
          'codec=${meta?.codec.name ?? track.codec.name} '
          'transport=${meta?.usedBoundedRanges == true ? "boundedRange" : "directUri"}',
    );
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

typedef _InFlightGaplessResolve = ({Object token, Future<Result<void>> future});

final class _LoadedGaplessEntry {
  _LoadedGaplessEntry({
    required this.queueIndex,
    required this.trackId,
    required this.source,
  });

  int queueIndex;
  final String trackId;
  final AudioSource source;
}
