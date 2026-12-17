import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/library/data/library_repository.dart';
import 'package:orbitune/features/library/domain/library_models.dart';
import 'package:orbitune/features/player/domain/track.dart';

/// Provides [LibraryRepository] backed by SQLite.
final libraryRepositoryProvider = Provider<LibraryRepository>(
  (Ref ref) => LibraryRepository(
    databaseHelper: ref.watch(databaseHelperProvider),
    logger: ref.watch(appLoggerProvider),
  ),
);

/// Active source filter on Music Library (`#14`).
final librarySourceFilterProvider =
    NotifierProvider<LibrarySourceFilterNotifier, LibrarySourceFilter>(
      LibrarySourceFilterNotifier.new,
    );

/// State notifier holding [LibrarySourceFilter].
final class LibrarySourceFilterNotifier extends Notifier<LibrarySourceFilter> {
  @override
  LibrarySourceFilter build() => LibrarySourceFilter.all;

  /// Sets the active [filter].
  void setFilter(LibrarySourceFilter filter) => state = filter;
}

/// Active track sort option on Music Library (`#14`).
final libraryTrackSortProvider =
    NotifierProvider<LibraryTrackSortNotifier, LibraryTrackSort>(
      LibraryTrackSortNotifier.new,
    );

/// State notifier holding [LibraryTrackSort].
final class LibraryTrackSortNotifier extends Notifier<LibraryTrackSort> {
  @override
  LibraryTrackSort build() => LibraryTrackSort.dateAdded;

  /// Sets the active [sort].
  void setSort(LibraryTrackSort sort) => state = sort;
}

/// Filter query string on Music Library (`#14`).
final librarySearchQueryProvider =
    NotifierProvider<LibrarySearchQueryNotifier, String>(
      LibrarySearchQueryNotifier.new,
    );

/// State notifier holding the active library search query.
final class LibrarySearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  /// Updates the search query.
  void setQuery(String value) => state = value;
}

/// Page size used by paginated library and listening-history queries.
const int libraryPageSize = 50;

/// Current pagination limit for [libraryTracksProvider].
final libraryTrackLimitProvider =
    NotifierProvider<LibraryPageLimitNotifier, int>(
      LibraryPageLimitNotifier.new,
    );

/// Current pagination limit for [listeningHistoryProvider].
final listeningHistoryLimitProvider =
    NotifierProvider<LibraryPageLimitNotifier, int>(
      LibraryPageLimitNotifier.new,
    );

/// Notifier incrementing SQL `LIMIT` page sizes in [libraryPageSize] steps.
final class LibraryPageLimitNotifier extends Notifier<int> {
  @override
  int build() => libraryPageSize;

  /// Requests an additional page of [libraryPageSize] items.
  void loadMore() => state = state + libraryPageSize;

  /// Resets pagination back to the initial page size.
  void reset() => state = libraryPageSize;
}

/// Loads tracks matching active library filter, sort, query, and page limit.
final libraryTracksProvider = FutureProvider<Result<List<Track>>>((Ref ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  final filter = ref.watch(librarySourceFilterProvider);
  final sort = ref.watch(libraryTrackSortProvider);
  final query = ref.watch(librarySearchQueryProvider);
  final limit = ref.watch(libraryTrackLimitProvider);
  return repo.getLibraryTracks(
    filter: filter,
    sort: sort,
    query: query,
    limit: limit,
  );
});

/// Loads favorites for a specific [FavoriteCategory] on Favorites (`#13`).
final favoritesByCategoryProvider =
    FutureProvider.family<Result<List<FavoriteEntry>>, FavoriteCategory>((
      Ref ref,
      FavoriteCategory category,
    ) {
      return ref.watch(libraryRepositoryProvider).getFavorites(category);
    });

/// Loads paginated chronological listening history for Screen `#16`.
final listeningHistoryProvider =
    FutureProvider<Result<List<PlaybackHistoryEntry>>>((Ref ref) {
      final limit = ref.watch(listeningHistoryLimitProvider);
      return ref
          .watch(libraryRepositoryProvider)
          .getListeningHistory(limit: limit);
    });

/// Loads most played tracks ranked by play count for Screen `#16` and `#14`.
final mostPlayedTracksProvider = FutureProvider<Result<List<Track>>>((Ref ref) {
  return ref.watch(libraryRepositoryProvider).getMostPlayedTracks();
});
