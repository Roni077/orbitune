import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/search/presentation/search_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#6` — Search Results with entity filters, targeted search scopes,
/// and result sorting (`FEAT-07`).
class SearchResultsScreen extends ConsumerStatefulWidget {
  /// Creates a [SearchResultsScreen].
  const SearchResultsScreen({
    required this.query,
    this.initialFilter = YtmSearchFilter.all,
    this.initialScope = YtmSearchScope.keyword,
    super.key,
  });

  /// Search query passed via route query parameters.
  final String query;

  /// Optional initial entity filter.
  final YtmSearchFilter initialFilter;

  /// Optional initial targeted scope (`keyword`, `genre`, `artist`, `album`).
  final YtmSearchScope initialScope;

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  String _lastRequestedKey = '';

  @override
  void initState() {
    super.initState();
    _triggerInitialSearchIfNeeded();
  }

  @override
  void didUpdateWidget(covariant SearchResultsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query ||
        oldWidget.initialFilter != widget.initialFilter ||
        oldWidget.initialScope != widget.initialScope) {
      _triggerInitialSearchIfNeeded();
    }
  }

  void _triggerInitialSearchIfNeeded() {
    final trimmed = widget.query.trim();
    if (trimmed.isEmpty) return;
    final key =
        '$trimmed|${widget.initialFilter.name}|${widget.initialScope.name}';
    if (key == _lastRequestedKey) return;
    _lastRequestedKey = key;
    unawaited(
      Future<void>.microtask(() {
        if (!mounted) return;
        ref
            .read(searchNotifierProvider.notifier)
            .submitSearch(
              trimmed,
              filter: widget.initialFilter,
              scope: widget.initialScope,
              saveToHistory: false,
            );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = OrbituneDesignTokens.of(context);
    final state = ref.watch(searchNotifierProvider);
    final notifier = ref.read(searchNotifierProvider.notifier);
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );
    final items = state.visibleItems;

    return Scaffold(
      key: const ValueKey<String>('search_results_screen'),
      appBar: AppBar(
        title: Text(l10n.searchResultsTitle(widget.query)),
        actions: <Widget>[
          PopupMenuButton<YtmSortOrder>(
            key: const ValueKey<String>('search_sort_menu_btn'),
            tooltip: l10n.searchSortLabel,
            icon: const Icon(Icons.sort_rounded),
            initialValue: state.sortOrder,
            onSelected: (YtmSortOrder order) {
              HapticFeedback.selectionClick();
              notifier.setSortOrder(order);
            },
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<YtmSortOrder>>[
                  PopupMenuItem(
                    value: YtmSortOrder.relevance,
                    child: Text(l10n.searchSortRelevance),
                  ),
                  PopupMenuItem(
                    value: YtmSortOrder.titleAsc,
                    child: Text(l10n.searchSortTitle),
                  ),
                  PopupMenuItem(
                    value: YtmSortOrder.artistAsc,
                    child: Text(l10n.searchSortArtist),
                  ),
                  PopupMenuItem(
                    value: YtmSortOrder.durationAsc,
                    child: Text(l10n.searchSortDuration),
                  ),
                ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: <Widget>[
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                  children: YtmSearchFilter.values
                      .map((YtmSearchFilter filter) {
                        final selected = state.activeFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            key: ValueKey<String>(
                              'search_filter_${filter.name}',
                            ),
                            selected: selected,
                            label: Text(_filterLabel(l10n, filter)),
                            onSelected: (_) {
                              HapticFeedback.lightImpact();
                              notifier.setFilter(filter);
                            },
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                  children: YtmSearchScope.values
                      .map((YtmSearchScope scope) {
                        final selected = state.activeScope == scope;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: ValueKey<String>('search_scope_${scope.name}'),
                            selected: selected,
                            label: Text(_scopeLabel(l10n, scope)),
                            onSelected: (_) {
                              HapticFeedback.lightImpact();
                              notifier.setScope(scope);
                            },
                          ),
                        );
                      })
                      .toList(growable: false),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: state.isLoadingResults
                    ? ListView.builder(
                        itemCount: 8,
                        itemBuilder: (_, _) => const OrbituneShimmerTile(),
                      )
                    : state.failure != null && items.isEmpty
                    ? OrbituneErrorState(
                        failure: state.failure!,
                        actionLabel: l10n.errorRetry,
                        onRetry: () => notifier.submitSearch(
                          widget.query,
                          saveToHistory: false,
                        ),
                      )
                    : items.isEmpty
                    ? OrbituneEmptyState(
                        title: l10n.searchNoMatchesTitle,
                        subtitle: l10n.searchNoMatchesSubtitle,
                        actionLabel: l10n.searchClearFilters,
                        onAction: () => notifier.clearFilters(),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(
                          bottom: OrbituneSpacing.xl,
                        ),
                        itemCount: items.length,
                        itemBuilder: (BuildContext context, int index) {
                          final item = items[index];
                          return YtmMediaTile(
                            item: item,
                            dataSaver: dataSaver,
                            onTap: () => YtmItemActions.openItem(
                              context,
                              ref,
                              item,
                              contextItems: items,
                            ),
                            onLongPress: item.isPlayable
                                ? () => YtmItemActions.showTrackContextSheet(
                                    context,
                                    ref,
                                    item.toTrack(),
                                  )
                                : () =>
                                      YtmItemActions.openDetails(context, item),
                            onMorePressed: item.isPlayable
                                ? () => YtmItemActions.showTrackContextSheet(
                                    context,
                                    ref,
                                    item.toTrack(),
                                  )
                                : () =>
                                      YtmItemActions.openDetails(context, item),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _filterLabel(AppLocalizations l10n, YtmSearchFilter filter) =>
      switch (filter) {
        YtmSearchFilter.all => l10n.searchFilterAll,
        YtmSearchFilter.songs => l10n.searchFilterSongs,
        YtmSearchFilter.artists => l10n.searchFilterArtists,
        YtmSearchFilter.albums => l10n.searchFilterAlbums,
        YtmSearchFilter.playlists => l10n.searchFilterPlaylists,
        YtmSearchFilter.videos => l10n.searchFilterVideos,
      };

  String _scopeLabel(AppLocalizations l10n, YtmSearchScope scope) =>
      switch (scope) {
        YtmSearchScope.keyword => l10n.searchScopeKeyword,
        YtmSearchScope.genre => l10n.searchScopeGenre,
        YtmSearchScope.artist => l10n.searchScopeArtist,
        YtmSearchScope.album => l10n.searchScopeAlbum,
      };
}
