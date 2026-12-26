import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/data/audio_engine_player.dart';
import 'package:orbitune/features/player/data/bounded_range_audio_source.dart';
import 'package:orbitune/features/player/data/dual_audio_playback_engine.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/data/streaming_cache_manager.dart';
import 'package:orbitune/features/player/data/streaming_source_builder.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeAudioEnginePlayer implements AudioEnginePlayer {
  final StreamController<EnginePlayerState> _stateController =
      StreamController<EnginePlayerState>.broadcast();
  final StreamController<Duration> _positionController =
      StreamController<Duration>.broadcast();
  final StreamController<Duration> _bufferedController =
      StreamController<Duration>.broadcast();
  final StreamController<Duration?> _durationController =
      StreamController<Duration?>.broadcast();
  final StreamController<int?> _indexController =
      StreamController<int?>.broadcast();
  final StreamController<int?> _sessionIdController =
      StreamController<int?>.broadcast();
  final StreamController<String?> _icyController =
      StreamController<String?>.broadcast();
  final StreamController<Object> _errorController =
      StreamController<Object>.broadcast();

  final List<AudioSource> loadedSources = <AudioSource>[];
  final List<double> volumeHistory = <double>[];

  Duration _position = Duration.zero;
  final Duration _bufferedPosition = Duration.zero;
  Duration _duration = const Duration(seconds: 60);
  bool _playing = false;
  EngineProcessingState _processingState = EngineProcessingState.idle;
  int? _currentIndex;
  double _volume = 1.0;
  double speed = 1.0;
  EngineLoopMode loopMode = EngineLoopMode.off;
  bool shuffleEnabled = false;
  int setAudioSourcesCallCount = 0;
  bool throwOnSetSources = false;
  Future<void> Function(
    int callNumber,
    List<AudioSource> sources,
    int initialIndex,
    Duration initialPosition,
  )?
  onSetAudioSources;

  bool? lastLoudnessEnabled;
  double? lastLoudnessGainDb;
  int loudnessEnhancerCallCount = 0;
  bool? lastFallbackEqEnabled;
  List<double> lastFallbackEqBands = const <double>[];
  int fallbackEqCallCount = 0;
  Future<void> Function()? onPlayFuture;

  void emitPosition(Duration pos) {
    _position = pos;
    _positionController.add(pos);
  }

  void emitDuration(Duration dur) {
    _duration = dur;
    _durationController.add(dur);
  }

  void emitCurrentIndex(int? idx) {
    _currentIndex = idx;
    _indexController.add(idx);
  }

  void emitCompleted() {
    _playing = false;
    _processingState = EngineProcessingState.completed;
    _stateController.add(
      const EnginePlayerState(
        playing: false,
        processingState: EngineProcessingState.completed,
      ),
    );
  }

  void emitError(Object error) {
    _errorController.add(error);
  }

  void emitSessionId(int id) {
    _sessionIdController.add(id);
  }

  void emitIcyTitle(String? title) {
    _icyController.add(title);
  }

  @override
  Stream<EnginePlayerState> get playerStateStream => _stateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Stream<Duration> get bufferedPositionStream => _bufferedController.stream;

  @override
  Stream<Duration?> get durationStream => _durationController.stream;

  @override
  Stream<int?> get currentIndexStream => _indexController.stream;

  @override
  Stream<int?> get androidAudioSessionIdStream => _sessionIdController.stream;

  @override
  Stream<String?> get icyStreamTitleStream => _icyController.stream;

  @override
  Stream<Object> get errorStream => _errorController.stream;

  @override
  Duration get position => _position;

  @override
  Duration get bufferedPosition => _bufferedPosition;

  @override
  Duration? get duration => _duration;

  @override
  bool get playing => _playing;

  @override
  EngineProcessingState get processingState => _processingState;

  @override
  int? get currentIndex => _currentIndex;

  @override
  double get volume => _volume;

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> sources, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool preload = true,
  }) async {
    setAudioSourcesCallCount++;
    if (onSetAudioSources != null) {
      await onSetAudioSources!(
        setAudioSourcesCallCount,
        sources,
        initialIndex,
        initialPosition,
      );
    }
    if (throwOnSetSources) {
      throw Exception('Simulated network drop');
    }
    loadedSources
      ..clear()
      ..addAll(sources);
    _currentIndex = sources.isEmpty ? null : initialIndex;
    _position = initialPosition;
    _processingState = EngineProcessingState.ready;
    _durationController.add(_duration);
    _indexController.add(_currentIndex);
    _positionController.add(_position);
    _stateController.add(
      EnginePlayerState(playing: _playing, processingState: _processingState),
    );
    return _duration;
  }

  @override
  Future<void> addAudioSource(AudioSource source) async {
    loadedSources.add(source);
  }

  @override
  Future<void> insertAudioSource(int index, AudioSource source) async {
    loadedSources.insert(index, source);
  }

  @override
  Future<void> removeAudioSourceAt(int index) async {
    loadedSources.removeAt(index);
  }

  @override
  Future<void> moveAudioSource(int currentIndex, int newIndex) async {
    final moved = loadedSources.removeAt(currentIndex);
    loadedSources.insert(newIndex, moved);
  }

  @override
  Future<void> clearAudioSources() async {
    loadedSources.clear();
    _currentIndex = null;
  }

  @override
  Future<void> play() async {
    _playing = true;
    _processingState = EngineProcessingState.ready;
    _stateController.add(
      const EnginePlayerState(
        playing: true,
        processingState: EngineProcessingState.ready,
      ),
    );
    final custom = onPlayFuture;
    if (custom != null) {
      await custom();
    }
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _stateController.add(
      EnginePlayerState(playing: false, processingState: _processingState),
    );
  }

  @override
  Future<void> stop() async {
    _playing = false;
    _position = Duration.zero;
    _processingState = EngineProcessingState.idle;
    _stateController.add(
      const EnginePlayerState(
        playing: false,
        processingState: EngineProcessingState.idle,
      ),
    );
  }

  @override
  Future<void> seek(Duration? position, {int? index}) async {
    if (index != null) {
      _currentIndex = index;
      _indexController.add(index);
    }
    if (position != null) {
      _position = position;
      _positionController.add(position);
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume;
    volumeHistory.add(volume);
  }

  @override
  Future<void> setSpeed(double speed) async {
    this.speed = speed;
  }

  @override
  Future<void> setLoopMode(EngineLoopMode mode) async {
    loopMode = mode;
  }

  @override
  Future<void> setShuffleModeEnabled(bool enabled) async {
    shuffleEnabled = enabled;
  }

  @override
  Future<void> setLoudnessEnhancer({
    required bool enabled,
    required double targetGainDb,
  }) async {
    loudnessEnhancerCallCount++;
    lastLoudnessEnabled = enabled;
    lastLoudnessGainDb = targetGainDb;
  }

  @override
  Future<void> setFallbackEqualizer({
    required bool enabled,
    required List<double> bandGainsDb,
  }) async {
    fallbackEqCallCount++;
    lastFallbackEqEnabled = enabled;
    lastFallbackEqBands = List<double>.unmodifiable(bandGainsDb);
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _positionController.close();
    await _bufferedController.close();
    await _durationController.close();
    await _indexController.close();
    await _sessionIdController.close();
    await _icyController.close();
    await _errorController.close();
  }
}

void main() {
  List<Track> sampleTracks() => const <Track>[
    Track(
      id: 't1',
      sourceType: TrackSourceType.directUrl,
      title: 'Track One',
      artist: 'Artist A',
      durationMs: 60000,
      streamUri: 'https://example.com/1.mp3',
    ),
    Track(
      id: 't2',
      sourceType: TrackSourceType.directUrl,
      title: 'Track Two',
      artist: 'Artist B',
      durationMs: 60000,
      streamUri: 'https://example.com/2.mp3',
    ),
    Track(
      id: 't3',
      sourceType: TrackSourceType.directUrl,
      title: 'Track Three',
      artist: 'Artist C',
      durationMs: 60000,
      streamUri: 'https://example.com/3.mp3',
    ),
  ];

  DualAudioPlaybackEngine createEngine({
    required List<FakeAudioEnginePlayer> createdPlayers,
    Duration crossfadeTick = const Duration(milliseconds: 5),
    TrackPlayRecordedCallback? onPlay,
  }) {
    final logger = AppLogger();
    final resolver = DefaultTrackStreamResolver(
      connectivityService: NetworkConnectivityService(
        checkOverride: () async => <ConnectivityResult>[
          ConnectivityResult.wifi,
        ],
      ),
    );
    final sourceBuilder = StreamingSourceBuilder(
      cacheManager: StreamingCacheManager(logger: logger),
    );
    return DualAudioPlaybackEngine(
      streamResolver: resolver,
      sourceBuilder: sourceBuilder,
      logger: logger,
      crossfadeTickInterval: crossfadeTick,
      crossfadeDurationBuilder: (_) => const Duration(milliseconds: 30),
      retryDelayBuilder: (_) => Duration.zero,
      onTrackPlayRecorded: onPlay,
      playerFactory: (_) {
        final player = FakeAudioEnginePlayer();
        createdPlayers.add(player);
        return player;
      },
    );
  }

  group('DualAudioPlaybackEngine — Transport, Queue & Gapless', () {
    test(
      'supports gapless queue loading, seek +/-10s, speed, shuffle, repeat, and mutations',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final recorded = <String>[];
        final engine = createEngine(
          createdPlayers: players,
          onPlay:
              (
                Track t, {
                required int durationPlayedMs,
                required bool completed,
              }) async {
                recorded.add('${t.id}:$completed');
              },
        );
        addTearDown(engine.dispose);

        await engine.applySettings(
          crossfadeSeconds: 0,
          gaplessPlayback: true,
          audioQuality: AudioQualityPreference.high,
          playbackSpeed: 1.25,
          networkMode: StreamingNetworkMode.all,
          bufferProfile: BufferProfile.balanced,
          maxCacheSizeMb: 0,
        );

        final tracks = sampleTracks();
        final res = await engine.setQueue(tracks, initialIndex: 0);
        expect(res.isSuccess, isTrue);
        expect(players[0].loadedSources.length, 3);
        expect(engine.state.playing, isTrue);
        expect(engine.state.speed, 1.25);
        expect(recorded, contains('t1:false'));

        await engine.seekForward();
        expect(engine.state.position, const Duration(seconds: 10));
        await engine.seekBackward();
        expect(engine.state.position, Duration.zero);

        await engine.setShuffleEnabled(true);
        await engine.setRepeatMode(OrbituneRepeatMode.all);
        expect(engine.state.shuffleEnabled, isTrue);
        expect(players[0].shuffleEnabled, isFalse);
        expect(players[0].loopMode, EngineLoopMode.all);

        const extra = Track(
          id: 't4',
          sourceType: TrackSourceType.directUrl,
          title: 'Track Four',
          artist: 'Artist D',
          streamUri: 'https://example.com/4.mp3',
        );
        await engine.playNext(extra);
        expect(engine.state.queue[1].id, 't4');
        expect(players[0].loadedSources.length, 4);

        await engine.reorderQueue(1, 3);
        expect(engine.state.queue[3].id, 't4');

        await engine.removeFromQueue(3);
        expect(engine.state.queue.length, 3);

        await engine.clearQueue();
        expect(engine.state.queue, isEmpty);
        expect(engine.state.status, PlayerStatus.idle);
      },
    );

    test(
      'skipToPrevious restarts after 3s and goes to previous before 3s',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final engine = createEngine(createdPlayers: players);
        addTearDown(engine.dispose);

        await engine.setQueue(sampleTracks(), initialIndex: 1);
        players[0].emitPosition(const Duration(seconds: 5));
        await Future<void>.delayed(Duration.zero);

        await engine.skipToPrevious();
        expect(engine.state.currentIndex, 1);
        expect(engine.state.position, Duration.zero);

        await engine.skipToPrevious();
        expect(engine.state.currentIndex, 0);
      },
    );
  });

  group('DualAudioPlaybackEngine — Crossfade & Reconnection', () {
    test(
      'executes synchronized dual-player crossfade ramp and swaps active player',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final engine = createEngine(
          createdPlayers: players,
          crossfadeTick: const Duration(milliseconds: 5),
        );
        addTearDown(engine.dispose);

        await engine.applySettings(
          crossfadeSeconds: 2,
          gaplessPlayback: true,
          audioQuality: AudioQualityPreference.high,
          playbackSpeed: 1.0,
          networkMode: StreamingNetworkMode.all,
          bufferProfile: BufferProfile.balanced,
          maxCacheSizeMb: 0,
        );

        await engine.setQueue(sampleTracks().take(2).toList(), initialIndex: 0);
        expect(engine.state.currentIndex, 0);
        expect(players[0].playing, isTrue);

        // Emit position within 30ms crossfade window of 60s track
        players[0].emitPosition(
          const Duration(seconds: 60) - const Duration(milliseconds: 20),
        );
        await engine.stateStream
            .firstWhere((PlaybackStateSnapshot s) => s.currentIndex == 1)
            .timeout(const Duration(seconds: 2));

        // Verify secondary player ramped up & took over as active track 1
        expect(players[1].volumeHistory.isNotEmpty, isTrue);
        expect(engine.state.currentIndex, 1);
        expect(players[0].playing, isFalse);
        expect(players[1].playing, isTrue);
      },
    );

    test(
      'retries remote stream with exponential recovery and recovers seamlessly',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final engine = createEngine(createdPlayers: players);
        addTearDown(engine.dispose);

        await engine.setQueue(sampleTracks(), initialIndex: 0);
        players[0].emitPosition(const Duration(seconds: 18));
        await Future<void>.delayed(Duration.zero);

        players[0].throwOnSetSources = true;
        var attempts = 0;
        final sub = engine.stateStream.listen((PlaybackStateSnapshot snap) {
          if (snap.isReconnecting) {
            attempts = snap.reconnectAttempt;
            if (attempts >= 1) {
              players[0].throwOnSetSources = false;
            }
          }
        });
        addTearDown(sub.cancel);

        players[0].emitError(Exception('Socket closed'));
        await engine.stateStream
            .skip(1)
            .firstWhere(
              (PlaybackStateSnapshot s) =>
                  attempts >= 1 &&
                  !s.isReconnecting &&
                  s.status == PlayerStatus.ready,
            )
            .timeout(const Duration(seconds: 2));

        expect(attempts, greaterThanOrEqualTo(1));
        expect(engine.state.status, PlayerStatus.ready);
        expect(engine.state.activeFailure, isNull);
      },
    );

    test(
      'emits NetworkFailure after exhausting max reconnection attempts',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final engine = createEngine(createdPlayers: players);
        addTearDown(engine.dispose);

        await engine.setQueue(sampleTracks(), initialIndex: 0);
        players[0].throwOnSetSources = true;
        players[0].emitError(Exception('Network down'));
        await engine.stateStream
            .firstWhere(
              (PlaybackStateSnapshot s) => s.status == PlayerStatus.error,
            )
            .timeout(const Duration(seconds: 2));

        expect(engine.state.status, PlayerStatus.error);
        expect(engine.state.activeFailure, isA<NetworkFailure>());
        expect(engine.state.playing, isFalse);
      },
    );

    test(
      'backfills Unknown Artist & 0ms duration and reports failing client/codec on retry',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final reportedFailures =
            <({String id, String? client, AudioCodec? codec})>[];
        final resolver = _EnrichingTrackingResolver(
          onReportFailure:
              (String id, {String? clientName, AudioCodec? codec}) {
                reportedFailures.add((
                  id: id,
                  client: clientName,
                  codec: codec,
                ));
              },
        );
        final engine = DualAudioPlaybackEngine(
          streamResolver: resolver,
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          playerFactory: (BufferProfile profile) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
          retryDelayBuilder: (_) => const Duration(milliseconds: 5),
        );
        addTearDown(engine.dispose);

        await engine.playTrack(
          const Track(
            id: 'd8ko_IqL7q8',
            sourceType: TrackSourceType.youtubeMusic,
            externalId: 'd8ko_IqL7q8',
            title: 'Aaro Ekbar',
            artist: 'Unknown Artist',
            durationMs: 0,
          ),
        );

        expect(engine.state.currentTrack?.artist, 'Rupam Islam & Fossils');
        expect(engine.state.currentTrack?.durationMs, 405000);
        expect(engine.state.currentTrack?.codec, AudioCodec.ogg);

        players[0].throwOnSetSources = true;
        players[0].emitError(Exception('HTTP 403'));
        await engine.stateStream
            .firstWhere((PlaybackStateSnapshot s) => s.isReconnecting)
            .timeout(const Duration(seconds: 2));
        players[0].throwOnSetSources = false;
        await engine.stateStream
            .firstWhere(
              (PlaybackStateSnapshot s) =>
                  !s.isReconnecting && s.status == PlayerStatus.ready,
            )
            .timeout(const Duration(seconds: 2));

        expect(reportedFailures, isNotEmpty);
        expect(reportedFailures.first.client, 'androidSdkless');
        expect(reportedFailures.first.codec, isNull);
      },
    );

    test(
      'tries direct AudioSource.uri first and falls back to BoundedRangeAudioSource per video on HTTP 403',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: forceRefresh ? 'android' : 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          retryDelayBuilder: (_) => const Duration(milliseconds: 5),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        const trackA = Track(
          id: 'vid_a',
          sourceType: TrackSourceType.youtubeMusic,
          externalId: 'vid_a',
          title: 'Track A',
          artist: 'Artist',
        );
        const trackB = Track(
          id: 'vid_b',
          sourceType: TrackSourceType.youtubeMusic,
          externalId: 'vid_b',
          title: 'Track B',
          artist: 'Artist',
        );

        await engine.playTrack(trackA);
        expect(players[0].loadedSources.single, isA<UriAudioSource>());
        expect(
          players[0].loadedSources.single,
          isNot(isA<BoundedRangeAudioSource>()),
        );

        players[0].emitError(
          const EnginePlaybackException(
            code: 2004,
            message: 'Response code: 403',
            processingState: EngineProcessingState.buffering,
          ),
        );
        await engine.stateStream
            .firstWhere((PlaybackStateSnapshot s) => s.isReconnecting)
            .timeout(const Duration(seconds: 2));
        await engine.stateStream
            .firstWhere(
              (PlaybackStateSnapshot s) =>
                  !s.isReconnecting && s.status == PlayerStatus.ready,
            )
            .timeout(const Duration(seconds: 2));

        expect(players[0].loadedSources.single, isA<BoundedRangeAudioSource>());

        // A different video still tries direct AudioSource.uri first.
        await engine.playTrack(trackB);
        expect(players[0].loadedSources.single, isA<UriAudioSource>());
        expect(
          players[0].loadedSources.single,
          isNot(isA<BoundedRangeAudioSource>()),
        );
      },
    );

    test(
      'blacklists codec only on explicit decoder or format errors',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final reported = <({String id, String? client, AudioCodec? codec})>[];
        final engine = DualAudioPlaybackEngine(
          streamResolver: _EnrichingTrackingResolver(
            onReportFailure:
                (String id, {String? clientName, AudioCodec? codec}) {
                  reported.add((id: id, client: clientName, codec: codec));
                },
          ),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          retryDelayBuilder: (_) => const Duration(milliseconds: 5),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        await engine.playTrack(
          const Track(
            id: 'vid_dec',
            sourceType: TrackSourceType.youtubeMusic,
            externalId: 'vid_dec',
            title: 'Decoder Error Song',
            artist: 'Artist',
          ),
        );

        players[0].emitError(
          const EnginePlaybackException(
            code: 4003,
            message: 'Decoder failed',
            processingState: EngineProcessingState.ready,
          ),
        );
        await engine.stateStream
            .firstWhere((PlaybackStateSnapshot s) => s.isReconnecting)
            .timeout(const Duration(seconds: 2));
        await engine.stateStream
            .firstWhere(
              (PlaybackStateSnapshot s) =>
                  !s.isReconnecting && s.status == PlayerStatus.ready,
            )
            .timeout(const Duration(seconds: 2));

        expect(reported, isNotEmpty);
        expect(reported.first.codec, AudioCodec.ogg);
      },
    );

    test(
      'caps reconnect retry budget deterministically without resetting on mid-stream recovery',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final observedAttempts = <int>[];
        final engine = createEngine(createdPlayers: players);
        addTearDown(engine.dispose);

        final sub = engine.stateStream.listen((PlaybackStateSnapshot s) {
          if (s.isReconnecting &&
              s.reconnectAttempt > 0 &&
              (observedAttempts.isEmpty ||
                  observedAttempts.last != s.reconnectAttempt)) {
            observedAttempts.add(s.reconnectAttempt);
          }
        });
        addTearDown(sub.cancel);

        await engine.setQueue(sampleTracks().take(1).toList());
        for (var i = 1; i <= 3; i++) {
          players[0].emitPosition(Duration(seconds: i * 10));
          players[0].emitError(Exception('Drop #$i'));
          await engine.stateStream
              .firstWhere((PlaybackStateSnapshot s) => s.isReconnecting)
              .timeout(const Duration(seconds: 2));
          await engine.stateStream
              .firstWhere(
                (PlaybackStateSnapshot s) =>
                    !s.isReconnecting && s.status == PlayerStatus.ready,
              )
              .timeout(const Duration(seconds: 2));
        }

        // Fourth error exceeds budget (max 3) and transitions straight to error.
        players[0].emitError(Exception('Drop #4'));
        await engine.stateStream
            .firstWhere(
              (PlaybackStateSnapshot s) => s.status == PlayerStatus.error,
            )
            .timeout(const Duration(seconds: 2));

        expect(observedAttempts, equals(<int>[1, 2, 3]));
        expect(engine.state.activeFailure, isA<NetworkFailure>());
      },
    );

    test(
      'rebuilds fresh gapless AudioSources on recovery instead of reusing stale entries',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.mp3'),
                codec: AudioCodec.mp3,
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          retryDelayBuilder: (_) => const Duration(milliseconds: 5),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        await engine.setQueue(sampleTracks().take(2).toList(), initialIndex: 0);
        final initialSecondSource = players[0].loadedSources[1];

        players[0].emitError(Exception('Stream expired'));
        await engine.stateStream
            .firstWhere((PlaybackStateSnapshot s) => s.isReconnecting)
            .timeout(const Duration(seconds: 2));
        await engine.stateStream
            .firstWhere(
              (PlaybackStateSnapshot s) =>
                  !s.isReconnecting && s.status == PlayerStatus.ready,
            )
            .timeout(const Duration(seconds: 2));

        expect(players[0].loadedSources, hasLength(2));
        expect(
          identical(players[0].loadedSources[1], initialSecondSource),
          isFalse,
        );
      },
    );

    test(
      'setQueue does not block on non-completing play() future and still records & pre-resolves',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final recorded = <String>[];
        final resolvedIds = <String>[];
        final playGate = Completer<void>();

        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            resolvedIds.add(track.id);
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.mp3'),
                codec: AudioCodec.mp3,
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          onTrackPlayRecorded:
              (
                Track t, {
                required int durationPlayedMs,
                required bool completed,
              }) async {
                recorded.add(t.id);
              },
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer()
              ..onPlayFuture = () => playGate.future;
            players.add(p);
            return p;
          },
        );
        addTearDown(() async {
          if (!playGate.isCompleted) {
            playGate.complete();
          }
          await engine.dispose();
        });

        final res = await engine
            .setQueue(const <Track>[
              Track(
                id: 'yt_1',
                sourceType: TrackSourceType.youtubeMusic,
                title: 'YT One',
                artist: 'Artist 1',
              ),
              Track(
                id: 'yt_2',
                sourceType: TrackSourceType.youtubeMusic,
                title: 'YT Two',
                artist: 'Artist 2',
              ),
            ], initialIndex: 0)
            .timeout(const Duration(seconds: 2));

        expect(res.isSuccess, isTrue);
        expect(recorded, contains('yt_1'));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(resolvedIds, containsAll(<String>['yt_1', 'yt_2']));
      },
    );

    test(
      'playNext and addToQueue return immediately without awaiting slow stream resolution',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final resolveGate = Completer<void>();
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            if (track.id == 'yt_slow' || track.id == 'yt_tail') {
              await resolveGate.future;
            }
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.mp3'),
                codec: AudioCodec.mp3,
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(() async {
          if (!resolveGate.isCompleted) {
            resolveGate.complete();
          }
          await engine.dispose();
        });

        await engine.setQueue(sampleTracks().take(1).toList());
        await engine
            .playNext(
              const Track(
                id: 'yt_slow',
                sourceType: TrackSourceType.youtubeMusic,
                title: 'Slow Next',
                artist: 'Artist',
              ),
            )
            .timeout(const Duration(seconds: 1));
        await engine
            .addToQueue(
              const Track(
                id: 'yt_tail',
                sourceType: TrackSourceType.youtubeMusic,
                title: 'Slow Tail',
                artist: 'Artist',
              ),
            )
            .timeout(const Duration(seconds: 1));

        expect(engine.state.queue.map((Track t) => t.id), <String>[
          't1',
          'yt_slow',
          'yt_tail',
        ]);
        // Unresolved remote tracks are never loaded as invalid.orbitune.local
        // placeholders into just_audio.
        expect(players[0].loadedSources.length, 1);
        expect(
          players[0].loadedSources.whereType<UriAudioSource>().any(
            (UriAudioSource s) =>
                s.uri.toString().contains('invalid.orbitune.local'),
          ),
          isFalse,
        );
        resolveGate.complete();
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(players[0].loadedSources.length, 3);
        expect(
          players[0].loadedSources.whereType<UriAudioSource>().any(
            (UriAudioSource s) =>
                s.uri.toString().contains('invalid.orbitune.local'),
          ),
          isFalse,
        );
      },
    );

    test(
      'ignores adjacent and unresolved EnginePlaybackException without interrupting active track',
      () async {
        final logger = AppLogger();
        final players = <FakeAudioEnginePlayer>[];
        var everReconnected = false;
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          retryDelayBuilder: (_) => const Duration(milliseconds: 5),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        final sub = engine.stateStream.listen((PlaybackStateSnapshot s) {
          if (s.isReconnecting) everReconnected = true;
        });
        addTearDown(sub.cancel);

        await engine.setQueue(sampleTracks().take(2).toList(), initialIndex: 0);
        expect(players[0].loadedSources.length, 2);
        expect(engine.state.currentIndex, 0);

        // Error from preloaded adjacent index 1 must not interrupt index 0.
        players[0].emitError(
          const EnginePlaybackException(
            code: 2001,
            index: 1,
            message: 'Unable to resolve host',
            processingState: EngineProcessingState.buffering,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(everReconnected, isFalse);
        expect(engine.state.status, PlayerStatus.ready);
        expect(engine.state.currentIndex, 0);
        expect(
          logger.entries.any(
            (LogEntry e) => e.message.contains(
              'Ignoring non-active playback error code=2001 playerIndex=1',
            ),
          ),
          isTrue,
        );
      },
    );

    test(
      'playNext and addToQueue during PlayerStatus.loading reconcile cleanly without desync',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final firstGate = Completer<void>();
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            if (track.id == 'yt_first') {
              await firstGate.future;
            }
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(() async {
          if (!firstGate.isCompleted) firstGate.complete();
          await engine.dispose();
        });

        final setQueueFuture = engine.setQueue(const <Track>[
          Track(
            id: 'yt_first',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'First',
            artist: 'Artist',
          ),
        ]);
        await Future<void>.delayed(Duration.zero);
        expect(engine.state.status, PlayerStatus.loading);

        await engine.playNext(
          const Track(
            id: 'yt_next',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'Next',
            artist: 'Artist',
          ),
        );
        await engine.addToQueue(
          const Track(
            id: 'yt_tail',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'Tail',
            artist: 'Artist',
          ),
        );
        expect(engine.state.queue.map((Track t) => t.id), <String>[
          'yt_first',
          'yt_next',
          'yt_tail',
        ]);

        firstGate.complete();
        await setQueueFuture;
        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(players[0].loadedSources.length, 3);
        expect(
          players[0].loadedSources.whereType<UriAudioSource>().any(
            (UriAudioSource s) =>
                s.uri.toString().contains('invalid.orbitune.local'),
          ),
          isFalse,
        );
      },
    );

    test(
      'switches directUri to boundedRange on generic Source error (code 0) and IO error (2000)',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: forceRefresh ? 'android' : 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          retryDelayBuilder: (_) => const Duration(milliseconds: 5),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        for (final entry in <(String, EnginePlaybackException)>[
          (
            'vid_src_err',
            const EnginePlaybackException(
              code: 0,
              message: 'Source error',
              processingState: EngineProcessingState.buffering,
            ),
          ),
          (
            'vid_io_2000',
            const EnginePlaybackException(
              code: 2000,
              message: 'IO unspecified',
              processingState: EngineProcessingState.buffering,
            ),
          ),
        ]) {
          await engine.playTrack(
            Track(
              id: entry.$1,
              sourceType: TrackSourceType.youtubeMusic,
              externalId: entry.$1,
              title: entry.$1,
              artist: 'Artist',
            ),
          );
          expect(players[0].loadedSources.single, isA<UriAudioSource>());
          expect(
            players[0].loadedSources.single,
            isNot(isA<BoundedRangeAudioSource>()),
          );

          players[0].emitError(entry.$2);
          await engine.stateStream
              .firstWhere((PlaybackStateSnapshot s) => s.isReconnecting)
              .timeout(const Duration(seconds: 2));
          await engine.stateStream
              .firstWhere(
                (PlaybackStateSnapshot s) =>
                    !s.isReconnecting && s.status == PlayerStatus.ready,
              )
              .timeout(const Duration(seconds: 2));

          expect(
            players[0].loadedSources.single,
            isA<BoundedRangeAudioSource>(),
          );
        }
      },
    );

    test(
      'logs full diagnostic context before emitting user-safe Playback interrupted error',
      () async {
        final logger = AppLogger();
        final players = <FakeAudioEnginePlayer>[];
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          retryDelayBuilder: (_) => Duration.zero,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        await engine.playTrack(
          const Track(
            id: 'vid_diag_fail',
            sourceType: TrackSourceType.youtubeMusic,
            externalId: 'vid_diag_fail',
            title: 'Diag Fail',
            artist: 'Artist',
            durationMs: 120000,
          ),
        );
        players[0].emitPosition(const Duration(seconds: 15));
        await Future<void>.delayed(Duration.zero);
        players[0].throwOnSetSources = true;
        players[0].emitError(
          const EnginePlaybackException(
            code: 2000,
            index: 0,
            message: 'Source error',
            processingState: EngineProcessingState.buffering,
          ),
        );
        await engine.stateStream
            .firstWhere(
              (PlaybackStateSnapshot s) => s.status == PlayerStatus.error,
            )
            .timeout(const Duration(seconds: 2));

        final logs = logger.exportText();
        expect(logs, contains('Playback error trackId=vid_diag_fail'));
        expect(logs, contains('code=2000'));
        expect(logs, contains('index=0'));
        expect(logs, contains('state=buffering'));
        expect(logs, contains('message=Source error'));
        expect(logs, contains('Playback failed trackId=vid_diag_fail'));
        expect(logs, contains('client=visionOs'));
        expect(logs, contains('codec=ogg'));
        expect(logs, contains('transport='));
        expect(logs, contains('posMs=15000'));
        expect(logs, contains('durMs='));
        expect(logs, contains('bufferedMs='));
        expect(logs, contains('attempt=3/3'));
        expect(
          engine.state.activeFailure?.message,
          contains('Playback interrupted'),
        );
      },
    );

    test(
      'routes premature EOF (position far before duration) to reconnect recovery instead of completion',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final engine = createEngine(createdPlayers: players);
        addTearDown(engine.dispose);

        await engine.setQueue(sampleTracks().take(2).toList(), initialIndex: 0);
        players[0].emitPosition(const Duration(seconds: 5));
        await Future<void>.delayed(Duration.zero);

        players[0].emitCompleted();
        await engine.stateStream
            .firstWhere((PlaybackStateSnapshot s) => s.isReconnecting)
            .timeout(const Duration(seconds: 2));

        expect(engine.state.currentIndex, 0);
        expect(engine.state.status, isNot(PlayerStatus.completed));
      },
    );

    test(
      'preloads next track onto standby player in crossfade mode and reuses it on skip',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        var resolveCallsForT2 = 0;
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            if (track.id == 't2') {
              resolveCallsForT2++;
            }
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.mp3'),
                codec: AudioCodec.mp3,
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        await engine.applySettings(
          crossfadeSeconds: 2,
          gaplessPlayback: true,
          audioQuality: AudioQualityPreference.high,
          playbackSpeed: 1.0,
          networkMode: StreamingNetworkMode.all,
          bufferProfile: BufferProfile.balanced,
          maxCacheSizeMb: 0,
        );

        await engine.setQueue(sampleTracks().take(2).toList(), initialIndex: 0);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(resolveCallsForT2, 1);
        expect(players[1].loadedSources.length, 1);

        await engine.skipToNext();
        expect(engine.state.currentIndex, 1);
        expect(players[1].playing, isTrue);
        expect(resolveCallsForT2, 1);
      },
    );

    test(
      'permutes visible queue on shuffle, restores original order on unshuffle, and anchors manual playNext',
      () async {
        final players = <FakeAudioEnginePlayer>[];
        final tracks = <Track>[
          for (var i = 1; i <= 5; i++)
            Track(
              id: 't$i',
              sourceType: TrackSourceType.directUrl,
              title: 'Track $i',
              artist: 'Artist $i',
              durationMs: 60000,
              streamUri: 'https://example.com/$i.mp3',
            ),
        ];
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.mp3'),
                codec: AudioCodec.mp3,
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          random: Random(42),
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        await engine.setQueue(tracks, initialIndex: 1);
        expect(engine.state.currentTrack?.id, 't2');

        await engine.setShuffleEnabled(true);
        expect(engine.state.currentIndex, 0);
        expect(engine.state.currentTrack?.id, 't2');
        expect(engine.state.queue.length, 5);
        expect(
          engine.state.queue.map((Track t) => t.id).toSet(),
          equals(<String>{'t1', 't2', 't3', 't4', 't5'}),
        );
        expect(players[0].shuffleEnabled, isFalse);

        // Moving an existing queued track with playNext does not duplicate it.
        await engine.playNext(tracks[4]); // t5
        expect(engine.state.queue.length, 5);
        expect(engine.state.queue[1].id, 't5');

        // Turn shuffle off: original order restored, t5 anchored right after t2.
        await engine.setShuffleEnabled(false);
        expect(engine.state.currentTrack?.id, 't2');
        expect(
          engine.state.queue.map((Track t) => t.id).toList(),
          equals(<String>['t1', 't2', 't5', 't3', 't4']),
        );
      },
    );

    test(
      'logs playback milestones once, unresolved artist warning, and abnormal EOF',
      () async {
        final logger = AppLogger();
        final fakePlayer = FakeAudioEnginePlayer();
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/audio.mp3'),
                codec: AudioCodec.mp3,
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          retryDelayBuilder: (_) => Duration.zero,
          playerFactory: (_) => fakePlayer,
        );
        addTearDown(engine.dispose);

        const track = Track(
          id: 'vid_diag',
          sourceType: TrackSourceType.youtubeMusic,
          externalId: 'vid_diag',
          title: 'Diagnostic Song',
          artist: 'Unknown Artist',
          durationMs: 321000,
        );

        await engine.playTrack(track);
        await Future<void>.delayed(Duration.zero);
        fakePlayer.emitDuration(const Duration(seconds: 321));
        fakePlayer.emitPosition(const Duration(seconds: 30));
        fakePlayer.emitPosition(const Duration(seconds: 35));
        fakePlayer.emitPosition(const Duration(seconds: 60));
        fakePlayer.emitPosition(const Duration(seconds: 65));
        // Trigger abnormal early EOF at 0:56 / 5:21.
        fakePlayer.emitPosition(const Duration(seconds: 56));
        await Future<void>.delayed(Duration.zero);
        fakePlayer.emitCompleted();
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final messages = logger.entries
            .map((LogEntry e) => e.message)
            .toList(growable: false);
        expect(
          messages.where(
            (String m) => m.contains('Playback milestone 0s trackId=vid_diag'),
          ),
          hasLength(1),
        );
        expect(
          messages.where(
            (String m) => m.contains('Playback milestone 30s trackId=vid_diag'),
          ),
          hasLength(1),
        );
        expect(
          messages.where(
            (String m) => m.contains('Playback milestone 60s trackId=vid_diag'),
          ),
          hasLength(1),
        );
        expect(
          messages.any(
            (String m) =>
                m.contains('unresolved artist="Unknown Artist"') &&
                m.contains('vid_diag'),
          ),
          isTrue,
        );
        expect(
          messages.any(
            (String m) =>
                m.contains('Abnormal EOF on vid_diag') &&
                m.contains('posMs=56000') &&
                m.contains('durMs=321000') &&
                m.contains('endedEarly=true'),
          ),
          isTrue,
        );
      },
    );

    test(
      'normalizes - Topic suffix even without resolved artist and invokes onTrackMetadataBackfilled',
      () async {
        final backfilled = <Track>[];
        final fakePlayer = FakeAudioEnginePlayer();
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/topic.webm'),
                codec: AudioCodec.ogg,
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: AppLogger()),
          ),
          logger: AppLogger(),
          onTrackMetadataBackfilled: (Track updated) async {
            backfilled.add(updated);
          },
          playerFactory: (_) => fakePlayer,
        );
        addTearDown(engine.dispose);

        await engine.playTrack(
          const Track(
            id: 'vid_topic',
            sourceType: TrackSourceType.youtubeMusic,
            externalId: 'vid_topic',
            title: 'Amake Aamar Moto Thaakte Dao',
            artist: 'Anupam Roy - Topic',
            durationMs: 321000,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(engine.state.currentTrack?.artist, 'Anupam Roy');
        expect(engine.state.currentTrack?.codec, AudioCodec.ogg);
        expect(backfilled, hasLength(1));
        expect(backfilled.single.artist, 'Anupam Roy');
        expect(backfilled.single.codec, AudioCodec.ogg);
      },
    );

    test(
      'plays full song 0:00 -> 0:30 -> 0:56 -> 5:21 with 0 reconnects, single play_count qualification, and SQLite backfill',
      () async {
        sqfliteFfiInit();
        final logger = AppLogger();
        final dbHelper = DatabaseHelper(
          logger: logger,
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: inMemoryDatabasePath,
        );
        addTearDown(dbHelper.close);
        final persistence = QueuePersistenceRepository(
          databaseHelper: dbHelper,
          logger: logger,
        );

        const initialTrack = Track(
          id: 'vid_full_521',
          sourceType: TrackSourceType.youtubeMusic,
          externalId: 'vid_full_521',
          title: 'Amake Aamar Moto Thaakte Dao',
          artist: 'Unknown Artist',
          durationMs: 0,
          codec: AudioCodec.unknown,
        );
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        await dbHelper.upsertTrack(initialTrack.toSqliteRow(nowMs: nowMs));
        final db = await dbHelper.database;
        await db.insert('playlists', <String, Object?>{
          'id': 'pl_full_song',
          'name': 'Full Song Mix',
          'description': '',
          'is_smart': 0,
          'is_favorite': 0,
          'created_at_ms': nowMs,
          'updated_at_ms': nowMs,
        });
        await db.insert('playlist_tracks', <String, Object?>{
          'playlist_id': 'pl_full_song',
          'track_id': 'vid_full_521',
          'position': 0,
          'added_at_ms': nowMs,
        });

        final fakePlayer = FakeAudioEnginePlayer();
        final pendingDbWrites = <Future<void>>[];
        var qualificationCalls = 0;
        var everReconnected = false;
        var maxReconnectAttempt = 0;

        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/full_521.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: 'visionOs',
                artist: 'Anupam Roy - Topic',
                durationMs: 321000,
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          onTrackPlayRecorded:
              (
                Track track, {
                required int durationPlayedMs,
                required bool completed,
              }) async {
                if (!completed) {
                  await persistence.recordTrackPlay(
                    track,
                    durationPlayedMs: durationPlayedMs,
                    completed: false,
                  );
                }
              },
          onTrackPlayQualified:
              (
                Track track, {
                required int durationPlayedMs,
                required bool completed,
              }) {
                qualificationCalls++;
                final future = persistence.markTrackPlayQualified(
                  track,
                  durationPlayedMs: durationPlayedMs,
                  completed: completed,
                );
                pendingDbWrites.add(future);
                return future;
              },
          onTrackMetadataBackfilled: (Track updated) {
            final future = persistence.updateTrackMetadata(updated);
            pendingDbWrites.add(future);
            return future;
          },
          playerFactory: (_) => fakePlayer,
        );
        addTearDown(engine.dispose);

        final stateSub = engine.stateStream.listen((PlaybackStateSnapshot s) {
          if (s.isReconnecting) {
            everReconnected = true;
          }
          if (s.reconnectAttempt > maxReconnectAttempt) {
            maxReconnectAttempt = s.reconnectAttempt;
          }
        });
        addTearDown(stateSub.cancel);

        await engine.playTrack(initialTrack);
        await Future<void>.delayed(Duration.zero);

        fakePlayer.emitDuration(const Duration(seconds: 321));
        await Future<void>.delayed(Duration.zero);
        fakePlayer.emitPosition(const Duration(seconds: 30));
        await Future<void>.delayed(Duration.zero);
        fakePlayer.emitPosition(const Duration(seconds: 56));
        await Future<void>.delayed(Duration.zero);
        fakePlayer.emitPosition(const Duration(seconds: 60));
        await Future<void>.delayed(Duration.zero);
        fakePlayer.emitPosition(const Duration(seconds: 321));
        await Future<void>.delayed(Duration.zero);
        fakePlayer.emitCompleted();

        await engine.stateStream
            .firstWhere(
              (PlaybackStateSnapshot s) => s.status == PlayerStatus.completed,
            )
            .timeout(const Duration(seconds: 2));
        await Future.wait(pendingDbWrites);

        expect(everReconnected, isFalse);
        expect(maxReconnectAttempt, 0);
        expect(engine.state.status, PlayerStatus.completed);
        expect(engine.state.playing, isFalse);
        expect(engine.state.currentTrack?.artist, 'Anupam Roy');
        expect(engine.state.currentTrack?.durationMs, 321000);
        expect(engine.state.currentTrack?.codec, AudioCodec.ogg);
        expect(qualificationCalls, 1);

        final trackRows = await db.query(
          'tracks',
          where: 'id = ?',
          whereArgs: <Object?>['vid_full_521'],
        );
        expect(trackRows, hasLength(1));
        expect(trackRows.single['artist'], 'Anupam Roy');
        expect(trackRows.single['duration_ms'], 321000);
        expect(trackRows.single['codec'], 'ogg');
        expect(trackRows.single['play_count'], 1);

        final historyRows = await db.query(
          'playback_history',
          where: 'track_id = ?',
          whereArgs: <Object?>['vid_full_521'],
        );
        expect(historyRows, hasLength(1));

        final playlistRows = await db.query(
          'playlist_tracks',
          where: 'playlist_id = ?',
          whereArgs: <Object?>['pl_full_song'],
        );
        expect(playlistRows, hasLength(1));

        final messages = logger.entries
            .map((LogEntry e) => e.message)
            .toList(growable: false);
        for (final milestone in const <String>[
          '0s',
          '30s',
          '60s',
          'completed',
        ]) {
          expect(
            messages.where(
              (String m) =>
                  m.contains(
                    'Playback milestone $milestone trackId=vid_full_521',
                  ) &&
                  m.contains('transport=directUri'),
            ),
            hasLength(1),
            reason: 'Expected milestone $milestone logged once with directUri',
          );
        }
      },
    );
  });

  group('JustAudioEnginePlayer effect guards', () {
    late _MockAudioPlayer mockAudioPlayer;
    late _MockAudioPipeline mockPipeline;
    late _MockAndroidEqualizer mockEq;
    late _MockAndroidLoudnessEnhancer mockEnhancer;
    late List<_MockAndroidEqualizerBand> mockBands;
    late bool eqEnabled;
    late bool enhancerEnabled;
    late JustAudioEnginePlayer player;

    setUp(() {
      mockAudioPlayer = _MockAudioPlayer();
      mockPipeline = _MockAudioPipeline();
      mockEq = _MockAndroidEqualizer();
      mockEnhancer = _MockAndroidLoudnessEnhancer();
      mockBands = List<_MockAndroidEqualizerBand>.generate(
        5,
        (_) => _MockAndroidEqualizerBand(),
      );
      eqEnabled = false;
      enhancerEnabled = false;

      when(
        () => mockAudioPlayer.errorStream,
      ).thenAnswer((_) => const Stream<PlayerException>.empty());
      when(() => mockAudioPlayer.dispose()).thenAnswer((_) async {});
      when(() => mockEq.enabled).thenAnswer((_) => eqEnabled);
      when(() => mockEq.setEnabled(any())).thenAnswer((Invocation inv) async {
        eqEnabled = inv.positionalArguments[0] as bool;
      });
      when(() => mockEq.parameters).thenAnswer(
        (_) async => AndroidEqualizerParameters(
          minDecibels: -15.0,
          maxDecibels: 15.0,
          bands: mockBands,
        ),
      );
      for (final band in mockBands) {
        when(() => band.setGain(any())).thenAnswer((_) async {});
      }
      when(() => mockEnhancer.enabled).thenAnswer((_) => enhancerEnabled);
      when(() => mockEnhancer.setEnabled(any())).thenAnswer((
        Invocation inv,
      ) async {
        enhancerEnabled = inv.positionalArguments[0] as bool;
      });
      when(() => mockEnhancer.setTargetGain(any())).thenAnswer((_) async {});

      player = JustAudioEnginePlayer.forTesting(
        audioPipeline: mockPipeline,
        player: mockAudioPlayer,
        equalizer: mockEq,
        loudnessEnhancer: mockEnhancer,
        logger: AppLogger(),
      );
    });

    tearDown(() async {
      await player.dispose();
    });

    test(
      'skips redundant setEnabled calls for disabled and enabled fallback EQ',
      () async {
        const bands = <double>[0, 1, 2, 3, 4, 5, 4, 3, 2, 1];

        // Already disabled: must not wake AndroidEqualizer / platform channel.
        await player.setFallbackEqualizer(enabled: false, bandGainsDb: bands);
        verifyNever(() => mockEq.setEnabled(any()));
        verifyNever(() => mockEq.parameters);

        // First enable turns effect on and applies gains.
        await player.setFallbackEqualizer(enabled: true, bandGainsDb: bands);
        verify(() => mockEq.setEnabled(true)).called(1);
        verify(() => mockBands.first.setGain(0.0)).called(1);
        verify(() => mockBands.last.setGain(1.0)).called(1);

        // Second enable skips setEnabled(true) while still updating band gains.
        await player.setFallbackEqualizer(
          enabled: true,
          bandGainsDb: const <double>[6, 6, 6, 6, 6, 6, 6, 6, 6, 6],
        );
        verifyNever(() => mockEq.setEnabled(true));
        verify(() => mockBands.first.setGain(6.0)).called(1);

        // Disabling once calls setEnabled(false); repeating it is skipped.
        await player.setFallbackEqualizer(enabled: false, bandGainsDb: bands);
        await player.setFallbackEqualizer(enabled: false, bandGainsDb: bands);
        verify(() => mockEq.setEnabled(false)).called(1);
      },
    );

    test(
      'retries fallback EQ setEnabled(true) after a transient platform error',
      () async {
        var attempts = 0;
        when(() => mockEq.setEnabled(true)).thenAnswer((_) async {
          attempts++;
          eqEnabled = true;
          if (attempts == 1) {
            throw Exception('Simulated platform failure');
          }
        });

        await player.setFallbackEqualizer(
          enabled: true,
          bandGainsDb: const <double>[2, 2, 2, 2, 2, 2, 2, 2, 2, 2],
        );
        expect(attempts, 1);
        verifyNever(() => mockBands.first.setGain(any()));

        await player.setFallbackEqualizer(
          enabled: true,
          bandGainsDb: const <double>[3, 3, 3, 3, 3, 3, 3, 3, 3, 3],
        );
        expect(attempts, 2);
        verify(() => mockBands.first.setGain(3.0)).called(1);
      },
    );

    test(
      'skips redundant setEnabled calls for disabled and enabled loudness enhancer',
      () async {
        // Already disabled: must not wake AndroidLoudnessEnhancer.
        await player.setLoudnessEnhancer(enabled: false, targetGainDb: 0.0);
        verifyNever(() => mockEnhancer.setEnabled(any()));
        verifyNever(() => mockEnhancer.setTargetGain(any()));

        // First enable turns effect on and sets clamped gain.
        await player.setLoudnessEnhancer(enabled: true, targetGainDb: 2.5);
        verify(() => mockEnhancer.setEnabled(true)).called(1);
        verify(() => mockEnhancer.setTargetGain(2.5)).called(1);

        // Second enable skips setEnabled(true) and clamps extreme gain.
        await player.setLoudnessEnhancer(enabled: true, targetGainDb: 25.0);
        verifyNever(() => mockEnhancer.setEnabled(true));
        verify(() => mockEnhancer.setTargetGain(15.0)).called(1);

        // Disabling once calls setEnabled(false); repeating it is skipped.
        await player.setLoudnessEnhancer(enabled: false, targetGainDb: 0.0);
        await player.setLoudnessEnhancer(enabled: false, targetGainDb: 0.0);
        verify(() => mockEnhancer.setEnabled(false)).called(1);
      },
    );
  });

  group(
    'Phase 3 (BUG-05 / BUG-10) — Resolve Cancellation & Reconnect Milestones',
    () {
      test(
        'sets isCancelled to true when stream resolution exceeds timeout',
        () async {
          final logger = AppLogger(debugPrinter: (_) {});
          bool Function()? capturedIsCancelled;
          final resolverCalled = Completer<void>();
          final hangForever = Completer<Result<ResolvedTrackSource>>();

          final engine = DualAudioPlaybackEngine(
            streamResolver: _CallbackResolver(
              (Track track, bool forceRefresh) => hangForever.future,
              onResolve: (bool Function()? isCancelled) {
                capturedIsCancelled = isCancelled;
                if (!resolverCalled.isCompleted) {
                  resolverCalled.complete();
                }
              },
            ),
            sourceBuilder: StreamingSourceBuilder(
              cacheManager: StreamingCacheManager(logger: logger),
              logger: logger,
            ),
            logger: logger,
            streamResolutionTimeout: const Duration(milliseconds: 40),
            retryDelayBuilder: (_) => Duration.zero,
            playerFactory: (_) => FakeAudioEnginePlayer(),
          );
          addTearDown(engine.dispose);

          final res = await engine.playTrack(
            const Track(
              id: 'yt_timeout',
              externalId: 'yt_timeout',
              title: 'Slow Song',
              artist: 'Artist',
              sourceType: TrackSourceType.youtubeMusic,
            ),
          );

          await resolverCalled.future;
          expect(res.isFailure, isTrue);
          expect(capturedIsCancelled, isNotNull);
          expect(capturedIsCancelled!(), isTrue);
        },
      );

      test(
        'does not clear or re-log 0s/30s milestones on transient pos=0 during reconnect',
        () async {
          final logger = AppLogger(debugPrinter: (_) {});
          final players = <FakeAudioEnginePlayer>[];
          var resolveCount = 0;
          final reconnectStarted = Completer<void>();
          final allowReconnect = Completer<void>();

          final engine = DualAudioPlaybackEngine(
            streamResolver: _CallbackResolver((
              Track track,
              bool forceRefresh,
            ) async {
              resolveCount++;
              if (resolveCount == 2) {
                if (!reconnectStarted.isCompleted) {
                  reconnectStarted.complete();
                }
                await allowReconnect.future;
              }
              return Result.success(
                ResolvedTrackSource(
                  uri: Uri.parse('https://example.com/song_$resolveCount.webm'),
                  codec: AudioCodec.ogg,
                  requiresBoundedRanges: false,
                  mimeType: 'audio/webm',
                  clientName: resolveCount == 1 ? 'visionOs' : 'android',
                ),
              );
            }),
            sourceBuilder: StreamingSourceBuilder(
              cacheManager: StreamingCacheManager(logger: logger),
              logger: logger,
            ),
            logger: logger,
            retryDelayBuilder: (_) => Duration.zero,
            playerFactory: (_) {
              final p = FakeAudioEnginePlayer();
              players.add(p);
              return p;
            },
          );
          addTearDown(engine.dispose);

          await engine.playTrack(
            const Track(
              id: 'yt_ms',
              externalId: 'yt_ms',
              title: 'Milestone Song',
              artist: 'Artist',
              durationMs: 180000,
              sourceType: TrackSourceType.youtubeMusic,
            ),
          );
          final player = players.first;
          await Future<void>.delayed(Duration.zero);
          player.emitPosition(Duration.zero);
          player.emitPosition(const Duration(seconds: 35));
          await Future<void>.delayed(Duration.zero);

          // Trigger playback error to enter _isReconnecting = true.
          player.emitError(Exception('Simulated HTTP 403'));
          await reconnectStarted.future;

          // Transient pos=0 and restored pos=35s during reconnect must not clear
          // or duplicate already-logged 0s/30s milestones.
          player.emitPosition(Duration.zero);
          player.emitPosition(const Duration(seconds: 35));
          allowReconnect.complete();
          await Future<void>.delayed(const Duration(milliseconds: 20));

          final exported = logger.exportText();
          expect('Playback milestone 0s'.allMatches(exported).length, 1);
          expect('Playback milestone 30s'.allMatches(exported).length, 1);
        },
      );
    },
  );

  group('docs/fix2.md Phase 3 — Gapless Milestones & In-Flight Resolve Guard', () {
    test(
      'does not emit spurious 0s milestone for outgoing track when pos=0 and next dur precede currentIndex',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final players = <FakeAudioEnginePlayer>[];
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        const trackA = Track(
          id: '1lNERnh-ZZo',
          sourceType: TrackSourceType.directUrl,
          title: 'Track A',
          artist: 'Artist A',
          durationMs: 387000,
          streamUri: 'https://example.com/a.webm',
        );
        const trackB = Track(
          id: 'S0y4EihmgSQ',
          sourceType: TrackSourceType.directUrl,
          title: 'Track B',
          artist: 'Artist B',
          durationMs: 370000,
          streamUri: 'https://example.com/b.webm',
        );

        await engine.setQueue(<Track>[trackA, trackB], initialIndex: 0);
        final player = players.first;
        player.emitDuration(const Duration(seconds: 387));
        player.emitPosition(const Duration(seconds: 30));
        player.emitPosition(const Duration(seconds: 60));
        await Future<void>.delayed(Duration.zero);

        // Simulate real just_audio gapless event order: incoming duration and
        // position=0 fire BEFORE currentIndexStream advances to 1.
        player.emitDuration(const Duration(seconds: 370));
        player.emitPosition(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        player.emitCurrentIndex(1);
        player.emitPosition(const Duration(milliseconds: 2));
        await Future<void>.delayed(Duration.zero);

        final messages = logger.entries
            .map((LogEntry e) => e.message)
            .toList(growable: false);
        expect(
          messages.where(
            (String m) =>
                m.contains('Playback milestone 0s trackId=1lNERnh-ZZo'),
          ),
          hasLength(1),
        );
        expect(
          messages.any(
            (String m) =>
                m.contains('Playback milestone 0s trackId=1lNERnh-ZZo') &&
                m.contains('durMs=370000'),
          ),
          isFalse,
        );
        expect(
          messages.where(
            (String m) =>
                m.contains('Playback milestone 0s trackId=S0y4EihmgSQ') &&
                m.contains('durMs=370000'),
          ),
          hasLength(1),
        );
      },
    );

    test(
      'resets milestones on explicit seek(0) and RepeatMode.one restart',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final players = <FakeAudioEnginePlayer>[];
        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.mp3'),
                codec: AudioCodec.mp3,
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        // Use crossfade/single mode so RepeatMode.one restarts via completion.
        await engine.applySettings(
          crossfadeSeconds: 2,
          gaplessPlayback: true,
          audioQuality: AudioQualityPreference.high,
          playbackSpeed: 1.0,
          networkMode: StreamingNetworkMode.all,
          bufferProfile: BufferProfile.balanced,
          maxCacheSizeMb: 0,
        );
        await engine.setRepeatMode(OrbituneRepeatMode.one);
        await engine.playTrack(sampleTracks().first);
        final player = players.first;
        player.emitDuration(const Duration(seconds: 60));
        player.emitPosition(const Duration(seconds: 35));
        await Future<void>.delayed(Duration.zero);

        // Explicit seek to 0 arms milestone reset and logs a second 0s.
        await engine.seek(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        // Reaching end under RepeatMode.one arms milestone reset again.
        player.emitPosition(const Duration(seconds: 60));
        await Future<void>.delayed(Duration.zero);
        player.emitCompleted();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        player.emitPosition(const Duration(milliseconds: 250));
        await Future<void>.delayed(Duration.zero);

        final zeroMilestones = logger.entries
            .map((LogEntry e) => e.message)
            .where((String m) => m.contains('Playback milestone 0s'))
            .toList(growable: false);
        expect(zeroMilestones, hasLength(3));
      },
    );

    test(
      'deduplicates overlapping gapless pre-resolutions and awaits in-flight on skipToIndex',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final players = <FakeAudioEnginePlayer>[];
        final yt2Gate = Completer<void>();
        var yt2ResolveCalls = 0;

        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            if (track.id == 'yt_2') {
              yt2ResolveCalls++;
              await yt2Gate.future;
            }
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(() async {
          if (!yt2Gate.isCompleted) {
            yt2Gate.complete();
          }
          await engine.dispose();
        });

        await engine.setQueue(const <Track>[
          Track(
            id: 'yt_1',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT One',
            artist: 'Artist',
          ),
          Track(
            id: 'yt_2',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT Two',
            artist: 'Artist',
          ),
        ], initialIndex: 0);
        await Future<void>.delayed(Duration.zero);
        final setSourcesCallsBeforeSkip =
            players.first.setAudioSourcesCallCount;
        expect(yt2ResolveCalls, 1);

        // Trigger overlapping pre-resolve via addToQueue (still aroundIndex=0).
        await engine.addToQueue(
          const Track(
            id: 'yt_3',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT Three',
            artist: 'Artist',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(yt2ResolveCalls, 1);

        // User skips directly to index 1 while yt_2 is still in flight;
        // must await the existing resolve rather than calling _loadCurrentMode.
        final skipFuture = engine.skipToIndex(1);
        await Future<void>.delayed(Duration.zero);
        expect(yt2ResolveCalls, 1);

        yt2Gate.complete();
        final skipRes = await skipFuture.timeout(const Duration(seconds: 2));
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(skipRes.isSuccess, isTrue);
        expect(yt2ResolveCalls, 1);
        expect(
          players.first.setAudioSourcesCallCount,
          setSourcesCallsBeforeSkip,
        );
        expect(players.first.loadedSources, hasLength(3));
        expect(engine.state.currentIndex, 1);
        expect(
          logger.entries
              .map((LogEntry e) => e.message)
              .where(
                (String m) =>
                    m.contains('Selected transport=directUri trackId=yt_2'),
              ),
          hasLength(1),
        );
      },
    );

    test(
      'shifts in-flight gapless resolve key on playNext without leaking lock',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final players = <FakeAudioEnginePlayer>[];
        final yt2Gate = Completer<void>();
        var yt2ResolveCalls = 0;

        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            if (track.id == 'yt_2') {
              yt2ResolveCalls++;
              await yt2Gate.future;
            }
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(() async {
          if (!yt2Gate.isCompleted) {
            yt2Gate.complete();
          }
          await engine.dispose();
        });

        await engine.setQueue(const <Track>[
          Track(
            id: 'yt_1',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT One',
            artist: 'Artist',
          ),
          Track(
            id: 'yt_2',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT Two',
            artist: 'Artist',
          ),
        ], initialIndex: 0);
        await Future<void>.delayed(Duration.zero);
        expect(yt2ResolveCalls, 1);

        // Insert yt_inserted at index 1 while yt_2 is in flight, shifting yt_2 to 2.
        await engine.playNext(
          const Track(
            id: 'yt_inserted',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT Inserted',
            artist: 'Artist',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(
          engine.state.queue.map((Track t) => t.id),
          equals(<String>['yt_1', 'yt_inserted', 'yt_2']),
        );
        // Shift kept yt_2 guarded at index 2 so pre-resolve did not re-run it.
        expect(yt2ResolveCalls, 1);

        yt2Gate.complete();
        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(players.first.loadedSources, hasLength(3));
        expect(yt2ResolveCalls, 1);
        expect(
          logger.entries
              .map((LogEntry e) => e.message)
              .where(
                (String m) =>
                    m.contains('Selected transport=directUri trackId=yt_2'),
              ),
          hasLength(1),
        );
      },
    );

    test(
      'ignores intermediate currentIndexStream emissions during gapless reconnect',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final players = <FakeAudioEnginePlayer>[];
        var observedSetSourcesDuringReconnect = false;

        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          retryDelayBuilder: (_) => Duration.zero,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        await engine.setQueue(const <Track>[
          Track(
            id: 'direct_0',
            sourceType: TrackSourceType.directUrl,
            title: 'Direct Zero',
            artist: 'Artist A',
            streamUri: 'https://example.com/direct_0.mp3',
            durationMs: 200000,
          ),
          Track(
            id: 'yt_1',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT One',
            artist: 'Artist B',
            externalId: 'yt_1',
            durationMs: 370241,
          ),
        ], initialIndex: 1);
        await engine.play();
        await Future<void>.delayed(Duration.zero);

        final active = players.first;
        active.emitDuration(const Duration(milliseconds: 370241));
        active.emitPosition(const Duration(seconds: 58));
        await Future<void>.delayed(Duration.zero);

        expect(engine.state.currentIndex, 1);
        final milestonesBeforeReconnect = logger.entries
            .map((LogEntry e) => e.message)
            .where((String m) => m.contains('Playback milestone'))
            .toList();
        expect(
          milestonesBeforeReconnect.any(
            (String m) => m.contains('0s trackId=yt_1'),
          ),
          isTrue,
        );
        expect(
          milestonesBeforeReconnect.any(
            (String m) => m.contains('30s trackId=yt_1'),
          ),
          isTrue,
        );

        active.onSetAudioSources =
            (
              int callNumber,
              List<AudioSource> sources,
              int initialIndex,
              Duration initialPosition,
            ) async {
              observedSetSourcesDuringReconnect = true;
              // Simulate ExoPlayer transiently reporting slot 0 (direct_0) and
              // old position while setAudioSources rebuilds the gapless queue.
              active.emitCurrentIndex(0);
              active.emitPosition(const Duration(milliseconds: 58273));
            };

        active.emitError(Exception('Source error'));
        await Future<void>.delayed(const Duration(milliseconds: 40));

        expect(observedSetSourcesDuringReconnect, isTrue);
        expect(engine.state.currentIndex, 1);
        expect(engine.state.currentTrack?.id, 'yt_1');
        expect(engine.state.isReconnecting, isFalse);

        // Emit position post-reconnect and confirm yt_1 does not duplicate 0s/30s.
        active.emitPosition(const Duration(milliseconds: 58273));
        await Future<void>.delayed(Duration.zero);

        final allMilestones = logger.entries
            .map((LogEntry e) => e.message)
            .where((String m) => m.contains('Playback milestone'))
            .toList();
        expect(
          allMilestones.where((String m) => m.contains('trackId=direct_0')),
          isEmpty,
        );
        expect(
          allMilestones.where(
            (String m) => m.contains('Playback milestone 0s trackId=yt_1'),
          ),
          hasLength(1),
        );
        expect(
          allMilestones.where(
            (String m) => m.contains('Playback milestone 30s trackId=yt_1'),
          ),
          hasLength(1),
        );
      },
    );

    test(
      'rolls back gapless entries when setAudioSources throws during reconnect',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final players = <FakeAudioEnginePlayer>[];

        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          retryDelayBuilder: (_) => Duration.zero,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        await engine.setQueue(const <Track>[
          Track(
            id: 'yt_0',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT Zero',
            artist: 'Artist A',
            externalId: 'yt_0',
          ),
          Track(
            id: 'yt_1',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT One',
            artist: 'Artist B',
            externalId: 'yt_1',
          ),
        ], initialIndex: 0);
        // Allow yt_1 to pre-resolve so _loadedGaplessEntries has [yt_0, yt_1].
        await Future<void>.delayed(const Duration(milliseconds: 30));
        final active = players.first;
        expect(active.loadedSources, hasLength(2));

        // Reconnect rebuilds only yt_0 (yt_1 is deferred to rebuiltUnresolved).
        // Throwing inside setAudioSources must roll back _loadedGaplessEntries
        // so slot 1 still maps to yt_1 after reconnect gives up.
        active.throwOnSetSources = true;
        active.emitError(Exception('Source error'));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(engine.state.isReconnecting, isFalse);
        expect(engine.state.currentIndex, 0);

        active.emitCurrentIndex(1);
        await Future<void>.delayed(Duration.zero);
        expect(engine.state.currentIndex, 1);
        expect(engine.state.currentTrack?.id, 'yt_1');
      },
    );

    test(
      'rolls back single-source loaded entry when setAudioSources throws during reconnect',
      () async {
        final logger = AppLogger(debugPrinter: (_) {});
        final players = <FakeAudioEnginePlayer>[];

        final engine = DualAudioPlaybackEngine(
          streamResolver: _CallbackResolver((
            Track track,
            bool forceRefresh,
          ) async {
            return Result.success(
              ResolvedTrackSource(
                uri: Uri.parse('https://example.com/${track.id}.webm'),
                codec: AudioCodec.ogg,
                requiresBoundedRanges: false,
                mimeType: 'audio/webm',
                clientName: 'visionOs',
              ),
            );
          }),
          sourceBuilder: StreamingSourceBuilder(
            cacheManager: StreamingCacheManager(logger: logger),
            logger: logger,
          ),
          logger: logger,
          retryDelayBuilder: (_) => Duration.zero,
          playerFactory: (_) {
            final p = FakeAudioEnginePlayer();
            players.add(p);
            return p;
          },
        );
        addTearDown(engine.dispose);

        await engine.applySettings(
          crossfadeSeconds: 2,
          gaplessPlayback: false,
          audioQuality: AudioQualityPreference.high,
          playbackSpeed: 1.0,
          networkMode: StreamingNetworkMode.all,
          bufferProfile: BufferProfile.balanced,
          maxCacheSizeMb: 0,
        );

        await engine.setQueue(const <Track>[
          Track(
            id: 'yt_solo',
            sourceType: TrackSourceType.youtubeMusic,
            title: 'YT Solo',
            artist: 'Artist A',
            externalId: 'yt_solo',
          ),
        ], initialIndex: 0);
        await engine.play();
        await Future<void>.delayed(Duration.zero);

        final active = players.first;
        var reconnectCalls = 0;
        active.onSetAudioSources =
            (
              int callNumber,
              List<AudioSource> sources,
              int initialIndex,
              Duration initialPosition,
            ) async {
              reconnectCalls++;
              if (reconnectCalls == 1) {
                throw Exception(
                  'Transient single-source setAudioSources failure',
                );
              }
            };

        active.emitError(Exception('Source error'));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(reconnectCalls, 2);
        expect(engine.state.isReconnecting, isFalse);
        expect(engine.state.activeFailure, isNull);
        expect(engine.state.currentTrack?.id, 'yt_solo');
      },
    );
  });
}

final class _MockAudioPlayer extends Mock implements AudioPlayer {}

final class _MockAudioPipeline extends Mock implements AudioPipeline {}

final class _MockAndroidEqualizer extends Mock implements AndroidEqualizer {}

final class _MockAndroidLoudnessEnhancer extends Mock
    implements AndroidLoudnessEnhancer {}

final class _MockAndroidEqualizerBand extends Mock
    implements AndroidEqualizerBand {}

final class _CallbackResolver implements TrackStreamResolver {
  _CallbackResolver(this._fn, {this.onResolve});

  final Future<Result<ResolvedTrackSource>> Function(
    Track track,
    bool forceRefresh,
  )
  _fn;
  final void Function(bool Function()? isCancelled)? onResolve;

  @override
  void invalidate(String trackId) {}

  @override
  void reportStreamFailure(
    String trackId, {
    String? clientName,
    AudioCodec? codec,
  }) {}

  @override
  Future<Result<ResolvedTrackSource>> resolve(
    Track track, {
    required AudioQualityPreference quality,
    required StreamingNetworkMode networkMode,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) {
    onResolve?.call(isCancelled);
    return _fn(track, forceRefresh);
  }
}

final class _EnrichingTrackingResolver implements TrackStreamResolver {
  _EnrichingTrackingResolver({required this.onReportFailure});

  final void Function(String trackId, {String? clientName, AudioCodec? codec})
  onReportFailure;

  @override
  void invalidate(String trackId) {}

  @override
  void reportStreamFailure(
    String trackId, {
    String? clientName,
    AudioCodec? codec,
  }) {
    onReportFailure(trackId, clientName: clientName, codec: codec);
  }

  @override
  Future<Result<ResolvedTrackSource>> resolve(
    Track track, {
    required AudioQualityPreference quality,
    required StreamingNetworkMode networkMode,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    return Result.success(
      ResolvedTrackSource(
        uri: Uri.parse('https://example.com/audio'),
        codec: forceRefresh ? AudioCodec.aac : AudioCodec.ogg,
        clientName: forceRefresh ? 'ios' : 'androidSdkless',
        artist: 'Rupam Islam & Fossils',
        durationMs: 405000,
      ),
    );
  }
}
