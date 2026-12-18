import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/radio/data/radio_repository.dart';
import 'package:orbitune/features/radio/domain/radio_models.dart';

/// Provides Orbitune's [RadioRepository].
final radioRepositoryProvider = Provider<RadioRepository>((Ref ref) {
  final repo = RadioRepository(
    databaseHelper: ref.watch(databaseHelperProvider),
    connectivityService: ref.watch(networkConnectivityServiceProvider),
    logger: ref.watch(appLoggerProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// View state for [InternetRadioScreen].
final class RadioLibraryState {
  /// Creates a [RadioLibraryState].
  const RadioLibraryState({
    required this.stations,
    required this.categories,
    this.selectedCategory,
    this.favoritesOnly = false,
    this.query = '',
  });

  /// Filtered list of stations matching active category/favorites/search.
  final List<RadioStation> stations;

  /// All distinct saved station categories.
  final List<String> categories;

  /// Active category filter, or `null` for All.
  final String? selectedCategory;

  /// Whether only favorite stations are shown.
  final bool favoritesOnly;

  /// Current search filter query.
  final String query;
}

/// Manages saved radio stations, filters, M3U/PLS import, and playback.
final radioLibraryProvider =
    AsyncNotifierProvider<RadioLibraryNotifier, RadioLibraryState>(
      RadioLibraryNotifier.new,
    );

/// Reactive ViewModel for Screen `#20` (`InternetRadioScreen`).
class RadioLibraryNotifier extends AsyncNotifier<RadioLibraryState> {
  String? _selectedCategory;
  bool _favoritesOnly = false;
  String _query = '';

  @override
  Future<RadioLibraryState> build() => _loadState();

  Future<RadioLibraryState> _loadState() async {
    final repo = ref.read(radioRepositoryProvider);
    final res = await repo.getStations(
      category: _selectedCategory,
      favoritesOnly: _favoritesOnly,
      query: _query,
    );
    final categories = await repo.getCategories();
    return switch (res) {
      Success<List<RadioStation>>(:final value) => RadioLibraryState(
        stations: value,
        categories: categories,
        selectedCategory: _selectedCategory,
        favoritesOnly: _favoritesOnly,
        query: _query,
      ),
      FailureResult<List<RadioStation>>(:final failure) => throw failure,
    };
  }

  /// Updates active category / favorites filter and reloads stations.
  Future<void> setFilter({String? category, bool? favoritesOnly}) async {
    _selectedCategory = category;
    if (favoritesOnly != null) {
      _favoritesOnly = favoritesOnly;
    }
    state = AsyncValue<RadioLibraryState>.data(await _loadState());
  }

  /// Updates search query filter and reloads stations.
  Future<void> setSearchQuery(String query) async {
    _query = query;
    state = AsyncValue<RadioLibraryState>.data(await _loadState());
  }

  /// Refreshes station list from SQLite.
  Future<void> refresh() async {
    state = const AsyncValue<RadioLibraryState>.loading();
    state = AsyncValue<RadioLibraryState>.data(await _loadState());
  }

  /// Adds a new station and refreshes state.
  Future<Result<RadioStation>> addStation({
    required String name,
    required String streamUrl,
    String? category,
    String? artworkUrl,
    String? country,
    String? codec,
    int? bitrateKbps,
    bool isCustom = true,
  }) async {
    final res = await ref
        .read(radioRepositoryProvider)
        .addStation(
          name: name,
          streamUrl: streamUrl,
          category: category,
          artworkUrl: artworkUrl,
          country: country,
          codec: codec,
          bitrateKbps: bitrateKbps,
          isCustom: isCustom,
        );
    if (res.isSuccess) {
      state = AsyncValue<RadioLibraryState>.data(await _loadState());
    }
    return res;
  }

  /// Updates an existing [station].
  Future<Result<RadioStation>> updateStation(RadioStation station) async {
    final res = await ref.read(radioRepositoryProvider).updateStation(station);
    if (res.isSuccess) {
      state = AsyncValue<RadioLibraryState>.data(await _loadState());
    }
    return res;
  }

  /// Deletes a station by [stationId].
  Future<Result<void>> deleteStation(String stationId) async {
    final res = await ref
        .read(radioRepositoryProvider)
        .deleteStation(stationId);
    if (res.isSuccess) {
      state = AsyncValue<RadioLibraryState>.data(await _loadState());
    }
    return res;
  }

  /// Toggles favorite status on [stationId].
  Future<Result<bool>> toggleFavorite(String stationId) async {
    final res = await ref
        .read(radioRepositoryProvider)
        .toggleFavorite(stationId);
    if (res.isSuccess) {
      state = AsyncValue<RadioLibraryState>.data(await _loadState());
    }
    return res;
  }

  /// Imports stations from raw `.m3u` / `.m3u8` / `.pls` file text.
  Future<Result<List<RadioStation>>> importPlaylistText(
    String content, {
    String? fallbackName,
  }) async {
    final res = await ref
        .read(radioRepositoryProvider)
        .importPlaylistText(content, fallbackName: fallbackName);
    if (res.isSuccess) {
      state = AsyncValue<RadioLibraryState>.data(await _loadState());
    }
    return res;
  }

  /// Imports stations from a remote `.m3u` / `.m3u8` / `.pls` URL.
  Future<Result<List<RadioStation>>> importPlaylistFromUrl(
    Uri url, {
    String? fallbackName,
  }) async {
    final res = await ref
        .read(radioRepositoryProvider)
        .importPlaylistFromUrl(url, fallbackName: fallbackName);
    if (res.isSuccess) {
      state = AsyncValue<RadioLibraryState>.data(await _loadState());
    }
    return res;
  }

  /// Plays [station] immediately via [PlayerNotifier].
  Future<Result<void>> playStation(RadioStation station) =>
      ref.read(playerNotifierProvider.notifier).playTrack(station.toTrack());
}
