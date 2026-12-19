import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/database/database_helper.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/features/player/data/dual_audio_playback_engine.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/data/queue_persistence_repository.dart';
import 'package:orbitune/features/player/data/streaming_cache_manager.dart';
import 'package:orbitune/features/player/data/streaming_source_builder.dart';
import 'package:orbitune/features/player/data/visualizer_service.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';

/// Constructs a complete [OrbituneAudioHandler] with all required engine,
/// cache, connectivity, and SQLite persistence dependencies.
OrbituneAudioHandler createOrbituneAudioHandler({
  required DatabaseHelper databaseHelper,
  required AppLogger logger,
  NetworkConnectivityService? connectivityService,
  AudioEnginePlayerFactory? playerFactory,
  AudioSessionAdapter? sessionAdapter,
  Future<Directory> Function()? cacheDirectoryProvider,
  StreamingCacheManager? cacheManager,
  QueuePersistenceRepository? persistenceRepository,
  YouTubeStreamResolverDelegate? youTubeDelegate,
  void Function(String trackId)? onInvalidateStream,
  void Function(String trackId, {String? clientName, AudioCodec? codec})?
  onReportStreamFailure,
}) {
  final connectivity = connectivityService ?? NetworkConnectivityService();
  final persistence =
      persistenceRepository ??
      QueuePersistenceRepository(
        databaseHelper: databaseHelper,
        logger: logger,
      );
  final resolvedCacheManager =
      cacheManager ??
      StreamingCacheManager(
        logger: logger,
        baseDirectoryProvider: cacheDirectoryProvider,
      );
  final sourceBuilder = StreamingSourceBuilder(
    cacheManager: resolvedCacheManager,
  );
  final streamResolver = DefaultTrackStreamResolver(
    connectivityService: connectivity,
    youTubeDelegate: youTubeDelegate,
    onInvalidateTrack: onInvalidateStream,
    onReportFailure: onReportStreamFailure,
  );
  final engine = DualAudioPlaybackEngine(
    streamResolver: streamResolver,
    sourceBuilder: sourceBuilder,
    logger: logger,
    playerFactory: playerFactory,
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
        }) async {
          await persistence.markTrackPlayQualified(
            track,
            durationPlayedMs: durationPlayedMs,
            completed: completed,
          );
        },
  );

  return OrbituneAudioHandler(
    engine: engine,
    persistence: persistence,
    logger: logger,
    sessionAdapter: sessionAdapter,
  );
}

/// Provides the device connectivity and streaming network policy checker.
final networkConnectivityServiceProvider = Provider<NetworkConnectivityService>(
  (Ref ref) => NetworkConnectivityService(),
);

/// Provides the disk cache manager for progressive remote audio streams.
final streamingCacheManagerProvider = Provider<StreamingCacheManager>(
  (Ref ref) => StreamingCacheManager(logger: ref.watch(appLoggerProvider)),
);

/// Provides the SQLite persistence repository for queue state, history, and
/// favorites.
final queuePersistenceRepositoryProvider = Provider<QueuePersistenceRepository>(
  (Ref ref) => QueuePersistenceRepository(
    databaseHelper: ref.watch(databaseHelperProvider),
    logger: ref.watch(appLoggerProvider),
  ),
);

/// Provides the optional native Android FFT / deterministic fallback
/// visualizer service.
final visualizerServiceProvider = Provider<VisualizerService>(
  (Ref ref) => const VisualizerService(),
);

/// Provides the [OrbituneAudioHandler] singleton (overridden in `main.dart`
/// after `AudioService.init` when available).
final audioHandlerProvider = Provider<OrbituneAudioHandler>((Ref ref) {
  final handler = createOrbituneAudioHandler(
    databaseHelper: ref.watch(databaseHelperProvider),
    logger: ref.watch(appLoggerProvider),
    connectivityService: ref.watch(networkConnectivityServiceProvider),
    cacheManager: ref.watch(streamingCacheManagerProvider),
    persistenceRepository: ref.watch(queuePersistenceRepositoryProvider),
    youTubeDelegate: ref.watch(youTubeStreamDelegateProvider),
    onInvalidateStream: ref.watch(youTubeStreamInvalidateProvider),
    onReportStreamFailure: ref.watch(youTubeStreamReportFailureProvider),
  );
  ref.onDispose(() {
    unawaited(handler.disposeHandler());
  });
  return handler;
});

/// Reactive ViewModel exposing [PlaybackStateSnapshot] and player actions for
/// the Mini-Player, Now Playing (`#11`), and Queue (`#12`) screens.
final playerNotifierProvider =
    NotifierProvider<PlayerNotifier, PlaybackStateSnapshot>(PlayerNotifier.new);

/// Exposes active [SleepTimerState] updates from [OrbituneAudioHandler].
final sleepTimerProvider = StreamProvider<SleepTimerState>((Ref ref) {
  return ref.watch(audioHandlerProvider).sleepTimerStream;
});

/// Queries whether [trackId] is currently saved in the `favorites` table.
final isTrackFavoriteProvider = FutureProvider.family<bool, String>((
  Ref ref,
  String trackId,
) {
  return ref.watch(queuePersistenceRepositoryProvider).isFavoriteSong(trackId);
});

/// Riverpod [Notifier] coordinating [OrbituneAudioHandler], [AppSettings]
/// synchronization, startup queue restoration, and lifecycle pauses.
class PlayerNotifier extends Notifier<PlaybackStateSnapshot> {
  StreamSubscription<PlaybackStateSnapshot>? _snapshotSub;
  AppLifecycleListener? _lifecycleListener;
  bool _restoredOnce = false;

  OrbituneAudioHandler get _handler => ref.read(audioHandlerProvider);

  @override
  PlaybackStateSnapshot build() {
    final handler = ref.watch(audioHandlerProvider);
    final initialSettings = ref.read(settingsProvider);

    unawaited(handler.applySettings(initialSettings));

    ref.listen<AppSettings>(settingsProvider, (
      AppSettings? previous,
      AppSettings next,
    ) {
      unawaited(handler.applySettings(next));
    });

    _snapshotSub?.cancel();
    _snapshotSub = handler.snapshotStream.skip(1).listen((
      PlaybackStateSnapshot snapshot,
    ) {
      state = snapshot;
    });

    _lifecycleListener?.dispose();
    _lifecycleListener = AppLifecycleListener(
      onPause: () {
        unawaited(handler.handleAppBackgrounded());
      },
      onDetach: () {
        unawaited(handler.persistPositionNow());
      },
    );

    if (!_restoredOnce) {
      _restoredOnce = true;
      unawaited(handler.restorePersistedQueueIfEmpty());
    }

    ref.onDispose(() {
      unawaited(_snapshotSub?.cancel());
      _snapshotSub = null;
      _lifecycleListener?.dispose();
      _lifecycleListener = null;
    });

    return handler.currentSnapshot;
  }

  /// Plays a single [track], replacing the active queue and seeding Up Next
  /// suggestions when playing an isolated remote track so Skip Next is active.
  Future<Result<void>> playTrack(Track track) async {
    final res = await _handler.playTracks(
      <Track>[track],
      initialIndex: 0,
      autoPlay: true,
    );
    if (res.isSuccess && track.sourceType == TrackSourceType.youtubeMusic) {
      unawaited(_enqueueRelatedUpNext(track));
    }
    return res;
  }

  Future<void> _enqueueRelatedUpNext(Track track) async {
    try {
      final videoId = (track.externalId != null && track.externalId!.isNotEmpty)
          ? track.externalId!
          : track.id;
      final relatedRes = await ref
          .read(youtubeMusicRepositoryProvider)
          .getRelatedSongs(videoId);
      if (relatedRes case Success<List<YtmDiscoveryItem>>(:final value)) {
        final candidates = value
            .where(
              (YtmDiscoveryItem item) => item.isPlayable && item.id != track.id,
            )
            .take(10)
            .toList(growable: false);
        for (final item in candidates) {
          if (state.currentTrack?.id != track.id) {
            break;
          }
          await _handler.enqueueTrack(item.toTrack());
        }
      }
    } catch (_) {
      // Best-effort Up Next seeding; ignore offline/repository errors.
    }
  }

  /// Plays [tracks] starting at [initialIndex].
  Future<Result<void>> playQueue(List<Track> tracks, {int initialIndex = 0}) =>
      _handler.playTracks(tracks, initialIndex: initialIndex, autoPlay: true);

  /// Toggles play/pause on the active track.
  Future<void> togglePlayPause() =>
      state.playing ? _handler.pause() : _handler.play();

  /// Skips to the next track.
  Future<void> skipNext() => _handler.skipToNext();

  /// Restarts the active track or skips to the previous track.
  Future<void> skipPrevious() => _handler.skipToPrevious();

  /// Jumps directly to queue item [index].
  Future<void> skipToIndex(int index) => _handler.skipToQueueItem(index);

  /// Seeks to [position].
  Future<void> seekTo(Duration position) => _handler.seek(position);

  /// Seeks forward by 10 seconds.
  Future<void> seekForward() => _handler.fastForward();

  /// Seeks backward by 10 seconds.
  Future<void> seekBackward() => _handler.rewind();

  /// Toggles shuffle mode.
  Future<void> toggleShuffle() => _handler.setShuffleMode(
    state.shuffleEnabled
        ? AudioServiceShuffleMode.none
        : AudioServiceShuffleMode.all,
  );

  /// Cycles repeat mode (`off` -> `all` -> `one` -> `off`).
  Future<void> cycleRepeatMode() {
    final next = switch (state.repeatMode) {
      OrbituneRepeatMode.off => AudioServiceRepeatMode.all,
      OrbituneRepeatMode.all => AudioServiceRepeatMode.one,
      OrbituneRepeatMode.one => AudioServiceRepeatMode.none,
    };
    return _handler.setRepeatMode(next);
  }

  /// Sets playback speed (`0.5x`–`2.0x`) and persists it in [AppSettings].
  Future<void> setSpeed(double speed) async {
    await _handler.setSpeed(speed);
    await ref
        .read(settingsProvider.notifier)
        .updateSettings((AppSettings s) => s.copyWith(playbackSpeed: speed));
  }

  /// Inserts [track] immediately after the current track.
  Future<Result<void>> playNext(Track track) => _handler.playTrackNext(track);

  /// Appends [track] to the end of the queue.
  Future<Result<void>> addToQueue(Track track) => _handler.enqueueTrack(track);

  /// Removes queue entry at [index].
  Future<void> removeFromQueue(int index) => _handler.removeQueueItemAt(index);

  /// Reorders queue entry from [oldIndex] to [newIndex].
  Future<void> reorderQueue(int oldIndex, int newIndex) =>
      _handler.reorderQueue(oldIndex, newIndex);

  /// Clears all items from the active queue.
  Future<void> clearQueue() => _handler.clearQueue();

  /// Retries playback after a network or stream error.
  Future<Result<void>> retryPlayback() => _handler.retryActiveTrack();

  /// Toggles favorite status for [track] in SQLite `favorites`.
  Future<Result<bool>> toggleFavorite(Track track) async {
    final res = await ref
        .read(queuePersistenceRepositoryProvider)
        .toggleFavoriteSong(track);
    ref.invalidate(isTrackFavoriteProvider(track.id));
    return res;
  }

  /// Saves the current queue as a persistent playlist named [name].
  Future<Result<String>> saveQueueAsPlaylist(String name) => ref
      .read(queuePersistenceRepositoryProvider)
      .saveQueueAsPlaylist(name: name, tracks: state.queue);

  /// Starts a single-shot sleep timer pausing playback after [duration].
  void startSleepTimer(Duration duration) => _handler.startSleepTimer(duration);

  /// Enables or disables pausing automatically when the current track ends.
  void setStopAfterCurrentTrack(bool enabled) =>
      _handler.setStopAfterCurrentTrack(enabled);

  /// Cancels any active sleep timer.
  void cancelSleepTimer() => _handler.cancelSleepTimer();
}
