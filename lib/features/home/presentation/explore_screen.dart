import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/widgets/orbitune_empty_state.dart';
import 'package:orbitune/core/widgets/orbitune_error_state.dart';
import 'package:orbitune/core/widgets/orbitune_shimmer.dart';
import 'package:orbitune/features/home/presentation/explore_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:orbitune/features/youtube_music/presentation/widgets/ytm_media_cards.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Screen `#4` — Explore charts, trending music, new releases, genres, and
/// moods (`FEAT-02`, `FEAT-06`).
class ExploreScreen extends ConsumerWidget {
  /// Creates an [ExploreScreen].
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = OrbituneDesignTokens.of(context);
    final state = ref.watch(exploreNotifierProvider);
    final dataSaver = ref.watch(
      settingsProvider.select(
        (AppSettings s) =>
            s.streamingNetworkMode == StreamingNetworkMode.dataSaver,
      ),
    );
    final data = state.data;

    return Scaffold(
      key: const ValueKey<String>('explore_screen'),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(exploreNotifierProvider.notifier)
            .refresh(forceRefresh: true),
        child: CustomScrollView(
          slivers: <Widget>[
            SliverAppBar(
              floating: true,
              snap: true,
              titleSpacing: tokens.pagePadding,
              title: Text(l10n.exploreTitle),
              actions: <Widget>[
                IconButton(
                  key: const ValueKey<String>('explore_radio_btn'),
                  tooltip: l10n.drawerRadio,
                  onPressed: () => context.push(AppRoutes.radio),
                  icon: const Icon(Icons.radio_rounded),
                ),
                IconButton(
                  tooltip: l10n.navSearch,
                  onPressed: () => context.go(AppRoutes.search),
                  icon: const Icon(Icons.search_rounded),
                ),
              ],
            ),
            if (state.isLoading && data == null)
              SliverList.builder(
                itemCount: 6,
                itemBuilder: (_, _) => const OrbituneShimmerTile(),
              )
            else if (state.failure != null && data == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: OrbituneErrorState(
                  failure: state.failure!,
                  actionLabel: l10n.errorRetry,
                  onRetry: () => ref
                      .read(exploreNotifierProvider.notifier)
                      .refresh(forceRefresh: true),
                ),
              )
            else if (data == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: OrbituneEmptyState(
                  title: l10n.exploreTitle,
                  subtitle: l10n.exploreCategoryEmpty,
                  actionLabel: l10n.errorRetry,
                  onAction: () => ref
                      .read(exploreNotifierProvider.notifier)
                      .refresh(forceRefresh: true),
                ),
              )
            else ...<Widget>[
              if (state.isStale)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.pagePadding,
                      vertical: 4,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(
                        avatar: const Icon(Icons.schedule_rounded, size: 18),
                        label: Text(l10n.homeStaleBadge),
                      ),
                    ),
                  ),
                ),
              if (data.newReleases.isNotEmpty) ...<Widget>[
                SliverToBoxAdapter(
                  child: OrbituneSectionHeader(title: l10n.exploreNewReleases),
                ),
                _ResponsiveItemsSliver(
                  items: data.newReleases,
                  dataSaver: dataSaver,
                ),
              ],
              if (data.charts.trendingSongs.isNotEmpty) ...<Widget>[
                SliverToBoxAdapter(
                  child: OrbituneSectionHeader(title: l10n.exploreTopSongs),
                ),
                SliverList.builder(
                  itemCount: data.charts.trendingSongs.length.clamp(0, 12),
                  itemBuilder: (BuildContext context, int index) {
                    final item = data.charts.trendingSongs[index];
                    return YtmMediaTile(
                      item: item,
                      leadingIndex: index + 1,
                      dataSaver: dataSaver,
                      onTap: () => YtmItemActions.openItem(
                        context,
                        ref,
                        item,
                        contextItems: data.charts.trendingSongs,
                      ),
                      onLongPress: () => YtmItemActions.showTrackContextSheet(
                        context,
                        ref,
                        item.toTrack(),
                      ),
                      onMorePressed: () => YtmItemActions.showTrackContextSheet(
                        context,
                        ref,
                        item.toTrack(),
                      ),
                    );
                  },
                ),
              ],
              if (data.charts.topArtists.isNotEmpty) ...<Widget>[
                SliverToBoxAdapter(
                  child: OrbituneSectionHeader(title: l10n.exploreTopArtists),
                ),
                _ResponsiveItemsSliver(
                  items: data.charts.topArtists,
                  dataSaver: dataSaver,
                ),
              ],
              if (data.charts.topVideos.isNotEmpty) ...<Widget>[
                SliverToBoxAdapter(
                  child: OrbituneSectionHeader(title: l10n.exploreTopVideos),
                ),
                _ResponsiveItemsSliver(
                  items: data.charts.topVideos,
                  dataSaver: dataSaver,
                ),
              ],
              if (data.genres.isNotEmpty) ...<Widget>[
                SliverToBoxAdapter(
                  child: OrbituneSectionHeader(title: l10n.exploreGenres),
                ),
                _CategoryGridSliver(
                  categories: data.genres,
                  onTapCategory: (YtmCategoryTile cat) =>
                      _openCategorySheet(context, ref, cat),
                ),
              ],
              if (data.moods.isNotEmpty) ...<Widget>[
                SliverToBoxAdapter(
                  child: OrbituneSectionHeader(title: l10n.exploreMoods),
                ),
                _CategoryGridSliver(
                  categories: data.moods,
                  onTapCategory: (YtmCategoryTile cat) =>
                      _openCategorySheet(context, ref, cat),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openCategorySheet(
    BuildContext context,
    WidgetRef ref,
    YtmCategoryTile category,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = OrbituneDesignTokens.of(context);

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: SizedBox(
            height: 460,
            child: FutureBuilder<Result<List<YtmDiscoveryItem>>>(
              future: ref
                  .read(exploreNotifierProvider.notifier)
                  .loadCategoryPlaylists(category),
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<Result<List<YtmDiscoveryItem>>> snap,
                  ) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: tokens.pagePadding,
                            vertical: 8,
                          ),
                          child: Text(
                            category.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: switch (snap.connectionState) {
                            ConnectionState.waiting => ListView.builder(
                              itemCount: 4,
                              itemBuilder: (_, _) =>
                                  const OrbituneShimmerTile(),
                            ),
                            _ => switch (snap.data) {
                              Success<List<YtmDiscoveryItem>>(:final value)
                                  when value.isNotEmpty =>
                                ListView.builder(
                                  itemCount: value.length,
                                  itemBuilder: (BuildContext context, int i) {
                                    final item = value[i];
                                    return YtmMediaTile(
                                      item: item,
                                      onTap: () {
                                        Navigator.of(sheetContext).pop();
                                        YtmItemActions.openItem(
                                          context,
                                          ref,
                                          item,
                                        );
                                      },
                                    );
                                  },
                                ),
                              FailureResult<List<YtmDiscoveryItem>>(
                                :final failure,
                              ) =>
                                OrbituneErrorState(
                                  failure: failure,
                                  actionLabel: l10n.errorRetry,
                                  onRetry: () =>
                                      Navigator.of(sheetContext).pop(),
                                ),
                              _ => OrbituneEmptyState(
                                title: category.title,
                                subtitle: l10n.exploreCategoryEmpty,
                              ),
                            },
                          },
                        ),
                      ],
                    );
                  },
            ),
          ),
        );
      },
    );
  }
}

class _ResponsiveItemsSliver extends ConsumerWidget {
  const _ResponsiveItemsSliver({required this.items, required this.dataSaver});

  final List<YtmDiscoveryItem> items;
  final bool dataSaver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = OrbituneDesignTokens.of(context);
    return SliverToBoxAdapter(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth >= OrbituneBreakpoints.medium) {
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemCount: items.length,
                itemBuilder: (BuildContext context, int index) {
                  final item = items[index];
                  return YtmSquareCard(
                    item: item,
                    index: index,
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
                        : () => YtmItemActions.openDetails(context, item),
                  );
                },
              ),
            );
          }

          return SizedBox(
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
                      : () => YtmItemActions.openDetails(context, item),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _CategoryGridSliver extends StatelessWidget {
  const _CategoryGridSliver({
    required this.categories,
    required this.onTapCategory,
  });

  final List<YtmCategoryTile> categories;
  final ValueChanged<YtmCategoryTile> onTapCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: 56,
        ),
        delegate: SliverChildBuilderDelegate((BuildContext context, int index) {
          final cat = categories[index];
          final accent = cat.accentColorValue != null
              ? Color(cat.accentColorValue!)
              : scheme.primary;

          return Material(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey<String>('explore_category_${cat.id}'),
              onTap: () {
                HapticFeedback.lightImpact();
                onTapCategory(cat);
              },
              child: Row(
                children: <Widget>[
                  Container(width: 6, color: accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      cat.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          );
        }, childCount: categories.length),
      ),
    );
  }
}
