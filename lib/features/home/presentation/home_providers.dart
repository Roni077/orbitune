import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';

/// Favorite shortcut item displayed in the Home "Quick Favorites" shelf.
final class HomeFavoriteItem {
  /// Creates a [HomeFavoriteItem].
  const HomeFavoriteItem({
    required this.entityType,
    required this.entityId,
    required this.title,
    this.subtitle,
    this.artworkUrl,
  });

  /// One of `song`, `artist`, `album`, or `playlist`.
  final String entityType;

  /// Primary ID of the favorited entity.
  final String entityId;

  /// Display title.
  final String title;

  /// Artist or secondary label.
  final String? subtitle;

  /// Artwork URL.
  final String? artworkUrl;

  /// Converts this favorite into a [YtmDiscoveryItem] for shared cards.
  YtmDiscoveryItem toDiscoveryItem() {
    final kind = switch (entityType) {
      'artist' => YtmItemKind.artist,
      'album' => YtmItemKind.album,
      'playlist' => YtmItemKind.playlist,
      _ => YtmItemKind.song,
    };
    return YtmDiscoveryItem(
      id: entityId,
      kind: kind,
      title: title,
      subtitle: subtitle ?? '',
      artworkUrl: artworkUrl,
    );
  }
}

/// Immutable state driving the Home Dashboard (`#3`).
final class HomeDashboardState {
  /// Creates a [HomeDashboardState].
  const HomeDashboardState({
    this.isLoading = true,
    this.isOffline = false,
    this.isStale = false,
    this.failure,
    this.continueTrack,
    this.continuePosition = Duration.zero,
    this.recentlyPlayed = const <Track>[],
    this.quickFavorites = const <HomeFavoriteItem>[],
    this.recentlyAdded = const <Track>[],
    this.ytmSections = const <YtmHomeSection>[],
    this.exploreData,
  });

  /// Whether initial load or manual refresh is active.
  final bool isLoading;

  /// Whether connectivity is currently offline.
  final bool isOffline;

  /// Whether displayed YouTube Music shelves came from stale cache.
  final bool isStale;

  /// Optional error encountered while refreshing remote shelves.
  final AppFailure? failure;

  /// Persisted active queue track for "Continue Listening".
  final Track? continueTrack;

  /// Saved offset for [continueTrack].
  final Duration continuePosition;

  /// Tracks ordered by `last_played_at_ms DESC`.
  final List<Track> recentlyPlayed;

  /// Recent favorite items across songs, artists, albums, and playlists.
  final List<HomeFavoriteItem> quickFavorites;

  /// Recently added tracks from local SQLite storage.
  final List<Track> recentlyAdded;

  /// Normalized home shelves from YouTube Music.
  final List<YtmHomeSection> ytmSections;

  /// Aggregated Explore payload supplying Charts, New Releases, Genres & Moods.
  final YtmExploreData? exploreData;

  /// Whether any personal or discovery section has items to display.
  bool get hasAnyContent =>
      continueTrack != null ||
      recentlyPlayed.isNotEmpty ||
      quickFavorites.isNotEmpty ||
      recentlyAdded.isNotEmpty ||
      ytmSections.isNotEmpty ||
      (exploreData != null &&
          (exploreData!.charts.trendingSongs.isNotEmpty ||
              exploreData!.newReleases.isNotEmpty ||
              exploreData!.genres.isNotEmpty ||
              exploreData!.moods.isNotEmpty));

  /// Returns items mapped for a canonical section identifier from
  /// `AppConstants.defaultHomeSectionOrder`, optionally excluding item keys
  /// already shown in earlier Home sections to avoid duplicate shelves.
  List<YtmDiscoveryItem> itemsForSection(
    String sectionId, {
    Set<String>? excludeKeys,
  }) {
    final raw = switch (sectionId) {
      'dailyDiscovery' => () {
        final combined = <YtmDiscoveryItem>[];
        for (final s in ytmSections) {
          combined.addAll(s.items.take(4));
        }
        return _dedupeItems(combined).take(12).toList(growable: false);
      }(),
      'trending' => () {
        final chartSongs =
            exploreData?.charts.trendingSongs ?? const <YtmDiscoveryItem>[];
        if (chartSongs.isNotEmpty) return chartSongs;
        return _itemsWithTag('trending');
      }(),
      'popularSongs' => () {
        final tagged = _itemsWithTag('popularSongs');
        if (tagged.isNotEmpty) return tagged;
        return _playableFallback();
      }(),
      'popularAlbums' => () {
        final tagged = _itemsWithTag('popularAlbums');
        if (tagged.isNotEmpty) return tagged;
        return exploreData?.popularAlbums ?? const <YtmDiscoveryItem>[];
      }(),
      'popularArtists' => () {
        final fromCharts =
            exploreData?.charts.topArtists ?? const <YtmDiscoveryItem>[];
        if (fromCharts.isNotEmpty) return fromCharts;
        return _itemsOfKind(YtmItemKind.artist);
      }(),
      'newReleases' => () {
        final releases = exploreData?.newReleases ?? const <YtmDiscoveryItem>[];
        if (releases.isNotEmpty) return releases;
        return _itemsWithTag('newReleases');
      }(),
      'recommendedPlaylists' => () {
        final tagged = _itemsWithTag('recommendedPlaylists');
        if (tagged.isNotEmpty) return tagged;
        return _itemsOfKind(YtmItemKind.playlist);
      }(),
      'suggestedMusic' => () {
        final tagged = _itemsWithTag('suggestedMusic');
        if (tagged.isNotEmpty) return tagged;
        if (ytmSections.length > 1) {
          return ytmSections
              .skip(1)
              .expand((YtmHomeSection s) => s.items)
              .toList(growable: false);
        }
        return const <YtmDiscoveryItem>[];
      }(),
      'chartsPreview' =>
        exploreData?.charts.trendingSongs ?? const <YtmDiscoveryItem>[],
      _ => const <YtmDiscoveryItem>[],
    };

    final deduped = _dedupeItems(raw);
    if (excludeKeys == null) {
      return deduped;
    }

    final unique = <YtmDiscoveryItem>[];
    for (final item in deduped) {
      final key = '${item.kind.name}_${item.id}';
      if (excludeKeys.add(key)) {
        unique.add(item);
      }
    }
    return unique;
  }

  List<YtmDiscoveryItem> _itemsWithTag(String tag) {
    final out = <YtmDiscoveryItem>[];
    for (final s in ytmSections) {
      if (s.categoryTag == tag) {
        out.addAll(s.items);
      }
    }
    return out;
  }

  List<YtmDiscoveryItem> _itemsOfKind(YtmItemKind kind) {
    final out = <YtmDiscoveryItem>[];
    for (final s in ytmSections) {
      out.addAll(s.items.where((YtmDiscoveryItem i) => i.kind == kind));
    }
    return _dedupeItems(out);
  }

  List<YtmDiscoveryItem> _playableFallback() {
    final out = <YtmDiscoveryItem>[];
    for (final s in ytmSections) {
      out.addAll(s.items.where((YtmDiscoveryItem i) => i.isPlayable));
    }
    return _dedupeItems(out);
  }

  static List<YtmDiscoveryItem> _dedupeItems(List<YtmDiscoveryItem> list) {
    final seen = <String>{};
    final out = <YtmDiscoveryItem>[];
    for (final item in list) {
      if (seen.add('${item.kind.name}_${item.id}')) {
        out.add(item);
      }
    }
    return out;
  }

  /// Returns a copy with updated fields.
  HomeDashboardState copyWith({
    bool? isLoading,
    bool? isOffline,
    bool? isStale,
    AppFailure? failure,
    bool clearFailure = false,
    Track? continueTrack,
    Duration? continuePosition,
    List<Track>? recentlyPlayed,
    List<HomeFavoriteItem>? quickFavorites,
    List<Track>? recentlyAdded,
    List<YtmHomeSection>? ytmSections,
    YtmExploreData? exploreData,
  }) => HomeDashboardState(
    isLoading: isLoading ?? this.isLoading,
    isOffline: isOffline ?? this.isOffline,
    isStale: isStale ?? this.isStale,
    failure: clearFailure ? null : (failure ?? this.failure),
    continueTrack: continueTrack ?? this.continueTrack,
    continuePosition: continuePosition ?? this.continuePosition,
    recentlyPlayed: recentlyPlayed ?? this.recentlyPlayed,
    quickFavorites: quickFavorites ?? this.quickFavorites,
    recentlyAdded: recentlyAdded ?? this.recentlyAdded,
    ytmSections: ytmSections ?? this.ytmSections,
    exploreData: exploreData ?? this.exploreData,
  );
}

/// Riverpod [Notifier] coordinating local SQLite personal sections and
/// YouTube Music discovery shelves for Home (`#3`).
class HomeNotifier extends Notifier<HomeDashboardState> {
  bool _disposed = false;
  bool _started = false;

  @override
  HomeDashboardState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
    });
    if (!_started) {
      _started = true;
      unawaited(Future<void>.microtask(() => refresh()));
    }
    return const HomeDashboardState(isLoading: true);
  }

  /// Refreshes local SQLite sections and YouTube Music discovery data.
  Future<void> refresh({bool forceRefresh = false}) async {
    if (_disposed) return;
    state = state.copyWith(isLoading: true, clearFailure: true);

    final db = ref.read(databaseHelperProvider);
    final persistence = ref.read(queuePersistenceRepositoryProvider);
    final connectivity = ref.read(networkConnectivityServiceProvider);
    final ytmRepo = ref.read(youtubeMusicRepositoryProvider);

    final restoredRes = await persistence.restoreQueueState();
    final recentRows = await db.getRecentlyPlayedTracks(limit: 16);
    final addedRows = await db.getRecentlyAddedTracks(limit: 16);
    final favRows = await db.getFavoritesByType(limit: 16);
    final isConnected = await connectivity.isConnected();

    if (_disposed) return;

    Track? continueTrack;
    var continuePos = Duration.zero;
    if (restoredRes case Success(:final value)) {
      if (value.queue.isNotEmpty &&
          value.currentIndex >= 0 &&
          value.currentIndex < value.queue.length) {
        continueTrack = value.queue[value.currentIndex];
        continuePos = value.position;
      }
    }

    final recentlyPlayed = recentRows
        .map(Track.fromSqliteRow)
        .toList(growable: false);
    final recentlyAdded = addedRows
        .map(Track.fromSqliteRow)
        .toList(growable: false);
    final quickFavorites = favRows
        .map(
          (Map<String, Object?> row) => HomeFavoriteItem(
            entityType: row['entity_type'] as String? ?? 'song',
            entityId: row['entity_id'] as String? ?? '',
            title: row['title'] as String? ?? '',
            subtitle: row['subtitle'] as String?,
            artworkUrl: row['artwork_url'] as String?,
          ),
        )
        .where((HomeFavoriteItem f) => f.entityId.isNotEmpty)
        .toList(growable: false);

    state = state.copyWith(
      isOffline: !isConnected,
      continueTrack: continueTrack,
      continuePosition: continuePos,
      recentlyPlayed: recentlyPlayed,
      quickFavorites: quickFavorites,
      recentlyAdded: recentlyAdded,
    );

    final homeRes = await ytmRepo.getHomeSections(forceRefresh: forceRefresh);
    final exploreRes = await ytmRepo.getExploreData(forceRefresh: forceRefresh);

    if (_disposed) return;

    var isStale = false;
    AppFailure? failure;
    var ytmSections = state.ytmSections;
    var exploreData = state.exploreData;

    switch (homeRes) {
      case Success<CachedResponse<List<YtmHomeSection>>>(:final value):
        ytmSections = value.data;
        isStale = isStale || value.isStale;
      case FailureResult<CachedResponse<List<YtmHomeSection>>>(
        failure: final f,
      ):
        failure = f;
    }

    switch (exploreRes) {
      case Success<CachedResponse<YtmExploreData>>(:final value):
        exploreData = value.data;
        isStale = isStale || value.isStale;
      case FailureResult<CachedResponse<YtmExploreData>>(failure: final f):
        failure ??= f;
    }

    state = state.copyWith(
      isLoading: false,
      isOffline: !isConnected,
      isStale: isStale,
      failure: failure,
      clearFailure: failure == null,
      ytmSections: ytmSections,
      exploreData: exploreData,
    );
  }
}

/// Provides reactive [HomeDashboardState] for Home (`#3`).
final homeNotifierProvider = NotifierProvider<HomeNotifier, HomeDashboardState>(
  HomeNotifier.new,
);
