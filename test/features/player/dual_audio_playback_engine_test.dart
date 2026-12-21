import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/data/audio_engine_player.dart';
import 'package:orbitune/features/player/data/dual_audio_playback_engine.dart';
import 'package:orbitune/features/player/data/streaming_cache_manager.dart';
import 'package:orbitune/features/player/data/streaming_source_builder.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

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
  final Duration _duration = const Duration(seconds: 60);
  bool _playing = false;
  EngineProcessingState _processingState = EngineProcessingState.idle;
  int? _currentIndex;
  double _volume = 1.0;
  double speed = 1.0;
  EngineLoopMode loopMode = EngineLoopMode.off;
  bool shuffleEnabled = false;
  int setAudioSourcesCallCount = 0;
  bool throwOnSetSources = false;

  bool? lastLoudnessEnabled;
  double? lastLoudnessGainDb;
  bool? lastFallbackEqEnabled;
  List<double> lastFallbackEqBands = const <double>[];
  Future<void> Function()? onPlayFuture;

  void emitPosition(Duration pos) {
    _position = pos;
    _positionController.add(pos);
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
    lastLoudnessEnabled = enabled;
    lastLoudnessGainDb = targetGainDb;
  }

  @override
  Future<void> setFallbackEqualizer({
    required bool enabled,
    required List<double> bandGainsDb,
  }) async {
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
        expect(reportedFailures.first.codec, AudioCodec.ogg);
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
        expect(players[0].loadedSources.length, 3);
        resolveGate.complete();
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
  });
}

final class _CallbackResolver implements TrackStreamResolver {
  _CallbackResolver(this._fn);

  final Future<Result<ResolvedTrackSource>> Function(
    Track track,
    bool forceRefresh,
  )
  _fn;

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
  }) => _fn(track, forceRefresh);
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
