import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/playlists/data/playlist_repository.dart';
import 'package:orbitune/features/playlists/domain/playlist_models.dart';

/// Provides [PlaylistRepository] backed by SQLite and `compute()`.
final playlistRepositoryProvider = Provider<PlaylistRepository>(
  (Ref ref) => PlaylistRepository(
    databaseHelper: ref.watch(databaseHelperProvider),
    logger: ref.watch(appLoggerProvider),
  ),
);

/// Active sort option for playlists on the Library tab.
final playlistSortOptionProvider =
    NotifierProvider<PlaylistSortNotifier, PlaylistSortOption>(
      PlaylistSortNotifier.new,
    );

/// State notifier holding [PlaylistSortOption].
final class PlaylistSortNotifier extends Notifier<PlaylistSortOption> {
  @override
  PlaylistSortOption build() => PlaylistSortOption.pinnedFirst;

  /// Updates the active playlist sort order.
  void setSort(PlaylistSortOption option) => state = option;
}

/// Active custom collection tag filter (`null` shows all playlists).
final selectedCollectionTagProvider =
    NotifierProvider<SelectedCollectionTagNotifier, String?>(
      SelectedCollectionTagNotifier.new,
    );

/// State notifier holding the selected custom collection tag.
final class SelectedCollectionTagNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  /// Selects [tag] or clears filtering when `null`.
  void select(String? tag) => state = tag;
}

/// Loads all local and smart playlists respecting active sort and collection
/// filter, seeding built-in smart playlists on first load.
final playlistsProvider = FutureProvider<Result<List<PlaylistSummary>>>((
  Ref ref,
) async {
  final repo = ref.watch(playlistRepositoryProvider);
  await repo.ensureBuiltInSmartPlaylists();
  final sort = ref.watch(playlistSortOptionProvider);
  final collection = ref.watch(selectedCollectionTagProvider);
  return repo.listPlaylists(sort: sort, collectionTag: collection);
});

/// Loads distinct user-defined collection tags assigned to playlists.
final playlistCollectionsProvider = FutureProvider<List<String>>((Ref ref) {
  return ref.watch(playlistRepositoryProvider).listCollectionTags();
});
