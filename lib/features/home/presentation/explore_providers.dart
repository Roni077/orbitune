import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';

/// Immutable UI state for Explore (`#4`).
final class ExploreState {
  /// Creates an [ExploreState].
  const ExploreState({
    this.isLoading = true,
    this.isStale = false,
    this.data,
    this.failure,
  });

  /// Whether Explore data is loading.
  final bool isLoading;

  /// Whether cached Explore data is stale (offline fallback).
  final bool isStale;

  /// Loaded charts, new releases, genres, and moods.
  final YtmExploreData? data;

  /// Failure returned when Explore could not load.
  final AppFailure? failure;

  /// Returns a copy with updated fields.
  ExploreState copyWith({
    bool? isLoading,
    bool? isStale,
    YtmExploreData? data,
    AppFailure? failure,
    bool clearFailure = false,
  }) => ExploreState(
    isLoading: isLoading ?? this.isLoading,
    isStale: isStale ?? this.isStale,
    data: data ?? this.data,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

/// ViewModel managing Explore (`#4`) charts, releases, genres, and moods.
class ExploreNotifier extends Notifier<ExploreState> {
  bool _disposed = false;
  bool _started = false;

  @override
  ExploreState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
    });
    if (!_started) {
      _started = true;
      unawaited(Future<void>.microtask(() => refresh()));
    }
    return const ExploreState(isLoading: true);
  }

  /// Fetches or refreshes Explore data from [YouTubeMusicRepository].
  Future<void> refresh({bool forceRefresh = false}) async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true, clearFailure: true);

    final res = await ref
        .read(youtubeMusicRepositoryProvider)
        .getExploreData(forceRefresh: forceRefresh);
    if (_disposed) return;

    switch (res) {
      case Success<CachedResponse<YtmExploreData>>(:final value):
        state = state.copyWith(
          isLoading: false,
          isStale: value.isStale,
          data: value.data,
          clearFailure: true,
        );
      case FailureResult<CachedResponse<YtmExploreData>>(:final failure):
        state = state.copyWith(isLoading: false, failure: failure);
    }
  }

  /// Loads playlists inside a selected genre or mood [category].
  Future<Result<List<YtmDiscoveryItem>>> loadCategoryPlaylists(
    YtmCategoryTile category,
  ) => ref.read(youtubeMusicRepositoryProvider).getCategoryPlaylists(category);
}

/// Provides reactive [ExploreState] for Explore (`#4`).
final exploreNotifierProvider = NotifierProvider<ExploreNotifier, ExploreState>(
  ExploreNotifier.new,
);
