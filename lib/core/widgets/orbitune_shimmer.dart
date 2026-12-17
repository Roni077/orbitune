import 'package:flutter/material.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:shimmer/shimmer.dart';

/// Shimmer skeleton list tile matching the dimensions of Orbitune track rows.
class OrbituneShimmerTile extends StatelessWidget {
  /// Creates an [OrbituneShimmerTile].
  const OrbituneShimmerTile({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    final row = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.pagePadding,
        vertical: 8,
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(tokens.artworkRadius),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 14,
                  width: 180,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 12,
                  width: 120,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (disableMotion) {
      return row;
    }

    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHigh,
      highlightColor: scheme.surfaceContainerLowest,
      child: row,
    );
  }
}

/// Shimmer skeleton card matching 140dp horizontal carousel music cards.
class OrbituneShimmerCard extends StatelessWidget {
  /// Creates an [OrbituneShimmerCard].
  const OrbituneShimmerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    final card = SizedBox(
      width: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 14,
            width: 112,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 12,
            width: 80,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );

    if (disableMotion) {
      return card;
    }

    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHigh,
      highlightColor: scheme.surfaceContainerLowest,
      child: card,
    );
  }
}
