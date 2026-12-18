import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/youtube_music_providers.dart';

/// Immutable UI state driving Search (`#5`) and Search Results (`#6`).
final class SearchState {
  /// Creates a [SearchState].
  const SearchState({
    this.query = '',
    this.suggestions = const <String>[],
    this.recentSearches = const <String>[],
    this.detectedUrlTarget,
    this.isLoadingSuggestions = false,
    this.results,
    this.activeFilter = YtmSearchFilter.all,
    this.activeScope = YtmSearchScope.keyword,
    this.sortOrder = YtmSortOrder.relevance,
    this.isLoadingResults = false,
    this.failure,
  });

  /// Current raw text in the search field.
  final String query;

  /// Live query autocomplete suggestions.
  final List<String> suggestions;

  /// Persisted recent searches from SQLite `search_history`.
  final List<String> recentSearches;

  /// Parsed YouTube / YouTube Music link target when [query] is a URL.
  final YtmUrlTarget? detectedUrlTarget;

  /// Whether suggestions or instant results are loading.
  final bool isLoadingSuggestions;

  /// Latest grouped search response.
  final YtmSearchResults? results;

  /// Active entity filter tab.
  final YtmSearchFilter activeFilter;

  /// Active targeted search scope.
  final YtmSearchScope activeScope;

  /// Active client-side sort order.
  final YtmSortOrder sortOrder;

  /// Whether a full search query is in flight.
  final bool isLoadingResults;

  /// Failure from the latest search operation, if any.
  final AppFailure? failure;

  /// Returns items filtered by [activeFilter] and sorted by [sortOrder].
  List<YtmDiscoveryItem> get visibleItems {
    final res = results;
    if (res == null) return const <YtmDiscoveryItem>[];

    final filtered = switch (activeFilter) {
      YtmSearchFilter.all => res.allItems,
      YtmSearchFilter.songs => res.songs,
      YtmSearchFilter.artists => res.artists,
      YtmSearchFilter.albums => res.albums,
      YtmSearchFilter.playlists => res.playlists,
      YtmSearchFilter.videos => res.videos,
    };

    if (sortOrder == YtmSortOrder.relevance) {
      return filtered;
    }

    final sorted = List<YtmDiscoveryItem>.of(filtered);
    switch (sortOrder) {
      case YtmSortOrder.relevance:
        break;
      case YtmSortOrder.titleAsc:
        sorted.sort(
          (YtmDiscoveryItem a, YtmDiscoveryItem b) =>
              a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case YtmSortOrder.artistAsc:
        sorted.sort(
          (YtmDiscoveryItem a, YtmDiscoveryItem b) =>
              a.subtitle.toLowerCase().compareTo(b.subtitle.toLowerCase()),
        );
      case YtmSortOrder.durationAsc:
        sorted.sort(
          (YtmDiscoveryItem a, YtmDiscoveryItem b) =>
              a.durationMs.compareTo(b.durationMs),
        );
      case YtmSortOrder.durationDesc:
        sorted.sort(
          (YtmDiscoveryItem a, YtmDiscoveryItem b) =>
              b.durationMs.compareTo(a.durationMs),
        );
    }
    return sorted;
  }

  /// Returns a copy with updated fields.
  SearchState copyWith({
    String? query,
    List<String>? suggestions,
    List<String>? recentSearches,
    YtmUrlTarget? detectedUrlTarget,
    bool clearDetectedUrl = false,
    bool? isLoadingSuggestions,
    YtmSearchResults? results,
    bool clearResults = false,
    YtmSearchFilter? activeFilter,
    YtmSearchScope? activeScope,
    YtmSortOrder? sortOrder,
    bool? isLoadingResults,
    AppFailure? failure,
    bool clearFailure = false,
  }) => SearchState(
    query: query ?? this.query,
    suggestions: suggestions ?? this.suggestions,
    recentSearches: recentSearches ?? this.recentSearches,
    detectedUrlTarget: clearDetectedUrl
        ? null
        : (detectedUrlTarget ?? this.detectedUrlTarget),
    isLoadingSuggestions: isLoadingSuggestions ?? this.isLoadingSuggestions,
    results: clearResults ? null : (results ?? this.results),
    activeFilter: activeFilter ?? this.activeFilter,
    activeScope: activeScope ?? this.activeScope,
    sortOrder: sortOrder ?? this.sortOrder,
    isLoadingResults: isLoadingResults ?? this.isLoadingResults,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

/// ViewModel managing global instant search, suggestions, SQLite history,
/// URL resolution, filtering, and sorting (`FEAT-07`).
class SearchNotifier extends Notifier<SearchState> {
  Timer? _debounce;
  bool _disposed = false;
  bool _historyLoaded = false;

  @override
  SearchState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
    });
    if (!_historyLoaded) {
      _historyLoaded = true;
      unawaited(Future<void>.microtask(loadRecentSearches));
    }
    return const SearchState();
  }

  /// Loads persisted recent search queries from SQLite `search_history`.
  Future<void> loadRecentSearches() async {
    final res = await ref
        .read(databaseHelperProvider)
        .getRecentSearchQueries(limit: 15);
    if (_disposed) return;
    if (res case Success<List<String>>(:final value)) {
      state = state.copyWith(recentSearches: value);
    }
  }

  /// Updates the live search [query], detects YouTube URLs, and runs 300ms
  /// debounced instant suggestions + instant preview search.
  void onQueryChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      state = state.copyWith(
        query: query,
        suggestions: const <String>[],
        clearDetectedUrl: true,
        isLoadingSuggestions: false,
        clearResults: true,
        clearFailure: true,
      );
      return;
    }

    final urlTarget = _tryParseUrl(trimmed);
    state = state.copyWith(
      query: query,
      detectedUrlTarget: urlTarget,
      clearDetectedUrl: urlTarget == null,
      isLoadingSuggestions: true,
    );

    _debounce = Timer(AppConstants.searchDebounceDuration, () {
      unawaited(_fetchInstantSuggestionsAndResults(trimmed));
    });
  }

  Future<void> _fetchInstantSuggestionsAndResults(String trimmed) async {
    if (_disposed || state.query.trim() != trimmed) return;
    final repo = ref.read(youtubeMusicRepositoryProvider);

    final sugFuture = repo.getSearchSuggestions(trimmed);
    final resFuture = repo.search(
      trimmed,
      filter: state.activeFilter,
      scope: state.activeScope,
    );

    final sugRes = await sugFuture;
    final searchRes = await resFuture;
    if (_disposed || state.query.trim() != trimmed) return;

    final nextSuggestions = switch (sugRes) {
      Success<List<String>>(:final value) => value,
      FailureResult<List<String>>() => state.suggestions,
    };

    switch (searchRes) {
      case Success<YtmSearchResults>(:final value):
        state = state.copyWith(
          suggestions: nextSuggestions,
          results: value,
          isLoadingSuggestions: false,
          clearFailure: true,
        );
      case FailureResult<YtmSearchResults>(:final failure):
        state = state.copyWith(
          suggestions: nextSuggestions,
          isLoadingSuggestions: false,
          failure: failure,
        );
    }
  }

  /// Executes a full search, persists [query] in SQLite `search_history`, and
  /// updates [SearchState.results].
  Future<void> submitSearch(
    String query, {
    YtmSearchFilter? filter,
    YtmSearchScope? scope,
    bool saveToHistory = true,
  }) async {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final nextFilter = filter ?? state.activeFilter;
    final nextScope = scope ?? state.activeScope;

    state = state.copyWith(
      query: trimmed,
      activeFilter: nextFilter,
      activeScope: nextScope,
      isLoadingResults: true,
      clearFailure: true,
    );

    if (saveToHistory) {
      await ref
          .read(databaseHelperProvider)
          .recordSearchQuery(trimmed, filterType: nextFilter.name);
      await loadRecentSearches();
    }

    final res = await ref
        .read(youtubeMusicRepositoryProvider)
        .search(trimmed, filter: nextFilter, scope: nextScope);
    if (_disposed) return;

    switch (res) {
      case Success<YtmSearchResults>(:final value):
        state = state.copyWith(
          results: value,
          isLoadingResults: false,
          isLoadingSuggestions: false,
          clearFailure: true,
        );
      case FailureResult<YtmSearchResults>(:final failure):
        state = state.copyWith(
          isLoadingResults: false,
          isLoadingSuggestions: false,
          failure: failure,
        );
    }
  }

  /// Updates the active entity [filter] and re-queries if needed.
  Future<void> setFilter(YtmSearchFilter filter) async {
    if (state.activeFilter == filter) return;
    state = state.copyWith(activeFilter: filter);
    final q = state.query.trim();
    if (q.isNotEmpty) {
      await submitSearch(q, filter: filter, saveToHistory: false);
    }
  }

  /// Updates the active search [scope] and re-queries if needed.
  Future<void> setScope(YtmSearchScope scope) async {
    if (state.activeScope == scope) return;
    state = state.copyWith(activeScope: scope);
    final q = state.query.trim();
    if (q.isNotEmpty) {
      await submitSearch(q, scope: scope, saveToHistory: false);
    }
  }

  /// Updates the client-side result [sortOrder].
  void setSortOrder(YtmSortOrder sortOrder) {
    state = state.copyWith(sortOrder: sortOrder);
  }

  /// Resets filter and scope back to defaults (`All` + `Keywords` +
  /// `Relevance`).
  Future<void> clearFilters() async {
    state = state.copyWith(
      activeFilter: YtmSearchFilter.all,
      activeScope: YtmSearchScope.keyword,
      sortOrder: YtmSortOrder.relevance,
    );
    final q = state.query.trim();
    if (q.isNotEmpty) {
      await submitSearch(
        q,
        filter: YtmSearchFilter.all,
        scope: YtmSearchScope.keyword,
        saveToHistory: false,
      );
    }
  }

  /// Deletes a single recent search entry.
  Future<void> deleteRecentSearch(String query) async {
    await ref.read(databaseHelperProvider).deleteSearchQuery(query);
    await loadRecentSearches();
  }

  /// Clears all entries from SQLite `search_history`.
  Future<void> clearSearchHistory() async {
    await ref.read(databaseHelperProvider).clearSearchHistory();
    if (!_disposed) {
      state = state.copyWith(recentSearches: const <String>[]);
    }
  }

  /// Resolves a user-entered YouTube / YouTube Music URL string.
  Result<YtmUrlTarget> resolveUserUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) {
      return const Result.failure(
        ValidationFailure(
          'Enter a valid Orbitune or supported streaming link.',
        ),
      );
    }
    return ref.read(youtubeMusicRepositoryProvider).resolveUrl(uri);
  }

  YtmUrlTarget? _tryParseUrl(String text) {
    if (!text.contains('://') &&
        !text.contains('youtu.be/') &&
        !text.contains('youtube.com/')) {
      return null;
    }
    final normalized = text.contains('://') ? text : 'https://$text';
    final uri = Uri.tryParse(normalized);
    if (uri == null) return null;
    final res = ref.read(youtubeMusicRepositoryProvider).resolveUrl(uri);
    return res.valueOrNull;
  }
}

/// Provides reactive [SearchState] for Search (`#5`) and Search Results (`#6`).
final searchNotifierProvider = NotifierProvider<SearchNotifier, SearchState>(
  SearchNotifier.new,
);
