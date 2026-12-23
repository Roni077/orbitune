import 'package:flutter/material.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';

/// Destination metadata displayed inside an [OrbituneBottomNavBar].
@immutable
final class OrbituneBottomNavDestination {
  /// Creates an [OrbituneBottomNavDestination].
  const OrbituneBottomNavDestination({
    required this.selectedIcon,
    required this.label,
    this.key,
  });

  /// Optional key assigned to the interactive tab control.
  final Key? key;

  /// Rounded icon rendered alongside [label] while this tab is active.
  final IconData selectedIcon;

  /// Localized label shown inside both active and inactive tab states.
  final String label;
}

/// Compact arch-topped bottom navigation bar featuring a stadium pill for the
/// active destination and text-only labels for inactive destinations.
final class OrbituneBottomNavBar extends StatelessWidget {
  /// Creates an [OrbituneBottomNavBar].
  const OrbituneBottomNavBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.horizontalMargin = OrbituneSpacing.md,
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

  /// Horizontal outer margin keeping the arch silhouette clear of screen edges.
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
                      horizontal: OrbituneSpacing.md,
                      vertical: 10,
                    ),
                    child: Row(
                      children: <Widget>[
                        for (var i = 0; i < destinations.length; i++)
                          Expanded(
                            flex: i == selectedIndex ? 16 : 10,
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
    final labelStyle = theme.textTheme.labelMedium?.copyWith(
      color: isSelected ? scheme.onPrimary : scheme.onSurfaceVariant,
      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Tooltip(
          message: destination.label,
          excludeFromSemantics: true,
          child: InkWell(
            key: destination.key,
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? 12 : 4,
                vertical: 6,
              ),
              decoration: ShapeDecoration(
                color: isSelected ? scheme.primary : Colors.transparent,
                shape: const StadiumBorder(),
              ),
              child: Center(
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: isSelected
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            destination.selectedIcon,
                            size: 20,
                            color: scheme.onPrimary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              destination.label,
                              style: labelStyle,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        destination.label,
                        style: labelStyle,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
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
  });

  static const double _strokeWidth = 1.0;

  final Color color;
  final double topRadius;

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
    final path = Path()
      ..moveTo(inset, size.height)
      ..lineTo(inset, inset + effectiveRadius)
      ..arcToPoint(
        Offset(inset + effectiveRadius, inset),
        radius: Radius.circular(effectiveRadius),
      )
      ..lineTo(size.width - inset - effectiveRadius, inset)
      ..arcToPoint(
        Offset(size.width - inset, inset + effectiveRadius),
        radius: Radius.circular(effectiveRadius),
      )
      ..lineTo(size.width - inset, size.height);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _NavBarArchBorderPainter oldDelegate) =>
      color != oldDelegate.color || topRadius != oldDelegate.topRadius;
}
