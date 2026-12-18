import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/search/presentation/search_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#5` — Global Search with 300ms debounced instant search,
/// suggestions, recent history, genre chips, and YouTube URL resolution.
class SearchScreen extends ConsumerStatefulWidget {
  /// Creates a [SearchScreen].
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  static const List<String> _genreQuickPicks = <String>[
    'Pop',
    'Rock',
    'Hip-Hop',
    'Electronic',
    'Jazz',
    'Classical',
    'Lo-Fi',
    'Ambient',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _openResults(String query, {String scope = 'keyword'}) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    ref.read(searchNotifierProvider.notifier).submitSearch(trimmed);
    context.push(
      '${AppRoutes.searchResults}?q=${Uri.encodeComponent(trimmed)}&scope=$scope',
    );
  }

  Future<void> _showOpenUrlDialog() async {
    final target = await showDialog<YtmUrlTarget>(
      context: context,
      builder: (_) => const _OpenYouTubeUrlDialog(),
    );
    if (target != null && mounted) {
      await context.push(target.routePath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final state = ref.watch(searchNotifierProvider);
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );
    final hasQuery = state.query.trim().isNotEmpty;

    return Scaffold(
      key: const ValueKey<String>('search_screen'),
      appBar: AppBar(
        titleSpacing: tokens.pagePadding,
        title: Text(l10n.navSearch),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('search_open_url_btn'),
            tooltip: l10n.searchOpenUrlAction,
            onPressed: _showOpenUrlDialog,
            icon: const Icon(Icons.link_rounded),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: <Widget>[
              Padding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  8,
                  tokens.pagePadding,
                  12,
                ),
                child: TextField(
                  key: const ValueKey<String>('search_input_field'),
                  controller: _controller,
                  focusNode: _focusNode,
                  textInputAction: TextInputAction.search,
                  onChanged: (String value) {
                    ref
                        .read(searchNotifierProvider.notifier)
                        .onQueryChanged(value);
                  },
                  onSubmitted: (String value) => _openResults(value),
                  decoration: InputDecoration(
                    hintText: l10n.searchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: hasQuery
                        ? IconButton(
                            key: const ValueKey<String>('search_clear_input'),
                            tooltip: l10n.dialogCancel,
                            onPressed: () {
                              _controller.clear();
                              ref
                                  .read(searchNotifierProvider.notifier)
                                  .onQueryChanged('');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                    filled: true,
                    fillColor: scheme.surfaceContainerHigh,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: hasQuery
                    ? _InstantSearchView(
                        state: state,
                        dataSaver: dataSaver,
                        onSubmitSuggestion: (String sug) {
                          _controller.text = sug;
                          _openResults(sug);
                        },
                        onViewAll: () => _openResults(_controller.text),
                      )
                    : _IdleSearchView(
                        recentSearches: state.recentSearches,
                        genrePicks: _genreQuickPicks,
                        onTapRecent: (String q) {
                          _controller.text = q;
                          _openResults(q);
                        },
                        onDeleteRecent: (String q) => ref
                            .read(searchNotifierProvider.notifier)
                            .deleteRecentSearch(q),
                        onClearAllRecent: () => ref
                            .read(searchNotifierProvider.notifier)
                            .clearSearchHistory(),
                        onTapGenre: (String genre) =>
                            _openResults(genre, scope: 'genre'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InstantSearchView extends ConsumerWidget {
  const _InstantSearchView({
    required this.state,
    required this.dataSaver,
    required this.onSubmitSuggestion,
    required this.onViewAll,
  });

  final SearchState state;
  final bool dataSaver;
  final ValueChanged<String> onSubmitSuggestion;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final urlTarget = state.detectedUrlTarget;
    final instantItems = state.results?.allItems ?? const <YtmDiscoveryItem>[];

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: <Widget>[
        if (urlTarget != null)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: tokens.pagePadding,
              vertical: 6,
            ),
            child: Card(
              key: const ValueKey<String>('search_url_detected_card'),
              color: scheme.primaryContainer,
              child: ListTile(
                leading: Icon(
                  Icons.link_rounded,
                  color: scheme.onPrimaryContainer,
                ),
                title: Text(
                  l10n.searchUrlDetectedTitle,
                  style: TextStyle(color: scheme.onPrimaryContainer),
                ),
                subtitle: Text(
                  urlTarget.routePath,
                  style: TextStyle(
                    color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                  ),
                ),
                trailing: FilledButton(
                  key: const ValueKey<String>('search_url_open_btn'),
                  onPressed: () => context.push(urlTarget.routePath),
                  child: Text(l10n.searchUrlOpenAction),
                ),
              ),
            ),
          ),
        if (state.suggestions.isNotEmpty) ...<Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              8,
              tokens.pagePadding,
              4,
            ),
            child: Text(
              l10n.searchSuggestionsTitle,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          ...state.suggestions
              .take(5)
              .map(
                (String suggestion) => ListTile(
                  leading: const Icon(Icons.search_rounded),
                  title: Text(
                    suggestion,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.north_west_rounded, size: 18),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onSubmitSuggestion(suggestion);
                  },
                ),
              ),
        ],
        if (state.isLoadingSuggestions && instantItems.isEmpty)
          const Column(
            children: <Widget>[
              OrbituneShimmerTile(),
              OrbituneShimmerTile(),
              OrbituneShimmerTile(),
            ],
          )
        else if (instantItems.isNotEmpty) ...<Widget>[
          OrbituneSectionHeader(
            title: l10n.searchResultsTitle(state.query.trim()),
            actionLabel: l10n.searchFilterAll,
            onAction: onViewAll,
          ),
          ...instantItems
              .take(8)
              .map(
                (YtmDiscoveryItem item) => YtmMediaTile(
                  item: item,
                  dataSaver: dataSaver,
                  onTap: () => YtmItemActions.openItem(
                    context,
                    ref,
                    item,
                    contextItems: instantItems,
                  ),
                  onMorePressed: item.isPlayable
                      ? () => YtmItemActions.showTrackContextSheet(
                          context,
                          ref,
                          item.toTrack(),
                        )
                      : () => YtmItemActions.openDetails(context, item),
                ),
              ),
        ],
      ],
    );
  }
}

class _IdleSearchView extends StatelessWidget {
  const _IdleSearchView({
    required this.recentSearches,
    required this.genrePicks,
    required this.onTapRecent,
    required this.onDeleteRecent,
    required this.onClearAllRecent,
    required this.onTapGenre,
  });

  final List<String> recentSearches;
  final List<String> genrePicks;
  final ValueChanged<String> onTapRecent;
  final ValueChanged<String> onDeleteRecent;
  final VoidCallback onClearAllRecent;
  final ValueChanged<String> onTapGenre;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = OrbituneDesignTokens.of(context);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: <Widget>[
        if (recentSearches.isNotEmpty) ...<Widget>[
          OrbituneSectionHeader(
            title: l10n.searchRecentTitle,
            actionLabel: l10n.searchClearHistory,
            onAction: onClearAllRecent,
          ),
          ...recentSearches.map(
            (String q) => ListTile(
              leading: const Icon(Icons.history_rounded),
              title: Text(q, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: l10n.dialogCancel,
                onPressed: () => onDeleteRecent(q),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
              onTap: () {
                HapticFeedback.lightImpact();
                onTapRecent(q);
              },
            ),
          ),
        ],
        Padding(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            16,
            tokens.pagePadding,
            10,
          ),
          child: Text(
            l10n.searchBrowseGenresTitle,
            style: theme.textTheme.headlineSmall,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: genrePicks
                .map(
                  (String genre) => ActionChip(
                    key: ValueKey<String>('search_genre_chip_$genre'),
                    avatar: Icon(_iconForGenre(genre), size: 18),
                    label: Text(genre),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      onTapGenre(genre);
                    },
                  ),
                )
                .toList(growable: false),
          ),
        ),
      ],
    );
  }

  IconData _iconForGenre(String genre) => switch (genre.toLowerCase()) {
    'pop' => Icons.star_rounded,
    'rock' => Icons.electric_bolt_rounded,
    'hip-hop' => Icons.mic_rounded,
    'electronic' => Icons.graphic_eq_rounded,
    'jazz' => Icons.nightlife_rounded,
    'classical' => Icons.piano_rounded,
    'lo-fi' => Icons.headphones_rounded,
    'ambient' => Icons.spa_rounded,
    _ => Icons.music_note_rounded,
  };
}

class _OpenYouTubeUrlDialog extends ConsumerStatefulWidget {
  const _OpenYouTubeUrlDialog();

  @override
  ConsumerState<_OpenYouTubeUrlDialog> createState() =>
      _OpenYouTubeUrlDialogState();
}

class _OpenYouTubeUrlDialogState extends ConsumerState<_OpenYouTubeUrlDialog> {
  final TextEditingController _urlController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.searchUrlDialogTitle),
      content: TextField(
        key: const ValueKey<String>('search_url_dialog_field'),
        controller: _urlController,
        autofocus: true,
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          hintText: l10n.searchUrlDialogHint,
          errorText: _errorText,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.dialogCancel),
        ),
        FilledButton(
          key: const ValueKey<String>('search_url_dialog_submit'),
          onPressed: () {
            final res = ref
                .read(searchNotifierProvider.notifier)
                .resolveUserUrl(_urlController.text);
            switch (res) {
              case Success<YtmUrlTarget>(:final value):
                Navigator.of(context).pop(value);
              case FailureResult<YtmUrlTarget>(:final failure):
                setState(() => _errorText = failure.message);
            }
          },
          child: Text(l10n.searchUrlOpenAction),
        ),
      ],
    );
  }
}
