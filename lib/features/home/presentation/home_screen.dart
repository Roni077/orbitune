import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_animated_card.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shell_scaffold.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/home/presentation/home_providers.dart';
import 'package:orbitune/features/home/presentation/widgets/home_section_customizer_sheet.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#3` — Personalized, customizable Home Dashboard (`FEAT-06`).
class HomeScreen extends ConsumerWidget {
  /// Creates a [HomeScreen].
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final state = ref.watch(homeNotifierProvider);
    final settings = ref.watch(settingsProvider);
    final dataSaver =
        settings.streamingNetworkMode == StreamingNetworkMode.dataSaver;
    final shellScope = OrbituneShellScope.maybeOf(context);

    final orderedSections = _resolveVisibleSections(
      settings.homeSectionOrder,
      settings.hiddenHomeSections,
    );

    return Scaffold(
      key: const ValueKey<String>('home_screen'),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(homeNotifierProvider.notifier).refresh(forceRefresh: true),
        child: CustomScrollView(
          slivers: <Widget>[
            SliverAppBar.large(
              leading: shellScope != null
                  ? IconButton(
                      key: const ValueKey<String>('home_drawer_button'),
                      tooltip: l10n.navMenuSemantic,
                      onPressed: shellScope.openDrawer,
                      icon: const Icon(Icons.menu_rounded),
                    )
                  : null,
              title: Text(_greetingForHour(l10n, DateTime.now().hour)),
              actions: <Widget>[
                IconButton(
                  key: const ValueKey<String>('home_search_shortcut_btn'),
                  tooltip: l10n.navSearch,
                  onPressed: () => context.go(AppRoutes.search),
                  icon: const Icon(Icons.search_rounded),
                ),
                IconButton(
                  key: const ValueKey<String>('home_customize_btn'),
                  tooltip: l10n.homeCustomizeSections,
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      builder: (_) => const HomeSectionCustomizerSheet(),
                    );
                  },
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
            if (state.isOffline || state.isStale)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.pagePadding,
                    4,
                    tokens.pagePadding,
                    8,
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      if (state.isOffline)
                        Chip(
                          key: const ValueKey<String>('home_offline_chip'),
                          avatar: const Icon(Icons.wifi_off_rounded, size: 18),
                          label: Text(l10n.homeOfflineBanner),
                        ),
                      if (state.isStale)
                        Chip(
                          key: const ValueKey<String>('home_stale_chip'),
                          avatar: const Icon(Icons.schedule_rounded, size: 18),
                          label: Text(l10n.homeStaleBadge),
                        ),
                    ],
                  ),
                ),
              ),
            if (state.isLoading && !state.hasAnyContent)
              SliverList.builder(
                itemCount: 4,
                itemBuilder: (BuildContext context, int index) {
                  return const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      OrbituneShimmerTile(),
                      SizedBox(height: 8),
                    ],
                  );
                },
              )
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
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.pagePadding,
                      vertical: 8,
                    ),
                    child: Card(
                      color: scheme.surfaceContainerHigh,
                      child: ListTile(
                        leading: Icon(
                          Icons.cloud_off_rounded,
                          color: scheme.error,
                        ),
                        title: Text(state.failure!.message),
                        trailing: TextButton(
                          onPressed: () => ref
                              .read(homeNotifierProvider.notifier)
                              .refresh(forceRefresh: true),
                          child: Text(l10n.errorRetry),
                        ),
                      ),
                    ),
                  ),
                ),
              ...orderedSections.map(
                (String sectionId) => _buildSectionSliver(
                  context: context,
                  ref: ref,
                  l10n: l10n,
                  sectionId: sectionId,
                  state: state,
                  dataSaver: dataSaver,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionSliver({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required String sectionId,
    required HomeDashboardState state,
    required bool dataSaver,
  }) {
    final tokens = OrbituneDesignTokens.of(context);

    switch (sectionId) {
      case 'continueListening':
        final track = state.continueTrack;
        if (track == null) return const SliverToBoxAdapter();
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
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                child: _ContinueListeningCard(
                  track: track,
                  position: state.continuePosition,
                  dataSaver: dataSaver,
                  onTap: () =>
                      YtmItemActions.playTrackWithFeedback(context, ref, track),
                ),
              ),
            ],
          ),
        );

      case 'recentlyPlayed':
        if (state.recentlyPlayed.isEmpty) return const SliverToBoxAdapter();
        return _TrackCarouselSliver(
          title: l10n.homeSectionRecentlyPlayed,
          tracks: state.recentlyPlayed,
          dataSaver: dataSaver,
        );

      case 'recentlyAdded':
        if (state.recentlyAdded.isEmpty) return const SliverToBoxAdapter();
        return _TrackCarouselSliver(
          title: l10n.homeSectionRecentlyAdded,
          tracks: state.recentlyAdded,
          dataSaver: dataSaver,
        );

      case 'quickFavorites':
        if (state.quickFavorites.isEmpty) return const SliverToBoxAdapter();
        final items = state.quickFavorites
            .map((HomeFavoriteItem f) => f.toDiscoveryItem())
            .toList(growable: false);
        return _DiscoveryCarouselSliver(
          title: l10n.homeSectionQuickFavorites,
          items: items,
          dataSaver: dataSaver,
          actionLabel: l10n.drawerFavorites,
          onAction: () => context.push(AppRoutes.favorites),
        );

      case 'genresAndMoods':
        final categories = <YtmCategoryTile>[
          ...?state.exploreData?.genres.take(8),
          ...?state.exploreData?.moods.take(8),
        ];
        if (categories.isEmpty) return const SliverToBoxAdapter();
        return SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              OrbituneSectionHeader(
                title: l10n.homeSectionGenresAndMoods,
                actionLabel: l10n.navExplore,
                onAction: () => context.go(AppRoutes.explore),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories
                      .map(
                        (YtmCategoryTile cat) => ActionChip(
                          label: Text(cat.title),
                          onPressed: () => context.push(
                            '${AppRoutes.searchResults}?q=${Uri.encodeComponent(cat.title)}&scope=genre',
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
            ],
          ),
        );

      default:
        final items = state.itemsForSection(sectionId);
        if (items.isEmpty) return const SliverToBoxAdapter();
        return _DiscoveryCarouselSliver(
          title: localizedHomeSectionTitle(l10n, sectionId),
          items: items,
          dataSaver: dataSaver,
          actionLabel: sectionId == 'chartsPreview' ? l10n.navExplore : null,
          onAction: sectionId == 'chartsPreview'
              ? () => context.go(AppRoutes.explore)
              : null,
        );
    }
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

class _ContinueListeningCard extends StatelessWidget {
  const _ContinueListeningCard({
    required this.track,
    required this.position,
    required this.dataSaver,
    required this.onTap,
  });

  final Track track;
  final Duration position;
  final bool dataSaver;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final progress = track.durationMs > 0
        ? (position.inMilliseconds / track.durationMs).clamp(0.0, 1.0)
        : 0.0;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: OrbituneAnimatedCard(
        onTap: onTap,
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                ArtworkImage(
                  artworkUrl: track.artworkUrl,
                  localPath: track.localPath,
                  size: 64,
                  borderRadius: tokens.artworkRadius,
                  dataSaver: dataSaver,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: tokens.playAccent,
                  foregroundColor: tokens.onPlayAccent,
                  child: const Icon(Icons.play_arrow_rounded),
                ),
              ],
            ),
            if (progress > 0) ...<Widget>[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: progress),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrackCarouselSliver extends ConsumerWidget {
  const _TrackCarouselSliver({
    required this.title,
    required this.tracks,
    required this.dataSaver,
  });

  final String title;
  final List<Track> tracks;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = OrbituneDesignTokens.of(context);
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          OrbituneSectionHeader(title: title),
          SizedBox(
            height: 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
              itemCount: tracks.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int index) {
                final track = tracks[index];
                final item = YtmDiscoveryItem(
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
                return YtmSquareCard(
                  item: item,
                  index: index,
                  dataSaver: dataSaver,
                  onTap: () =>
                      YtmItemActions.playTrackWithFeedback(context, ref, track),
                  onLongPress: () =>
                      YtmItemActions.showTrackContextSheet(context, ref, track),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscoveryCarouselSliver extends ConsumerWidget {
  const _DiscoveryCarouselSliver({
    required this.title,
    required this.items,
    required this.dataSaver,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final List<YtmDiscoveryItem> items;
  final bool dataSaver;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = OrbituneDesignTokens.of(context);
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          OrbituneSectionHeader(
            title: title,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          SizedBox(
            height: 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int index) {
                final item = items[index];
                return YtmSquareCard(
                  item: item,
                  index: index,
                  dataSaver: dataSaver,
                  onTap: () => YtmItemActions.openItem(context, ref, item),
                  onLongPress: item.isPlayable
                      ? () => YtmItemActions.showTrackContextSheet(
                          context,
                          ref,
                          item.toTrack(),
                        )
                      : () => YtmItemActions.openDetails(context, item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
