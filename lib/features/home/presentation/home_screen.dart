import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/features/home/presentation/home_providers.dart';
import 'package:orbitune/features/home/presentation/widgets/home_collection_views.dart';
import 'package:orbitune/features/home/presentation/widgets/home_hero_cards.dart';
import 'package:orbitune/features/home/presentation/widgets/home_section_customizer_sheet.dart';
import 'package:orbitune/features/home/presentation/widgets/home_shimmer_skeleton.dart';
import 'package:orbitune/features/home/presentation/widgets/home_top_deck.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#3` — Modern multi-view, customizable Home Dashboard (`FEAT-06`).
class HomeScreen extends ConsumerStatefulWidget {
  /// Creates a [HomeScreen].
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

final class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const double _wideBentoBreakpoint = 840;
  static const double _releaseGridMaxExtent = 190;
  static const int _forYouChartPreviewLimit = 5;
  static const int _forYouMoodPreviewLimit = 4;

  HomeDashboardTab _activeTab = HomeDashboardTab.forYou;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectTab(HomeDashboardTab tab) {
    final changed = _activeTab != tab;
    if (changed) {
      setState(() => _activeTab = tab);
    }
    if (!_scrollController.hasClients || _scrollController.offset <= 0) {
      return;
    }
    final duration = OrbituneDurations.resolve(
      context,
      OrbituneDurations.miniPlayer,
    );
    if (duration == Duration.zero) {
      _scrollController.jumpTo(0);
    } else {
      _scrollController.animateTo(
        0,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final baseTokens = OrbituneDesignTokens.of(context);
    final state = ref.watch(homeNotifierProvider);
    final settings = ref.watch(settingsProvider);
    final dataSaver =
        settings.streamingNetworkMode == StreamingNetworkMode.dataSaver;

    return Scaffold(
      key: const ValueKey<String>('home_screen'),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(homeNotifierProvider.notifier).refresh(forceRefresh: true),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final viewportWidth = constraints.maxWidth;
            final horizontalPadding =
                viewportWidth >= OrbituneBreakpoints.medium
                ? OrbituneSpacing.xl
                : baseTokens.pagePadding;
            final contentSideInset =
                viewportWidth > OrbituneBreakpoints.maxDashboardWidth
                ? (viewportWidth - OrbituneBreakpoints.maxDashboardWidth) / 2
                : 0.0;
            final effectiveWidth = viewportWidth - (contentSideInset * 2);

            final updatedExtensions = Map<Object, ThemeExtension<dynamic>>.of(
              theme.extensions,
            );
            updatedExtensions[OrbituneDesignTokens] = baseTokens.copyWith(
              pagePadding: horizontalPadding,
            );
            final scopedTheme = theme.copyWith(
              extensions: updatedExtensions.values,
            );

            final contentSlivers = <Widget>[
              if (state.isLoading && !state.hasAnyContent)
                const SliverToBoxAdapter(child: HomeDashboardShimmer())
              else if (state.failure != null && !state.hasAnyContent)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: OrbituneErrorState(
                    failure: state.failure!,
                    actionLabel: l10n.errorRetry,
                    onRetry: () => ref
                        .read(homeNotifierProvider.notifier)
                        .refresh(forceRefresh: true),
                  ),
                )
              else if (!state.hasAnyContent)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: OrbituneEmptyState(
                    title: l10n.homeEmptyTitle,
                    subtitle: l10n.homeEmptySubtitle,
                    actionLabel: l10n.homeOpenExplore,
                    onAction: () => context.go(AppRoutes.explore),
                  ),
                )
              else ...<Widget>[
                if (state.failure != null)
                  _buildPartialErrorBanner(
                    context: context,
                    theme: scopedTheme,
                    l10n: l10n,
                    message: state.failure!.message,
                    horizontalPadding: horizontalPadding,
                  ),
                ..._buildActiveTabSlivers(
                  context: context,
                  l10n: l10n,
                  state: state,
                  settings: settings,
                  dataSaver: dataSaver,
                  horizontalPadding: horizontalPadding,
                  effectiveWidth: effectiveWidth,
                ),
              ],
            ];

            return Theme(
              data: scopedTheme,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: HomeTopDeck(
                      greeting: _greetingForHour(l10n, DateTime.now().hour),
                      activeTab: _activeTab,
                      onTabSelected: _selectTab,
                      onSettingsPressed: () => context.push(AppRoutes.settings),
                      settingsTooltip: l10n.drawerSettings,
                      isOffline: state.isOffline,
                      isStale: state.isStale,
                    ),
                  ),
                  for (final sliver in contentSlivers)
                    _constrainSliver(contentSideInset, sliver),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _constrainSliver(double sideInset, Widget sliver) {
    if (sideInset <= 0) {
      return sliver;
    }
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: sideInset),
      sliver: sliver,
    );
  }

  Widget _buildPartialErrorBanner({
    required BuildContext context,
    required ThemeData theme,
    required AppLocalizations l10n,
    required String message,
    required double horizontalPadding,
  }) {
    final scheme = theme.colorScheme;
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          OrbituneSpacing.md,
          horizontalPadding,
          OrbituneSpacing.xs,
        ),
        child: Card(
          color: scheme.surfaceContainerHigh,
          child: ListTile(
            leading: Icon(Icons.cloud_off_rounded, color: scheme.error),
            title: Text(message),
            trailing: TextButton(
              onPressed: () => ref
                  .read(homeNotifierProvider.notifier)
                  .refresh(forceRefresh: true),
              child: Text(l10n.errorRetry),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildActiveTabSlivers({
    required BuildContext context,
    required AppLocalizations l10n,
    required HomeDashboardState state,
    required AppSettings settings,
    required bool dataSaver,
    required double horizontalPadding,
    required double effectiveWidth,
  }) {
    return switch (_activeTab) {
      HomeDashboardTab.forYou => _buildForYouSlivers(
        context: context,
        l10n: l10n,
        state: state,
        settings: settings,
        dataSaver: dataSaver,
        horizontalPadding: horizontalPadding,
        effectiveWidth: effectiveWidth,
      ),
      HomeDashboardTab.trending => _buildTrendingSlivers(
        context: context,
        l10n: l10n,
        state: state,
        dataSaver: dataSaver,
      ),
      HomeDashboardTab.releases => _buildReleasesSlivers(
        context: context,
        l10n: l10n,
        state: state,
        dataSaver: dataSaver,
        horizontalPadding: horizontalPadding,
        effectiveWidth: effectiveWidth,
      ),
      HomeDashboardTab.moods => _buildMoodsSlivers(
        context: context,
        l10n: l10n,
        state: state,
      ),
    };
  }

  List<Widget> _buildForYouSlivers({
    required BuildContext context,
    required AppLocalizations l10n,
    required HomeDashboardState state,
    required AppSettings settings,
    required bool dataSaver,
    required double horizontalPadding,
    required double effectiveWidth,
  }) {
    final orderedSections = _resolveVisibleSections(
      settings.homeSectionOrder,
      settings.hiddenHomeSections,
    );
    final usedSectionKeys = <String>{};
    final continueIndex = orderedSections.indexOf('continueListening');
    final recentIndex = orderedSections.indexOf('recentlyPlayed');
    final pairHeroAndQuickPicks =
        effectiveWidth >= _wideBentoBreakpoint &&
        continueIndex >= 0 &&
        recentIndex == continueIndex + 1 &&
        state.continueTrack != null &&
        state.recentlyPlayed.isNotEmpty;

    var hasQuickPicksSlot = false;
    final slivers = <Widget>[];

    for (var i = 0; i < orderedSections.length; i++) {
      final sectionId = orderedSections[i];
      if (pairHeroAndQuickPicks && i == continueIndex) {
        hasQuickPicksSlot = true;
        slivers.add(
          _WideContinueBentoRow(
            continueTrack: state.continueTrack!,
            continuePosition: state.continuePosition,
            recentlyPlayed: state.recentlyPlayed,
            dataSaver: dataSaver,
            horizontalPadding: horizontalPadding,
            onQueuePressed: () => context.push(AppRoutes.queue),
            onContinueTap: () => YtmItemActions.playTrackWithFeedback(
              context,
              ref,
              state.continueTrack!,
            ),
            onContinueLongPress: () => YtmItemActions.showTrackContextSheet(
              context,
              ref,
              state.continueTrack!,
            ),
            onQuickPickTap: (int idx) => YtmItemActions.playQueueWithFeedback(
              context,
              ref,
              state.recentlyPlayed,
              initialIndex: idx,
            ),
            onQuickPickLongPress: (Track track) =>
                YtmItemActions.showTrackContextSheet(context, ref, track),
          ),
        );
        i++;
        continue;
      }

      if (sectionId == 'recentlyPlayed' && state.recentlyPlayed.isNotEmpty) {
        hasQuickPicksSlot = true;
      }

      final sliver = _buildSectionSliver(
        context: context,
        l10n: l10n,
        sectionId: sectionId,
        state: state,
        dataSaver: dataSaver,
        horizontalPadding: horizontalPadding,
        usedKeys: usedSectionKeys,
        useStackForRecentlyAdded: hasQuickPicksSlot,
      );
      if (sliver != null) {
        if (sectionId == 'recentlyAdded' && !hasQuickPicksSlot) {
          hasQuickPicksSlot = true;
        }
        slivers.add(sliver);
      }
    }

    if (slivers.isEmpty) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: OrbituneEmptyState(
            title: l10n.homeEmptyTitle,
            subtitle: l10n.homeEmptySubtitle,
            actionLabel: l10n.homeOpenExplore,
            onAction: () => context.go(AppRoutes.explore),
          ),
        ),
      ];
    }

    slivers.add(
      const SliverToBoxAdapter(child: SizedBox(height: OrbituneSpacing.xl)),
    );
    return slivers;
  }

  Widget? _buildSectionSliver({
    required BuildContext context,
    required AppLocalizations l10n,
    required String sectionId,
    required HomeDashboardState state,
    required bool dataSaver,
    required double horizontalPadding,
    required Set<String> usedKeys,
    required bool useStackForRecentlyAdded,
  }) {
    switch (sectionId) {
      case 'continueListening':
        final track = state.continueTrack;
        if (track == null) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: l10n.homeSectionContinueListening,
                actionLabel: l10n.playerQueue,
                onAction: () => context.push(AppRoutes.queue),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: HomeContinueHeroCard(
                  track: track,
                  position: state.continuePosition,
                  dataSaver: dataSaver,
                  onTap: () =>
                      YtmItemActions.playTrackWithFeedback(context, ref, track),
                  onLongPress: () =>
                      YtmItemActions.showTrackContextSheet(context, ref, track),
                ),
              ),
            ],
          ),
        );

      case 'recentlyPlayed':
        if (state.recentlyPlayed.isEmpty) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(title: l10n.homeSectionRecentlyPlayed),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: HomeQuickPicksGrid(
                  tracks: state.recentlyPlayed,
                  dataSaver: dataSaver,
                  onTrackTap: (int idx) => YtmItemActions.playQueueWithFeedback(
                    context,
                    ref,
                    state.recentlyPlayed,
                    initialIndex: idx,
                  ),
                  onTrackLongPress: (Track track) =>
                      YtmItemActions.showTrackContextSheet(context, ref, track),
                ),
              ),
            ],
          ),
        );

      case 'recentlyAdded':
        if (state.recentlyAdded.isEmpty) return null;
        if (useStackForRecentlyAdded) {
          final tracksById = <String, Track>{
            for (final track in state.recentlyAdded) track.id: track,
          };
          final items = state.recentlyAdded
              .map(_trackToDiscoveryItem)
              .toList(growable: false);
          return SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                OrbituneSectionHeader(title: l10n.homeSectionRecentlyAdded),
                HomePagedTrackStack(
                  items: items,
                  dataSaver: dataSaver,
                  onItemTap: (int idx) => YtmItemActions.playQueueWithFeedback(
                    context,
                    ref,
                    state.recentlyAdded,
                    initialIndex: idx,
                  ),
                  onItemLongPress: (YtmDiscoveryItem item) =>
                      YtmItemActions.showTrackContextSheet(
                        context,
                        ref,
                        tracksById[item.id] ?? item.toTrack(),
                      ),
                  onMorePressed: (YtmDiscoveryItem item) =>
                      YtmItemActions.showTrackContextSheet(
                        context,
                        ref,
                        tracksById[item.id] ?? item.toTrack(),
                      ),
                ),
              ],
            ),
          );
        }
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(title: l10n.homeSectionRecentlyAdded),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: HomeQuickPicksGrid(
                  tracks: state.recentlyAdded,
                  dataSaver: dataSaver,
                  onTrackTap: (int idx) => YtmItemActions.playQueueWithFeedback(
                    context,
                    ref,
                    state.recentlyAdded,
                    initialIndex: idx,
                  ),
                  onTrackLongPress: (Track track) =>
                      YtmItemActions.showTrackContextSheet(context, ref, track),
                ),
              ),
            ],
          ),
        );

      case 'quickFavorites':
        if (state.quickFavorites.isEmpty) return null;
        final items = state.quickFavorites
            .map((HomeFavoriteItem fav) => fav.toDiscoveryItem())
            .toList(growable: false);
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: l10n.homeSectionQuickFavorites,
                actionLabel: l10n.drawerFavorites,
                onAction: () => context.push(AppRoutes.favorites),
              ),
              HomeQuickFavoritesStrip(
                items: items,
                dataSaver: dataSaver,
                onItemTap: (YtmDiscoveryItem item) => YtmItemActions.openItem(
                  context,
                  ref,
                  item,
                  contextItems: items,
                ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        );

      case 'dailyDiscovery':
        final items = state.itemsForSection(sectionId, excludeKeys: usedKeys);
        if (items.isEmpty) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(title: l10n.homeSectionDailyDiscovery),
              HomeSpotlightCarousel(
                items: items,
                dataSaver: dataSaver,
                onItemTap: (YtmDiscoveryItem item, _) =>
                    YtmItemActions.openItem(
                      context,
                      ref,
                      item,
                      contextItems: items,
                    ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        );

      case 'suggestedMusic':
      case 'popularSongs':
        final items = state.itemsForSection(sectionId, excludeKeys: usedKeys);
        if (items.isEmpty) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: localizedHomeSectionTitle(l10n, sectionId),
              ),
              HomePagedTrackStack(
                items: items,
                dataSaver: dataSaver,
                onItemTap: (int idx) => YtmItemActions.openItem(
                  context,
                  ref,
                  items[idx],
                  contextItems: items,
                ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
                onMorePressed: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        );

      case 'trending':
      case 'chartsPreview':
        final items = state.itemsForSection(sectionId, excludeKeys: usedKeys);
        if (items.isEmpty) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: localizedHomeSectionTitle(l10n, sectionId),
                actionLabel: l10n.homeSeeAll,
                onAction: () => _selectTab(HomeDashboardTab.trending),
              ),
              HomeRankedChartList(
                items: items,
                maxItems: _forYouChartPreviewLimit,
                dataSaver: dataSaver,
                onItemTap: (int idx) => YtmItemActions.openItem(
                  context,
                  ref,
                  items[idx],
                  contextItems: items,
                ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
                onMorePressed: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        );

      case 'popularArtists':
        final items = state.itemsForSection(sectionId, excludeKeys: usedKeys);
        if (items.isEmpty) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(title: l10n.homeSectionPopularArtists),
              HomeArtistCircleStrip(
                artists: items,
                dataSaver: dataSaver,
                onArtistTap: (YtmDiscoveryItem artist) =>
                    YtmItemActions.openItem(context, ref, artist),
                onArtistLongPress: (YtmDiscoveryItem artist) =>
                    YtmItemActions.openDetails(context, artist),
              ),
            ],
          ),
        );

      case 'popularAlbums':
      case 'newReleases':
      case 'recommendedPlaylists':
        final items = state.itemsForSection(sectionId, excludeKeys: usedKeys);
        if (items.isEmpty) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: localizedHomeSectionTitle(l10n, sectionId),
                actionLabel: sectionId == 'newReleases'
                    ? l10n.homeSeeAll
                    : null,
                onAction: sectionId == 'newReleases'
                    ? () => _selectTab(HomeDashboardTab.releases)
                    : null,
              ),
              HomeFramelessMediaShelf(
                items: items,
                dataSaver: dataSaver,
                showDeckLip: sectionId == 'recommendedPlaylists',
                onItemTap: (YtmDiscoveryItem item) => YtmItemActions.openItem(
                  context,
                  ref,
                  item,
                  contextItems: items,
                ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        );

      case 'genresAndMoods':
        final categories = <YtmCategoryTile>[
          ...?state.exploreData?.genres.take(4),
          ...?state.exploreData?.moods.take(4),
        ];
        if (categories.isEmpty) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: l10n.homeSectionGenresAndMoods,
                actionLabel: l10n.homeSeeAll,
                onAction: () => _selectTab(HomeDashboardTab.moods),
              ),
              HomeMoodBentoGrid(
                categories: categories,
                maxItems: _forYouMoodPreviewLimit,
                onCategoryTap: (YtmCategoryTile cat) =>
                    _openCategory(context, cat),
              ),
            ],
          ),
        );

      default:
        final items = state.itemsForSection(sectionId, excludeKeys: usedKeys);
        if (items.isEmpty) return null;
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: localizedHomeSectionTitle(l10n, sectionId),
              ),
              HomeFramelessMediaShelf(
                items: items,
                dataSaver: dataSaver,
                onItemTap: (YtmDiscoveryItem item) => YtmItemActions.openItem(
                  context,
                  ref,
                  item,
                  contextItems: items,
                ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        );
    }
  }

  List<Widget> _buildTrendingSlivers({
    required BuildContext context,
    required AppLocalizations l10n,
    required HomeDashboardState state,
    required bool dataSaver,
  }) {
    final primaryTrending = state.itemsForSection('trending');
    final trendingItems = primaryTrending.isNotEmpty
        ? primaryTrending
        : state.itemsForSection('chartsPreview');
    final topArtists = state.itemsForSection('popularArtists');

    if (trendingItems.isEmpty && topArtists.isEmpty) {
      return <Widget>[_buildEmptyTabSliver(l10n)];
    }

    return <Widget>[
      if (trendingItems.isNotEmpty) ...<Widget>[
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(title: l10n.homeSectionTrending),
              HomeSpotlightCarousel(
                items: trendingItems.take(3).toList(growable: false),
                height: 180,
                dataSaver: dataSaver,
                onItemTap: (YtmDiscoveryItem item, _) =>
                    YtmItemActions.openItem(
                      context,
                      ref,
                      item,
                      contextItems: trendingItems,
                    ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: l10n.homeSectionChartsPreview,
                topPadding: OrbituneSpacing.lg,
              ),
              HomeRankedChartList(
                items: trendingItems,
                dataSaver: dataSaver,
                onItemTap: (int idx) => YtmItemActions.openItem(
                  context,
                  ref,
                  trendingItems[idx],
                  contextItems: trendingItems,
                ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
                onMorePressed: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        ),
      ],
      if (topArtists.isNotEmpty)
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: l10n.homeSectionPopularArtists,
                topPadding: OrbituneSpacing.lg,
              ),
              HomeArtistCircleStrip(
                artists: topArtists,
                dataSaver: dataSaver,
                onArtistTap: (YtmDiscoveryItem artist) =>
                    YtmItemActions.openItem(context, ref, artist),
                onArtistLongPress: (YtmDiscoveryItem artist) =>
                    YtmItemActions.openDetails(context, artist),
              ),
            ],
          ),
        ),
      const SliverToBoxAdapter(child: SizedBox(height: OrbituneSpacing.xl)),
    ];
  }

  List<Widget> _buildReleasesSlivers({
    required BuildContext context,
    required AppLocalizations l10n,
    required HomeDashboardState state,
    required bool dataSaver,
    required double horizontalPadding,
    required double effectiveWidth,
  }) {
    final usedKeys = <String>{};
    final releaseItems = state.itemsForSection(
      'newReleases',
      excludeKeys: usedKeys,
    );
    final albumItems = state.itemsForSection(
      'popularAlbums',
      excludeKeys: usedKeys,
    );
    final playlistItems = state.itemsForSection(
      'recommendedPlaylists',
      excludeKeys: usedKeys,
    );

    if (releaseItems.isEmpty && albumItems.isEmpty && playlistItems.isEmpty) {
      return <Widget>[_buildEmptyTabSliver(l10n)];
    }

    final remainingReleases = releaseItems.isEmpty
        ? const <YtmDiscoveryItem>[]
        : releaseItems.skip(1).toList(growable: false);
    final gridItems = <YtmDiscoveryItem>[...remainingReleases, ...albumItems];

    final availableWidth = (effectiveWidth - (horizontalPadding * 2)).clamp(
      0.0,
      double.infinity,
    );
    final columns =
        (availableWidth / (_releaseGridMaxExtent + OrbituneSpacing.md))
            .ceil()
            .clamp(2, 6);
    final tileWidth =
        ((availableWidth - (columns - 1) * OrbituneSpacing.md) / columns).clamp(
          80.0,
          double.infinity,
        );
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final textBlockHeight = 10.0 + (56.0 * textScale.clamp(1.0, 2.0));
    final mainAxisExtent = tileWidth + textBlockHeight;

    return <Widget>[
      if (releaseItems.isNotEmpty)
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(title: l10n.homeSectionNewReleases),
              HomeSpotlightCarousel(
                items: <YtmDiscoveryItem>[releaseItems.first],
                height: 180,
                dataSaver: dataSaver,
                onItemTap: (YtmDiscoveryItem item, _) =>
                    YtmItemActions.openItem(
                      context,
                      ref,
                      item,
                      contextItems: releaseItems,
                    ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        ),
      if (gridItems.isNotEmpty) ...<Widget>[
        if (releaseItems.isEmpty || remainingReleases.isEmpty)
          SliverToBoxAdapter(
            child: OrbituneSectionHeader(
              title: l10n.homeSectionPopularAlbums,
              topPadding: OrbituneSpacing.lg,
            ),
          )
        else
          const SliverToBoxAdapter(child: SizedBox(height: OrbituneSpacing.lg)),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: OrbituneSpacing.lg,
              crossAxisSpacing: OrbituneSpacing.md,
              mainAxisExtent: mainAxisExtent,
            ),
            delegate: SliverChildBuilderDelegate((
              BuildContext context,
              int index,
            ) {
              final item = gridItems[index];
              return _ReleaseGridTile(
                item: item,
                artworkSize: tileWidth,
                dataSaver: dataSaver,
                onTap: () => YtmItemActions.openItem(
                  context,
                  ref,
                  item,
                  contextItems: gridItems,
                ),
                onLongPress: () => _handleDiscoveryLongPress(context, item),
              );
            }, childCount: gridItems.length),
          ),
        ),
      ],
      if (playlistItems.isNotEmpty)
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: l10n.homeSectionRecommendedPlaylists,
                topPadding: OrbituneSpacing.lg,
              ),
              HomeFramelessMediaShelf(
                items: playlistItems,
                showDeckLip: true,
                dataSaver: dataSaver,
                onItemTap: (YtmDiscoveryItem item) => YtmItemActions.openItem(
                  context,
                  ref,
                  item,
                  contextItems: playlistItems,
                ),
                onItemLongPress: (YtmDiscoveryItem item) =>
                    _handleDiscoveryLongPress(context, item),
              ),
            ],
          ),
        ),
      const SliverToBoxAdapter(child: SizedBox(height: OrbituneSpacing.xl)),
    ];
  }

  List<Widget> _buildMoodsSlivers({
    required BuildContext context,
    required AppLocalizations l10n,
    required HomeDashboardState state,
  }) {
    final genres = state.exploreData?.genres ?? const <YtmCategoryTile>[];
    final moods = state.exploreData?.moods ?? const <YtmCategoryTile>[];

    if (genres.isEmpty && moods.isEmpty) {
      return <Widget>[_buildEmptyTabSliver(l10n)];
    }

    return <Widget>[
      if (genres.isNotEmpty) ...<Widget>[
        SliverToBoxAdapter(
          child: OrbituneSectionHeader(title: l10n.exploreGenres),
        ),
        HomeMoodBentoSliver(
          categories: genres,
          onCategoryTap: (YtmCategoryTile cat) => _openCategory(context, cat),
        ),
      ],
      if (moods.isNotEmpty) ...<Widget>[
        SliverToBoxAdapter(
          child: OrbituneSectionHeader(
            title: l10n.exploreMoods,
            topPadding: OrbituneSpacing.lg,
          ),
        ),
        HomeMoodBentoSliver(
          categories: moods,
          onCategoryTap: (YtmCategoryTile cat) => _openCategory(context, cat),
        ),
      ],
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            OrbituneSpacing.lg,
            OrbituneSpacing.xl,
            OrbituneSpacing.lg,
            OrbituneSpacing.xl,
          ),
          child: Center(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () {
                HapticFeedback.lightImpact();
                context.go(AppRoutes.explore);
              },
              icon: const Icon(Icons.explore_outlined),
              label: Text(l10n.homeOpenExplore),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildEmptyTabSliver(AppLocalizations l10n) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: OrbituneEmptyState(
        title: l10n.homeTabEmptyTitle,
        subtitle: l10n.homeTabEmptySubtitle,
        actionLabel: l10n.homeTabForYou,
        onAction: () => _selectTab(HomeDashboardTab.forYou),
      ),
    );
  }

  void _handleDiscoveryLongPress(BuildContext context, YtmDiscoveryItem item) {
    if (item.isPlayable) {
      YtmItemActions.showTrackContextSheet(context, ref, item.toTrack());
    } else {
      YtmItemActions.openDetails(context, item);
    }
  }

  void _openCategory(BuildContext context, YtmCategoryTile category) {
    context.push(
      '${AppRoutes.searchResults}?q=${Uri.encodeComponent(category.title)}&scope=genre',
    );
  }

  static YtmDiscoveryItem _trackToDiscoveryItem(Track track) {
    return YtmDiscoveryItem(
      id: track.id,
      kind: YtmItemKind.song,
      title: track.title,
      subtitle: track.artist,
      artworkUrl: track.artworkUrl,
      durationMs: track.durationMs,
      artistId: track.artistId,
      albumId: track.albumId,
      albumName: track.album,
    );
  }

  List<String> _resolveVisibleSections(
    List<String> order,
    List<String> hidden,
  ) {
    final hiddenSet = hidden.toSet();
    final ordered = <String>[];
    for (final id in order) {
      if (AppConstants.defaultHomeSectionOrder.contains(id) &&
          !ordered.contains(id) &&
          !hiddenSet.contains(id)) {
        ordered.add(id);
      }
    }
    for (final id in AppConstants.defaultHomeSectionOrder) {
      if (!ordered.contains(id) && !hiddenSet.contains(id)) {
        ordered.add(id);
      }
    }
    return ordered;
  }

  String _greetingForHour(AppLocalizations l10n, int hour) {
    if (hour < 12) return l10n.homeGreetingMorning;
    if (hour < 18) return l10n.homeGreetingAfternoon;
    return l10n.homeGreetingEvening;
  }
}

final class _WideContinueBentoRow extends StatelessWidget {
  const _WideContinueBentoRow({
    required this.continueTrack,
    required this.continuePosition,
    required this.recentlyPlayed,
    required this.dataSaver,
    required this.horizontalPadding,
    required this.onQueuePressed,
    required this.onContinueTap,
    required this.onContinueLongPress,
    required this.onQuickPickTap,
    required this.onQuickPickLongPress,
  });

  final Track continueTrack;
  final Duration continuePosition;
  final List<Track> recentlyPlayed;
  final bool dataSaver;
  final double horizontalPadding;
  final VoidCallback onQueuePressed;
  final VoidCallback onContinueTap;
  final VoidCallback onContinueLongPress;
  final ValueChanged<int> onQuickPickTap;
  final ValueChanged<Track> onQuickPickLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          OrbituneSpacing.md,
          horizontalPadding,
          0,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.homeSectionContinueListening,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      TextButton(
                        onPressed: onQueuePressed,
                        child: Text(l10n.playerQueue),
                      ),
                    ],
                  ),
                  const SizedBox(height: OrbituneSpacing.sm),
                  HomeContinueHeroCard(
                    track: continueTrack,
                    position: continuePosition,
                    dataSaver: dataSaver,
                    onTap: onContinueTap,
                    onLongPress: onContinueLongPress,
                  ),
                ],
              ),
            ),
            const SizedBox(width: OrbituneSpacing.lg),
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      l10n.homeSectionRecentlyPlayed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: OrbituneSpacing.xs),
                  HomeQuickPicksGrid(
                    tracks: recentlyPlayed,
                    dataSaver: dataSaver,
                    onTrackTap: onQuickPickTap,
                    onTrackLongPress: onQuickPickLongPress,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _ReleaseGridTile extends StatelessWidget {
  const _ReleaseGridTile({
    required this.item,
    required this.artworkSize,
    required this.dataSaver,
    required this.onTap,
    required this.onLongPress,
  });

  final YtmDiscoveryItem item;
  final double artworkSize;
  final bool dataSaver;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        onLongPress();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ArtworkImage(
            artworkUrl: item.artworkUrl,
            size: artworkSize,
            borderRadius: tokens.cardRadius,
            dataSaver: dataSaver,
            iconSize: 48,
            fallbackIcon: Icons.album_rounded,
          ),
          const SizedBox(height: OrbituneSpacing.sm),
          if (item.year != null)
            Text(
              '${item.year}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          if (item.subtitle.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              item.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
