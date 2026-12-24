import 'package:flutter/material.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';

/// Destination metadata displayed inside an [OrbituneBottomNavBar].
@immutable
final class OrbituneBottomNavDestination {
  /// Creates an [OrbituneBottomNavDestination].
  const OrbituneBottomNavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.key,
  });

  /// Optional key assigned to the interactive tab control.
  final Key? key;

  /// Outlined icon rendered while this tab is inactive.
  final IconData icon;

  /// Filled rounded icon rendered above [label] inside the active indicator
  /// pill while this tab is selected.
  final IconData selectedIcon;

  /// Localized label displayed beneath the icon on all tabs and announced once
  /// by semantics.
  final String label;
}

/// Compact arch-topped edge-to-edge bottom navigation bar featuring stacked
/// icon-above-label destinations with a stadium indicator pill behind the
/// active icon.
final class OrbituneBottomNavBar extends StatelessWidget {
  /// Creates an [OrbituneBottomNavBar].
  const OrbituneBottomNavBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.horizontalMargin = 0,
    super.key,
  }) : assert(destinations.length > 0, 'destinations must not be empty'),
       assert(
         selectedIndex >= 0 && selectedIndex < destinations.length,
         'selectedIndex must be within destinations bounds',
       );

  /// Ordered list of destinations rendered across the bar.
  final List<OrbituneBottomNavDestination> destinations;

  /// Zero-based index of the currently active destination.
  final int selectedIndex;

  /// Invoked with the destination index when the user taps a tab.
  final ValueChanged<int> onDestinationSelected;

  /// Horizontal outer margin around the arch silhouette.
  ///
  /// Defaults to `0` so the bar sits edge-to-edge and strokes only the top
  /// arch border.
  final double horizontalMargin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topRadius = tokens.navBarTopRadius;
    final borderRadius = BorderRadius.vertical(top: Radius.circular(topRadius));
    final borderColor = isDark
        ? tokens.amoledBorder
        : scheme.outlineVariant.withValues(alpha: 0.35);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: borderRadius,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.12),
              offset: const Offset(0, 6),
              blurRadius: 16,
            ),
          ],
        ),
        child: CustomPaint(
          foregroundPainter: _NavBarArchBorderPainter(
            color: borderColor,
            topRadius: topRadius,
            drawSideBorders: horizontalMargin > 0,
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: tokens.navBarHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: OrbituneSpacing.sm,
                      vertical: OrbituneSpacing.sm,
                    ),
                    child: Row(
                      children: <Widget>[
                        for (var i = 0; i < destinations.length; i++)
                          Expanded(
                            child: _OrbituneNavBarItem(
                              destination: destinations[i],
                              isSelected: i == selectedIndex,
                              onTap: () => onDestinationSelected(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _OrbituneNavBarItem extends StatelessWidget {
  const _OrbituneNavBarItem({
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  final OrbituneBottomNavDestination destination;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration = OrbituneDurations.resolve(
      context,
      OrbituneDurations.miniPlayer,
    );
    final baseLabelStyle =
        theme.textTheme.labelMedium ??
        const TextStyle(fontSize: 12, height: 16 / 12, letterSpacing: 0.4);
    final labelStyle = baseLabelStyle.copyWith(
      color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: destination.label,
        child: Tooltip(
          message: destination.label,
          excludeFromSemantics: true,
          child: InkWell(
            key: destination.key,
            borderRadius: BorderRadius.circular(OrbituneSpacing.lg),
            onTap: onTap,
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      width: isSelected ? 56 : 32,
                      height: 32,
                      decoration: ShapeDecoration(
                        color: isSelected ? scheme.primary : Colors.transparent,
                        shape: const StadiumBorder(),
                      ),
                      child: Center(
                        child: Icon(
                          isSelected
                              ? destination.selectedIcon
                              : destination.icon,
                          size: 24,
                          color: isSelected
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: OrbituneSpacing.xs),
                    AnimatedDefaultTextStyle(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      style: labelStyle,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      child: Text(destination.label),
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

final class _NavBarArchBorderPainter extends CustomPainter {
  const _NavBarArchBorderPainter({
    required this.color,
    required this.topRadius,
    required this.drawSideBorders,
  });

  static const double _strokeWidth = 1.0;

  final Color color;
  final double topRadius;
  final bool drawSideBorders;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    const inset = _strokeWidth / 2;
    final maxRadius = (size.width - _strokeWidth) / 2;
    final heightCap = size.height - inset;
    final effectiveRadius = (topRadius - inset).clamp(
      0.0,
      maxRadius < heightCap ? maxRadius : heightCap,
    );
    final path = Path();
    if (drawSideBorders) {
      path
        ..moveTo(inset, size.height)
        ..lineTo(inset, inset + effectiveRadius);
    } else {
      path.moveTo(inset, inset + effectiveRadius);
    }
    path
      ..arcToPoint(
        Offset(inset + effectiveRadius, inset),
        radius: Radius.circular(effectiveRadius),
      )
      ..lineTo(size.width - inset - effectiveRadius, inset)
      ..arcToPoint(
        Offset(size.width - inset, inset + effectiveRadius),
        radius: Radius.circular(effectiveRadius),
      );
    if (drawSideBorders) {
      path.lineTo(size.width - inset, size.height);
    }

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _NavBarArchBorderPainter oldDelegate) =>
      color != oldDelegate.color ||
      topRadius != oldDelegate.topRadius ||
      drawSideBorders != oldDelegate.drawSideBorders;
}
