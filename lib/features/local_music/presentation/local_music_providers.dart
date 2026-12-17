import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/local_music/data/local_music_repository.dart';
import 'package:orbitune/features/local_music/data/local_music_scanner.dart';
import 'package:orbitune/features/local_music/domain/local_music_models.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:permission_handler/permission_handler.dart';

/// Provides [LocalMediaScanner] (overridable in unit/widget tests).
final localMediaScannerProvider = Provider<LocalMediaScanner>(
  (Ref ref) => MethodChannelLocalMediaScanner(),
);

/// Provides [LocalMusicRepository] backed by SQLite and [LocalMediaScanner].
final localMusicRepositoryProvider = Provider<LocalMusicRepository>(
  (Ref ref) => LocalMusicRepository(
    databaseHelper: ref.watch(databaseHelperProvider),
    scanner: ref.watch(localMediaScannerProvider),
    logger: ref.watch(appLoggerProvider),
  ),
);

/// Active sort order on Local Music (`#15`).
final localTrackSortProvider =
    NotifierProvider<LocalTrackSortNotifier, LocalTrackSort>(
      LocalTrackSortNotifier.new,
    );

/// State notifier holding [LocalTrackSort].
final class LocalTrackSortNotifier extends Notifier<LocalTrackSort> {
  @override
  LocalTrackSort build() => LocalTrackSort.title;

  /// Sets the active [sort].
  void setSort(LocalTrackSort sort) => state = sort;
}

/// Active search query on Local Music (`#15`).
final localMusicQueryProvider =
    NotifierProvider<LocalMusicQueryNotifier, String>(
      LocalMusicQueryNotifier.new,
    );

/// State notifier holding local music search filter text.
final class LocalMusicQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  /// Updates the filter query.
  void setQuery(String value) => state = value;
}

/// State emitted by [LocalMusicNotifier].
final class LocalMusicState {
  /// Creates a [LocalMusicState].
  const LocalMusicState({
    this.isScanning = false,
    this.tracks = const <Track>[],
    this.folders = const <LocalFolderGroup>[],
    this.recentLocal = const <Track>[],
    this.favoriteLocal = const <Track>[],
    this.failure,
    this.hasScannedOnce = false,
  });

  /// Whether a MediaStore or folder scan is currently running.
  final bool isScanning;

  /// All indexed local tracks matching current sort/query.
  final List<Track> tracks;

  /// Folder buckets grouped via `package:path`.
  final List<LocalFolderGroup> folders;

  /// Recently played local tracks (`FEAT-16-13`).
  final List<Track> recentLocal;

  /// Favorite local songs (`FEAT-16-14`).
  final List<Track> favoriteLocal;

  /// Optional permission or scan failure.
  final AppFailure? failure;

  /// Whether at least one scan attempt completed.
  final bool hasScannedOnce;

  /// Returns a copy with updated fields.
  LocalMusicState copyWith({
    bool? isScanning,
    List<Track>? tracks,
    List<LocalFolderGroup>? folders,
    List<Track>? recentLocal,
    List<Track>? favoriteLocal,
    AppFailure? failure,
    bool clearFailure = false,
    bool? hasScannedOnce,
  }) {
    return LocalMusicState(
      isScanning: isScanning ?? this.isScanning,
      tracks: tracks ?? this.tracks,
      folders: folders ?? this.folders,
      recentLocal: recentLocal ?? this.recentLocal,
      favoriteLocal: favoriteLocal ?? this.favoriteLocal,
      failure: clearFailure ? null : (failure ?? this.failure),
      hasScannedOnce: hasScannedOnce ?? this.hasScannedOnce,
    );
  }
}

/// Coordinates scanning, sorting, folder browsing, and local favorites/recents.
final localMusicNotifierProvider =
    NotifierProvider<LocalMusicNotifier, LocalMusicState>(
      LocalMusicNotifier.new,
    );

/// Riverpod [Notifier] powering Local Music (`#15`).
final class LocalMusicNotifier extends Notifier<LocalMusicState> {
  @override
  LocalMusicState build() {
    ref.watch(localTrackSortProvider);
    ref.watch(localMusicQueryProvider);
    Future<void>.microtask(loadIndexed);
    return const LocalMusicState(isScanning: true);
  }

  LocalMusicRepository get _repo => ref.read(localMusicRepositoryProvider);

  /// Loads currently indexed local tracks from SQLite without prompting for
  /// new platform scans.
  Future<void> loadIndexed() async {
    final sort = ref.read(localTrackSortProvider);
    final query = ref.read(localMusicQueryProvider);

    final tracksRes = await _repo.getLocalTracks(sort: sort, query: query);
    final recentRes = await _repo.getRecentlyPlayedLocalTracks();
    final favRes = await _repo.getFavoriteLocalTracks();

    if (tracksRes case FailureResult<List<Track>>(:final failure)) {
      state = state.copyWith(isScanning: false, failure: failure);
      return;
    }

    final tracks = tracksRes.valueOrNull ?? const <Track>[];
    state = state.copyWith(
      isScanning: false,
      tracks: tracks,
      folders: LocalMusicRepository.groupByFolders(tracks),
      recentLocal: recentRes.valueOrNull ?? const <Track>[],
      favoriteLocal: favRes.valueOrNull ?? const <Track>[],
      clearFailure: true,
    );
  }

  /// Scans Android `MediaStore` and refreshes indexed local music.
  Future<void> scanDeviceMediaStore() async {
    state = state.copyWith(isScanning: true, clearFailure: true);
    final res = await _repo.scanAndIndexMediaStore();
    if (res case FailureResult<List<Track>>(:final failure)) {
      await loadIndexed();
      state = state.copyWith(
        isScanning: false,
        failure: failure,
        hasScannedOnce: true,
      );
      return;
    }
    await loadIndexed();
    state = state.copyWith(hasScannedOnce: true);
  }

  /// Scans a specific user-chosen folder path via `package:path`.
  Future<Result<int>> scanFolder(String directoryPath) async {
    state = state.copyWith(isScanning: true, clearFailure: true);
    final res = await _repo.scanAndIndexDirectory(directoryPath);
    await loadIndexed();
    state = state.copyWith(hasScannedOnce: true);
    return res.fold(
      onSuccess: (List<Track> list) => Result.success(list.length),
      onFailure: (AppFailure f) {
        state = state.copyWith(failure: f);
        return Result.failure(f);
      },
    );
  }

  /// Opens Android app settings when storage permission is permanently denied.
  Future<bool> openSystemSettings() => openAppSettings();
}
