import 'dart:async';

import 'package:flutter_lyric/flutter_lyric.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/lyrics/data/lyrics_repository.dart';
import 'package:orbitune/features/lyrics/domain/lyrics_models.dart';
import 'package:orbitune/features/player/data/orbitune_audio_handler.dart';
import 'package:orbitune/features/player/domain/playback_state.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';

/// Provides Orbitune's [LyricsRepository] singleton.
final lyricsRepositoryProvider = Provider<LyricsRepository>((Ref ref) {
  final repo = LyricsRepository(
    databaseHelper: ref.watch(databaseHelperProvider),
    youTubeMusicRepository: ref.watch(youtubeMusicRepositoryProvider),
    connectivityService: ref.watch(networkConnectivityServiceProvider),
    logger: ref.watch(appLoggerProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// Bridges [OrbituneAudioHandler] playback position & state into `flutter_lyric`
/// v4's [LyricProgressSource] without introducing a separate timer.
final class OrbituneLyricProgressSource implements LyricProgressSource {
  /// Creates an [OrbituneLyricProgressSource] backed by [_handler].
  OrbituneLyricProgressSource(this._handler) {
    _sub = _handler.snapshotStream.listen((PlaybackStateSnapshot snap) {
      if (_disposed) return;
      final stateChanged =
          snap.playing != _lastPlaying ||
          snap.status != _lastStatus ||
          snap.currentIndex != _lastIndex ||
          snap.position != _lastPosition;
      _lastPlaying = snap.playing;
      _lastStatus = snap.status;
      _lastIndex = snap.currentIndex;
      _lastPosition = snap.position;
      if (stateChanged && !_changesController.isClosed) {
        _changesController.add(null);
      }
    });
  }

  final OrbituneAudioHandler _handler;
  final StreamController<void> _changesController =
      StreamController<void>.broadcast();
  late final StreamSubscription<PlaybackStateSnapshot> _sub;

  bool _disposed = false;
  bool _lastPlaying = false;
  PlayerStatus _lastStatus = PlayerStatus.idle;
  int _lastIndex = -1;
  Duration _lastPosition = Duration.zero;

  @override
  Duration get position => _handler.currentSnapshot.position;

  @override
  bool get isAdvancing {
    final snap = _handler.currentSnapshot;
    return snap.playing && snap.status == PlayerStatus.ready;
  }

  @override
  Stream<void> get changes => _changesController.stream;

  /// Releases stream subscription and controller.
  Future<void> dispose() async {
    _disposed = true;
    await _sub.cancel();
    await _changesController.close();
  }
}

/// Manages resolved lyrics and sync offset for the currently playing track.
final currentTrackLyricsProvider =
    AsyncNotifierProvider<CurrentTrackLyricsNotifier, LyricsEntry?>(
      CurrentTrackLyricsNotifier.new,
    );

/// Reactive ViewModel loading lyrics for the active track and exposing
/// `.lrc` import, online refresh, and manual sync offset (`±ms`) actions.
class CurrentTrackLyricsNotifier extends AsyncNotifier<LyricsEntry?> {
  @override
  Future<LyricsEntry?> build() async {
    final track = ref.watch(
      playerNotifierProvider.select(
        (PlaybackStateSnapshot s) => s.currentTrack,
      ),
    );
    if (track == null) {
      return null;
    }
    final res = await ref
        .read(lyricsRepositoryProvider)
        .loadLyricsForTrack(track);
    return switch (res) {
      Success<LyricsEntry?>(:final value) => value,
      FailureResult<LyricsEntry?>(:final failure) => throw failure,
    };
  }

  /// Refreshes lyrics from online providers for the active track.
  Future<Result<LyricsEntry?>> refreshOnline() async {
    final track = ref.read(playerNotifierProvider).currentTrack;
    if (track == null) {
      return const Result.success(null);
    }
    state = const AsyncValue<LyricsEntry?>.loading();
    final res = await ref
        .read(lyricsRepositoryProvider)
        .loadLyricsForTrack(track, forceRemoteRefresh: true);
    state = switch (res) {
      Success<LyricsEntry?>(:final value) => AsyncValue<LyricsEntry?>.data(
        value,
      ),
      FailureResult<LyricsEntry?>(:final failure) =>
        AsyncValue<LyricsEntry?>.error(failure, StackTrace.current),
    };
    return res;
  }

  /// Imports raw `.lrc` or `.txt` lyrics content for [track].
  Future<Result<LyricsEntry>> importLyrics(
    Track track,
    String rawContent,
  ) async {
    final res = await ref
        .read(lyricsRepositoryProvider)
        .importCustomLyrics(track, rawContent);
    if (res case Success<LyricsEntry>(:final value)) {
      state = AsyncValue<LyricsEntry?>.data(value);
    }
    return res;
  }

  /// Adjusts manual sync offset by [deltaMs] (or resets to `0` if [reset]).
  Future<Result<int>> adjustOffset({
    int deltaMs = 0,
    bool reset = false,
  }) async {
    final current = state.asData?.value;
    if (current == null) {
      return const Result.success(0);
    }
    final nextOffset = reset ? 0 : (current.offsetMs + deltaMs);
    final res = await ref
        .read(lyricsRepositoryProvider)
        .updateOffsetMs(current.trackKey, nextOffset);
    if (res case Success<int>(:final value)) {
      state = AsyncValue<LyricsEntry?>.data(current.copyWith(offsetMs: value));
    }
    return res;
  }

  /// Clears cached lyrics for the current track.
  Future<Result<void>> clearCurrent() async {
    final current = state.asData?.value;
    if (current == null) {
      return const Result.success(null);
    }
    final res = await ref
        .read(lyricsRepositoryProvider)
        .clearLyrics(current.trackKey);
    if (res.isSuccess) {
      state = const AsyncValue<LyricsEntry?>.data(null);
    }
    return res;
  }
}
