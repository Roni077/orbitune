import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/presentation/widgets/artwork_image.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';

/// Compact 2-column (or 3-column on `>= 600dp`) quick-picks tile grid that
/// expands vertically with text scaling and avoids nested scroll views.
class HomeQuickPicksGrid extends StatelessWidget {
  /// Creates a [HomeQuickPicksGrid].
  const HomeQuickPicksGrid({
    required this.tracks,
    required this.dataSaver,
    required this.onTrackTap,
    this.onTrackLongPress,
    super.key,
  });

  /// Tracks shown inside the grid (capped at 6 compact / 9 wide).
  final List<Track> tracks;

  /// Reduces artwork decode resolution when Data-Saver mode is enabled.
  final bool dataSaver;

  /// Invoked with the tapped track index.
  final ValueChanged<int> onTrackTap;

  /// Optional long-press callback opening track actions.
  final ValueChanged<Track>? onTrackLongPress;

  @override
  Widget build(BuildContext context) {
    if (tracks.isEmpty) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final columns = constraints.maxWidth >= OrbituneBreakpoints.medium
            ? 3
            : 2;
        final maxItems = columns * 3;
        final visible = tracks.take(maxItems).toList(growable: false);
        final rowCount = (visible.length + columns - 1) ~/ columns;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var r = 0; r < rowCount; r++) ...<Widget>[
              if (r > 0) const SizedBox(height: OrbituneSpacing.sm),
              Row(
                children: <Widget>[
                  for (var c = 0; c < columns; c++) ...<Widget>[
                    if (c > 0) const SizedBox(width: OrbituneSpacing.sm),
                    Expanded(
                      child: (r * columns + c) < visible.length
                          ? _QuickPickTile(
                              track: visible[r * columns + c],
                              dataSaver: dataSaver,
                              onTap: () => onTrackTap(r * columns + c),
                              onLongPress: onTrackLongPress == null
                                  ? null
                                  : () => onTrackLongPress!(
                                      visible[r * columns + c],
                                    ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

final class _QuickPickTile extends StatelessWidget {
  const _QuickPickTile({
    required this.track,
    required this.dataSaver,
    required this.onTap,
    this.onLongPress,
  });

  final Track track;
  final bool dataSaver;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isAmoled = scheme.surface == Colors.black;

    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isAmoled
            ? BorderSide(color: tokens.amoledBorder)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        onLongPress: onLongPress == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onLongPress!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: ArtworkImage(
                  artworkUrl: track.artworkUrl,
                  localPath: track.localPath,
                  size: 48,
                  borderRadius: 9,
                  dataSaver: dataSaver,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8, left: 4),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slim horizontal pill strip for favorited songs, artists, albums, and
/// playlists.
class HomeQuickFavoritesStrip extends StatelessWidget {
  /// Creates a [HomeQuickFavoritesStrip].
  const HomeQuickFavoritesStrip({
    required this.items,
    required this.dataSaver,
    required this.onItemTap,
    this.onItemLongPress,
    super.key,
  });

  /// Favorited discovery items rendered as compact pills.
  final List<YtmDiscoveryItem> items;

  /// Reduces artwork decode resolution when Data-Saver mode is enabled.
  final bool dataSaver;

  /// Invoked when a favorite pill is tapped.
  final ValueChanged<YtmDiscoveryItem> onItemTap;

  /// Optional long-press callback opening contextual actions.
  final ValueChanged<YtmDiscoveryItem>? onItemLongPress;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark
        ? tokens.amoledBorder
        : scheme.outlineVariant.withValues(alpha: 0.45);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: OrbituneSpacing.sm),
            Material(
              color: scheme.surfaceContainer,
              shape: StadiumBorder(side: BorderSide(color: borderColor)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () {
                  HapticFeedback.lightImpact();
                  onItemTap(items[i]);
                },
                onLongPress: onItemLongPress == null
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        onItemLongPress!(items[i]);
                      },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        ArtworkImage(
                          artworkUrl: items[i].artworkUrl,
                          size: 40,
                          borderRadius: items[i].kind == YtmItemKind.artist
                              ? 20
                              : 12,
                          dataSaver: dataSaver,
                          fallbackIcon: items[i].kind == YtmItemKind.artist
                              ? Icons.person_rounded
                              : Icons.favorite_rounded,
                        ),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Text(
                            items[i].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Swipeable horizontal pages of stacked track rows (YouTube Music style).
class HomePagedTrackStack extends StatefulWidget {
  /// Creates a [HomePagedTrackStack].
  const HomePagedTrackStack({
    required this.items,
    required this.dataSaver,
    required this.onItemTap,
    this.onItemLongPress,
    this.onMorePressed,
    this.rowsPerPage = 4,
    super.key,
  }) : assert(rowsPerPage > 0, 'rowsPerPage must be positive');

  /// Discovery tracks distributed into columns of [rowsPerPage] items.
  final List<YtmDiscoveryItem> items;

  /// Reduces artwork decode resolution when Data-Saver mode is enabled.
  final bool dataSaver;

  /// Invoked with the global item index inside [items] when a row is tapped.
  final ValueChanged<int> onItemTap;

  /// Optional long-press callback opening contextual actions.
  final ValueChanged<YtmDiscoveryItem>? onItemLongPress;

  /// Optional trailing overflow menu callback.
  final ValueChanged<YtmDiscoveryItem>? onMorePressed;

  /// Maximum vertical rows shown per horizontal page.
  final int rowsPerPage;

  @override
  State<HomePagedTrackStack> createState() => _HomePagedTrackStackState();
}

class _HomePagedTrackStackState extends State<HomePagedTrackStack> {
  PageController? _pageController;
  double _viewportFraction = 0.90;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.sizeOf(
      context,
    ).width.clamp(0.0, OrbituneBreakpoints.maxDashboardWidth);
    final nextFraction = width >= OrbituneBreakpoints.medium ? 0.48 : 0.90;
    if (_pageController == null || _viewportFraction != nextFraction) {
      final previous = _pageController;
      _viewportFraction = nextFraction;
      _pageController = PageController(viewportFraction: _viewportFraction);
      previous?.dispose();
    }
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }
    final pageCount =
        (widget.items.length + widget.rowsPerPage - 1) ~/ widget.rowsPerPage;
    final visibleRows = widget.items.length < widget.rowsPerPage
        ? widget.items.length
        : widget.rowsPerPage;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final rowHeight = 62.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 20.0);
    final totalHeight = visibleRows * rowHeight;

    return SizedBox(
      height: totalHeight,
      child: PageView.builder(
        controller: _pageController,
        itemCount: pageCount,
        itemBuilder: (BuildContext context, int pageIndex) {
          final start = pageIndex * widget.rowsPerPage;
          final end = (start + widget.rowsPerPage).clamp(
            0,
            widget.items.length,
          );
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (var idx = start; idx < end; idx++)
                  _CompactTrackRow(
                    item: widget.items[idx],
                    dataSaver: widget.dataSaver,
                    onTap: () => widget.onItemTap(idx),
                    onLongPress: widget.onItemLongPress == null
                        ? null
                        : () => widget.onItemLongPress!(widget.items[idx]),
                    onMorePressed: widget.onMorePressed == null
                        ? null
                        : () => widget.onMorePressed!(widget.items[idx]),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

final class _CompactTrackRow extends StatelessWidget {
  const _CompactTrackRow({
    required this.item,
    required this.dataSaver,
    required this.onTap,
    this.onLongPress,
    this.onMorePressed,
  });

  final YtmDiscoveryItem item;
  final bool dataSaver;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMorePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final durationLabel = item.durationMs > 0
        ? _formatDuration(Duration(milliseconds: item.durationMs))
        : null;
    final subtitleParts = <String>[
      if (item.subtitle.isNotEmpty) item.subtitle,
      ?durationLabel,
    ];

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        onLongPress: onLongPress == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onLongPress!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(
              children: <Widget>[
                ArtworkImage(
                  artworkUrl: item.artworkUrl,
                  size: 48,
                  borderRadius: item.kind == YtmItemKind.artist
                      ? 24
                      : tokens.artworkRadius,
                  dataSaver: dataSaver,
                  fallbackIcon: item.kind == YtmItemKind.artist
                      ? Icons.person_rounded
                      : Icons.music_note_rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (subtitleParts.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          subtitleParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onMorePressed != null)
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      onMorePressed!();
                    },
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Borderless horizontal strip of circular artist portraits.
class HomeArtistCircleStrip extends StatelessWidget {
  /// Creates a [HomeArtistCircleStrip].
  const HomeArtistCircleStrip({
    required this.artists,
    required this.dataSaver,
    required this.onArtistTap,
    this.onArtistLongPress,
    super.key,
  });

  /// Artist discovery items displayed in the strip.
  final List<YtmDiscoveryItem> artists;

  /// Reduces artwork decode resolution when Data-Saver mode is enabled.
  final bool dataSaver;

  /// Invoked when an artist circle is tapped.
  final ValueChanged<YtmDiscoveryItem> onArtistTap;

  /// Optional long-press callback.
  final ValueChanged<YtmDiscoveryItem>? onArtistLongPress;

  @override
  Widget build(BuildContext context) {
    if (artists.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final tokens = OrbituneDesignTokens.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final stripHeight = 100.0 + (40.0 * textScale.clamp(1.0, 2.0));

    return SizedBox(
      height: stripHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
        itemCount: artists.length,
        separatorBuilder: (_, _) => const SizedBox(width: OrbituneSpacing.md),
        itemBuilder: (BuildContext context, int index) {
          final artist = artists[index];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              HapticFeedback.lightImpact();
              onArtistTap(artist);
            },
            onLongPress: onArtistLongPress == null
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    onArtistLongPress!(artist);
                  },
            child: SizedBox(
              width: 96,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ClipOval(
                      child: ArtworkImage(
                        artworkUrl: artist.artworkUrl,
                        size: 80,
                        borderRadius: 40,
                        dataSaver: dataSaver,
                        iconSize: 36,
                        fallbackIcon: Icons.person_rounded,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      artist.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Artwork-first frameless horizontal shelf for albums, EPs, and playlists.
///
/// Set [showDeckLip] to `true` to draw layered top-edge deck bars above covers
/// so playlists read distinctly from albums.
class HomeFramelessMediaShelf extends StatelessWidget {
  /// Creates a [HomeFramelessMediaShelf].
  const HomeFramelessMediaShelf({
    required this.items,
    required this.dataSaver,
    required this.onItemTap,
    this.onItemLongPress,
    this.showDeckLip = false,
    super.key,
  });

  /// Album, release, or playlist discovery items.
  final List<YtmDiscoveryItem> items;

  /// Reduces artwork decode resolution when Data-Saver mode is enabled.
  final bool dataSaver;

  /// Invoked when an item is tapped.
  final ValueChanged<YtmDiscoveryItem> onItemTap;

  /// Optional long-press callback.
  final ValueChanged<YtmDiscoveryItem>? onItemLongPress;

  /// Draws subtle layered deck-lip bars above artwork when `true`.
  final bool showDeckLip;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final baseHeight = showDeckLip ? 166.0 : 154.0;
    final shelfHeight = baseHeight + (56.0 * textScale.clamp(1.0, 2.0));

    return SizedBox(
      height: shelfHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: OrbituneSpacing.md),
        itemBuilder: (BuildContext context, int index) {
          final item = items[index];
          return InkWell(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            onTap: () {
              HapticFeedback.lightImpact();
              onItemTap(item);
            },
            onLongPress: onItemLongPress == null
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    onItemLongPress!(item);
                  },
            child: SizedBox(
              width: 144,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (showDeckLip) ...<Widget>[
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant.withValues(alpha: 0.35),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 7),
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  ArtworkImage(
                    artworkUrl: item.artworkUrl,
                    size: 144,
                    borderRadius: tokens.cardRadius,
                    dataSaver: dataSaver,
                    iconSize: 48,
                    fallbackIcon: showDeckLip
                        ? Icons.queue_music_rounded
                        : Icons.album_rounded,
                  ),
                  const SizedBox(height: 8),
                  if (item.year != null)
                    Text(
                      '${item.year}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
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
            ),
          );
        },
      ),
    );
  }
}

/// Ranked vertical chart list with tabular `01..N` `SpaceGrotesk` numerals and
/// indented hairline dividers.
class HomeRankedChartList extends StatelessWidget {
  /// Creates a [HomeRankedChartList].
  const HomeRankedChartList({
    required this.items,
    required this.dataSaver,
    required this.onItemTap,
    this.onItemLongPress,
    this.onMorePressed,
    this.maxItems,
    super.key,
  });

  /// Ordered chart entries to rank starting from `01`.
  final List<YtmDiscoveryItem> items;

  /// Reduces artwork decode resolution when Data-Saver mode is enabled.
  final bool dataSaver;

  /// Invoked with the zero-based item index when a chart row is tapped.
  final ValueChanged<int> onItemTap;

  /// Optional long-press callback opening contextual actions.
  final ValueChanged<YtmDiscoveryItem>? onItemLongPress;

  /// Optional trailing overflow menu callback.
  final ValueChanged<YtmDiscoveryItem>? onMorePressed;

  /// Optional limit for preview slices (e.g., `5` inside `For You`).
  final int? maxItems;

  @override
  Widget build(BuildContext context) {
    final visible = maxItems != null
        ? items.take(maxItems!).toList(growable: false)
        : items;
    if (visible.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dividerColor = scheme.outlineVariant.withValues(
      alpha: isDark ? 0.50 : 0.40,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < visible.length; i++) ...<Widget>[
          if (i > 0)
            Divider(
              height: 1,
              thickness: 1,
              indent: tokens.pagePadding + 36 + 12,
              endIndent: tokens.pagePadding,
              color: dividerColor,
            ),
          _RankedChartRow(
            rank: i + 1,
            item: visible[i],
            dataSaver: dataSaver,
            onTap: () => onItemTap(i),
            onLongPress: onItemLongPress == null
                ? null
                : () => onItemLongPress!(visible[i]),
            onMorePressed: onMorePressed == null
                ? null
                : () => onMorePressed!(visible[i]),
          ),
        ],
      ],
    );
  }
}

final class _RankedChartRow extends StatelessWidget {
  const _RankedChartRow({
    required this.rank,
    required this.item,
    required this.dataSaver,
    required this.onTap,
    this.onLongPress,
    this.onMorePressed,
  });

  final int rank;
  final YtmDiscoveryItem item;
  final bool dataSaver;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMorePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isTopThree = rank <= 3;
    final durationLabel = item.durationMs > 0
        ? _formatDuration(Duration(milliseconds: item.durationMs))
        : null;
    final subtitleParts = <String>[
      if (item.subtitle.isNotEmpty) item.subtitle,
      ?durationLabel,
    ];

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        onLongPress: onLongPress == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onLongPress!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: tokens.pagePadding,
              vertical: 6,
            ),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 36,
                  child: Text(
                    rank.toString().padLeft(2, '0'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: 'SpaceGrotesk',
                      fontWeight: FontWeight.w700,
                      color: isTopThree
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ArtworkImage(
                  artworkUrl: item.artworkUrl,
                  size: 48,
                  borderRadius: item.kind == YtmItemKind.artist
                      ? 24
                      : tokens.artworkRadius,
                  dataSaver: dataSaver,
                  fallbackIcon: item.kind == YtmItemKind.artist
                      ? Icons.person_rounded
                      : Icons.music_note_rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (subtitleParts.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          subtitleParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onMorePressed != null)
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      onMorePressed!();
                    },
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Non-sliver 2-column gradient bento grid for mood and genre preview blocks.
class HomeMoodBentoGrid extends StatelessWidget {
  /// Creates a [HomeMoodBentoGrid].
  const HomeMoodBentoGrid({
    required this.categories,
    required this.onCategoryTap,
    this.maxItems,
    super.key,
  });

  /// Categories to display inside the bento grid.
  final List<YtmCategoryTile> categories;

  /// Invoked when a category tile is tapped.
  final ValueChanged<YtmCategoryTile> onCategoryTap;

  /// Optional maximum number of tiles to render (e.g., `4` in `For You`).
  final int? maxItems;

  @override
  Widget build(BuildContext context) {
    final visible = maxItems != null
        ? categories.take(maxItems!).toList(growable: false)
        : categories;
    if (visible.isEmpty) {
      return const SizedBox.shrink();
    }
    final tokens = OrbituneDesignTokens.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final tileExtent = 76.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 24.0);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: tileExtent,
        ),
        itemCount: visible.length,
        itemBuilder: (BuildContext context, int index) => _MoodBentoTile(
          category: visible[index],
          onTap: () => onCategoryTap(visible[index]),
        ),
      ),
    );
  }
}

/// Sliver variant of [HomeMoodBentoGrid] for full Moods & Genres views.
class HomeMoodBentoSliver extends StatelessWidget {
  /// Creates a [HomeMoodBentoSliver].
  const HomeMoodBentoSliver({
    required this.categories,
    required this.onCategoryTap,
    this.maxItems,
    super.key,
  });

  /// Categories to display inside the sliver grid.
  final List<YtmCategoryTile> categories;

  /// Invoked when a category tile is tapped.
  final ValueChanged<YtmCategoryTile> onCategoryTap;

  /// Optional maximum number of tiles to render.
  final int? maxItems;

  @override
  Widget build(BuildContext context) {
    final visible = maxItems != null
        ? categories.take(maxItems!).toList(growable: false)
        : categories;
    if (visible.isEmpty) {
      return const SliverToBoxAdapter();
    }
    final tokens = OrbituneDesignTokens.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final tileExtent = 76.0 + ((textScale - 1.0).clamp(0.0, 1.0) * 24.0);

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 200,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          mainAxisExtent: tileExtent,
        ),
        delegate: SliverChildBuilderDelegate(
          (BuildContext context, int index) => _MoodBentoTile(
            category: visible[index],
            onTap: () => onCategoryTap(visible[index]),
          ),
          childCount: visible.length,
        ),
      ),
    );
  }
}

final class _MoodBentoTile extends StatelessWidget {
  const _MoodBentoTile({required this.category, required this.onTap});

  final YtmCategoryTile category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isAmoled = scheme.surface == Colors.black;

    final accent = category.accentColorValue != null
        ? Color(category.accentColorValue!)
        : _fallbackAccent(category.title, scheme);
    final startAlpha = isDark ? 0.14 : 0.10;
    final endAlpha = isDark ? 0.05 : 0.03;
    final borderRadius = BorderRadius.circular(tokens.cardRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accent.withValues(alpha: startAlpha),
            accent.withValues(alpha: endAlpha),
          ],
        ),
        borderRadius: borderRadius,
        border: isAmoled ? Border.all(color: tokens.amoledBorder) : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey<String>('home_mood_tile_${category.id}'),
            onTap: () {
              HapticFeedback.lightImpact();
              onTap();
            },
            child: Row(
              children: <Widget>[
                Container(width: 5, color: accent),
                const SizedBox(width: 12),
                Icon(
                  _iconForCategory(category.title, isMood: category.isMood),
                  size: 22,
                  color: scheme.onSurface,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Text(
                      category.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _fallbackAccent(String title, ColorScheme scheme) {
    final palette = <Color>[
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      const Color(0xFFF59E0B),
      const Color(0xFFEC4899),
      const Color(0xFF14B8A6),
    ];
    final hash = title.toLowerCase().codeUnits.fold<int>(
      0,
      (int acc, int code) => (acc * 31 + code) & 0x7FFFFFFF,
    );
    return palette[hash % palette.length];
  }

  static IconData _iconForCategory(String title, {required bool isMood}) {
    final lower = title.toLowerCase();
    if (lower.contains('chill') || lower.contains('relax')) {
      return Icons.spa_rounded;
    }
    if (lower.contains('sleep') || lower.contains('night')) {
      return Icons.bedtime_rounded;
    }
    if (lower.contains('focus') || lower.contains('study')) {
      return Icons.psychology_rounded;
    }
    if (lower.contains('workout') ||
        lower.contains('fitness') ||
        lower.contains('gym') ||
        lower.contains('energy')) {
      return Icons.fitness_center_rounded;
    }
    if (lower.contains('party') || lower.contains('dance')) {
      return Icons.celebration_rounded;
    }
    if (lower.contains('pop')) {
      return Icons.star_rounded;
    }
    if (lower.contains('rock') || lower.contains('metal')) {
      return Icons.electric_bolt_rounded;
    }
    if (lower.contains('jazz') || lower.contains('blues')) {
      return Icons.piano_rounded;
    }
    if (lower.contains('hip') || lower.contains('rap')) {
      return Icons.mic_rounded;
    }
    if (lower.contains('electronic') ||
        lower.contains('edm') ||
        lower.contains('house') ||
        lower.contains('techno')) {
      return Icons.equalizer_rounded;
    }
    if (lower.contains('indie') || lower.contains('acoustic')) {
      return Icons.album_rounded;
    }
    if (lower.contains('classical') || lower.contains('instrumental')) {
      return Icons.music_note_rounded;
    }
    if (lower.contains('latin') ||
        lower.contains('salsa') ||
        lower.contains('reggae')) {
      return Icons.wb_sunny_rounded;
    }
    if (lower.contains('r&b') || lower.contains('soul')) {
      return Icons.headphones_rounded;
    }
    if (lower.contains('country') || lower.contains('folk')) {
      return Icons.landscape_rounded;
    }
    if (lower.contains('romance') || lower.contains('love')) {
      return Icons.favorite_rounded;
    }
    if (lower.contains('sad') || lower.contains('melancholy')) {
      return Icons.water_drop_rounded;
    }
    if (lower.contains('happy') || lower.contains('feel good')) {
      return Icons.sentiment_satisfied_alt_rounded;
    }
    if (lower.contains('commute') || lower.contains('drive')) {
      return Icons.directions_car_rounded;
    }
    if (lower.contains('gaming') || lower.contains('game')) {
      return Icons.sports_esports_rounded;
    }
    if (lower.contains('podcast')) {
      return Icons.podcasts_rounded;
    }
    return isMood ? Icons.mood_rounded : Icons.music_note_rounded;
  }
}

String _formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds.clamp(0, 86400);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final secStr = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:$secStr';
  }
  return '$minutes:$secStr';
}
