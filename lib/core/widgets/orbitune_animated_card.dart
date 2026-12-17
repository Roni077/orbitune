import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';

/// Expressive tonal music card with reduced-motion and haptic feedback support.
class OrbituneAnimatedCard extends StatelessWidget {
  /// Creates an [OrbituneAnimatedCard].
  const OrbituneAnimatedCard({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(12),
    this.index = 0,
    super.key,
  });

  /// Inner content rendered inside the tonal card.
  final Widget child;

  /// Optional tap callback triggering light haptic feedback.
  final VoidCallback? onTap;

  /// Optional long-press callback triggering medium haptic feedback.
  final VoidCallback? onLongPress;

  /// Internal padding around [child].
  final EdgeInsetsGeometry padding;

  /// Optional list index for gentle staggered entrance animation.
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final isAmoled = scheme.surface == Colors.black;

    final card = Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: isAmoled
            ? BorderSide(color: tokens.amoledBorder)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onTap!();
              },
        onLongPress: onLongPress == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onLongPress!();
              },
        child: Padding(padding: padding, child: child),
      ),
    );

    if (disableMotion) {
      return card;
    }

    final delayMs = (index.clamp(0, 6)) * 30;
    return card
        .animate(delay: Duration(milliseconds: delayMs))
        .fadeIn(duration: OrbituneDurations.miniPlayer, curve: Curves.easeOut)
        .slideY(
          begin: 0.04,
          end: 0,
          duration: OrbituneDurations.miniPlayer,
          curve: Curves.easeOutCubic,
        );
  }
}
