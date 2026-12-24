import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Primary view modes exposed by the Home Dashboard top pill switcher.
enum HomeDashboardTab {
  /// Personalized compact overview honoring user-ordered custom sections.
  forYou,

  /// Ranked trending charts and top artists.
  trending,

  /// Featured new release hero, responsive album/EP grid, and playlist deck.
  releases,

  /// Editorial genre and mood bento grids.
  moods;

  /// Stable `ValueKey` identifying this tab's pill control in tests.
  Key get widgetKey => ValueKey<String>('home_tab_$name');

  /// Outlined icon displayed when this tab is inactive.
  IconData get icon => switch (this) {
    HomeDashboardTab.forYou => Icons.auto_awesome_outlined,
    HomeDashboardTab.trending => Icons.local_fire_department_outlined,
    HomeDashboardTab.releases => Icons.new_releases_outlined,
    HomeDashboardTab.moods => Icons.mood_outlined,
  };

  /// Filled rounded icon displayed when this tab is active.
  IconData get selectedIcon => switch (this) {
    HomeDashboardTab.forYou => Icons.auto_awesome_rounded,
    HomeDashboardTab.trending => Icons.local_fire_department_rounded,
    HomeDashboardTab.releases => Icons.new_releases_rounded,
    HomeDashboardTab.moods => Icons.mood_rounded,
  };

  /// Returns the localized pill label for this tab.
  String label(AppLocalizations l10n) => switch (this) {
    HomeDashboardTab.forYou => l10n.homeTabForYou,
    HomeDashboardTab.trending => l10n.homeTabTrending,
    HomeDashboardTab.releases => l10n.homeTabReleases,
    HomeDashboardTab.moods => l10n.homeTabMoods,
  };
}

/// Edge-to-edge arch-bottom top header deck for the Home Dashboard mirroring
/// `OrbituneBottomNavBar`'s surface, hairline border, and stadium-pill palette.
class HomeTopDeck extends StatelessWidget {
  /// Creates a [HomeTopDeck].
  const HomeTopDeck({
    required this.greeting,
    required this.activeTab,
    required this.onTabSelected,
    required this.onSettingsPressed,
    required this.settingsTooltip,
    this.isOffline = false,
    this.isStale = false,
    this.offlineLabel,
    this.staleLabel,
    super.key,
  });

  /// Time-aware localized greeting displayed in `SpaceGrotesk headlineMedium`.
  final String greeting;

  /// Currently selected dashboard view tab.
  final HomeDashboardTab activeTab;

  /// Invoked when the user switches view tabs.
  final ValueChanged<HomeDashboardTab> onTabSelected;

  /// Invoked when the settings icon button is tapped.
  final VoidCallback onSettingsPressed;

  /// Accessible tooltip label for the settings icon button.
  final String settingsTooltip;

  /// Whether to show the offline status chip.
  final bool isOffline;

  /// Whether to show the stale cached data chip.
  final bool isStale;

  /// Optional override label for the offline chip.
  final String? offlineLabel;

  /// Optional override label for the stale chip.
  final String? staleLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isDark = theme.brightness == Brightness.dark;
    final bottomRadius = tokens.navBarTopRadius;
    final borderRadius = BorderRadius.vertical(
      bottom: Radius.circular(bottomRadius),
    );
    final borderColor = isDark
        ? tokens.amoledBorder
        : scheme.outlineVariant.withValues(alpha: 0.35);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: borderRadius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
            offset: const Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _TopDeckArchBorderPainter(
          color: borderColor,
          bottomRadius: bottomRadius,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              bottom: false,
              left: false,
              right: false,
              child: Padding(
                padding: const EdgeInsets.only(
                  top: OrbituneSpacing.sm,
                  bottom: OrbituneSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        tokens.pagePadding,
                        0,
                        OrbituneSpacing.sm,
                        0,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              greeting,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.headlineMedium,
                            ),
                          ),
                          const SizedBox(width: OrbituneSpacing.xs),
                          IconButton(
                            key: const ValueKey<String>('home_settings_btn'),
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            tooltip: settingsTooltip,
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              onSettingsPressed();
                            },
                            icon: const Icon(Icons.settings_outlined),
                          ),
                        ],
                      ),
                    ),
                    if (isOffline || isStale)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          tokens.pagePadding,
                          OrbituneSpacing.xs,
                          tokens.pagePadding,
                          OrbituneSpacing.xs,
                        ),
                        child: Wrap(
                          spacing: OrbituneSpacing.sm,
                          runSpacing: OrbituneSpacing.sm,
                          children: <Widget>[
                            if (isOffline)
                              Chip(
                                key: const ValueKey<String>(
                                  'home_offline_chip',
                                ),
                                avatar: const Icon(
                                  Icons.wifi_off_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  offlineLabel ?? l10n.homeOfflineBanner,
                                ),
                              ),
                            if (isStale)
                              Chip(
                                key: const ValueKey<String>('home_stale_chip'),
                                avatar: const Icon(
                                  Icons.schedule_rounded,
                                  size: 18,
                                ),
                                label: Text(staleLabel ?? l10n.homeStaleBadge),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: OrbituneSpacing.xs),
                    HomeModePillBar(
                      activeTab: activeTab,
                      onTabSelected: onTabSelected,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontally scrollable stadium-pill view switcher for [HomeDashboardTab].
class HomeModePillBar extends StatelessWidget {
  /// Creates a [HomeModePillBar].
  const HomeModePillBar({
    required this.activeTab,
    required this.onTabSelected,
    super.key,
  });

  /// Currently selected dashboard tab.
  final HomeDashboardTab activeTab;

  /// Invoked when the user taps a mode pill.
  final ValueChanged<HomeDashboardTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = OrbituneDesignTokens.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < HomeDashboardTab.values.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: OrbituneSpacing.sm),
            _HomeModePill(
              tab: HomeDashboardTab.values[i],
              label: HomeDashboardTab.values[i].label(l10n),
              isSelected: HomeDashboardTab.values[i] == activeTab,
              onTap: () => onTabSelected(HomeDashboardTab.values[i]),
            ),
          ],
        ],
      ),
    );
  }
}

final class _HomeModePill extends StatelessWidget {
  const _HomeModePill({
    required this.tab,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final HomeDashboardTab tab;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final duration = OrbituneDurations.resolve(
      context,
      OrbituneDurations.miniPlayer,
    );

    final backgroundColor = isSelected ? scheme.primary : Colors.transparent;
    final foregroundColor = isSelected
        ? scheme.onPrimary
        : scheme.onSurfaceVariant;
    final borderColor = isSelected
        ? Colors.transparent
        : (isDark
              ? tokens.amoledBorder
              : scheme.outlineVariant.withValues(alpha: 0.6));

    final decoration = ShapeDecoration(
      color: backgroundColor,
      shape: StadiumBorder(
        side: isSelected ? BorderSide.none : BorderSide(color: borderColor),
      ),
    );

    final innerContent = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          isSelected ? tab.selectedIcon : tab.icon,
          size: 18,
          color: foregroundColor,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelLarge?.copyWith(
            color: foregroundColor,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );

    final pillBody = duration == Duration.zero
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: decoration,
            child: innerContent,
          )
        : AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: decoration,
            child: innerContent,
          );

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: InkWell(
          key: tab.widgetKey,
          customBorder: const StadiumBorder(),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: pillBody,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _TopDeckArchBorderPainter extends CustomPainter {
  const _TopDeckArchBorderPainter({
    required this.color,
    required this.bottomRadius,
  });

  static const double _strokeWidth = 1.0;

  final Color color;
  final double bottomRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    const inset = _strokeWidth / 2;
    final maxRadius = (size.width - _strokeWidth) / 2;
    final heightCap = size.height - inset;
    final effectiveRadius = (bottomRadius - inset).clamp(
      0.0,
      maxRadius < heightCap ? maxRadius : heightCap,
    );

    final path = Path()
      ..moveTo(inset, size.height - inset - effectiveRadius)
      ..arcToPoint(
        Offset(inset + effectiveRadius, size.height - inset),
        radius: Radius.circular(effectiveRadius),
        clockwise: false,
      )
      ..lineTo(size.width - inset - effectiveRadius, size.height - inset)
      ..arcToPoint(
        Offset(size.width - inset, size.height - inset - effectiveRadius),
        radius: Radius.circular(effectiveRadius),
        clockwise: false,
      );

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TopDeckArchBorderPainter oldDelegate) =>
      color != oldDelegate.color || bottomRadius != oldDelegate.bottomRadius;
}
