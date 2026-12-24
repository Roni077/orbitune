import 'package:flutter/material.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:shimmer/shimmer.dart';

/// Layout-matched loading skeleton mirroring the redesigned Home `For You`
/// structure (hero card, quick-picks grid, spotlight card, and track rows).
///
/// Automatically renders static tonal placeholders when
/// `MediaQuery.disableAnimationsOf(context)` is `true`.
class HomeDashboardShimmer extends StatelessWidget {
  /// Creates a [HomeDashboardShimmer].
  const HomeDashboardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final blockColor = scheme.surfaceContainerHigh;

    final skeleton = Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        OrbituneSpacing.lg,
        tokens.pagePadding,
        OrbituneSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _HeroCardSkeleton(color: blockColor, tokens: tokens),
          const SizedBox(height: OrbituneSpacing.xl),
          _SectionTitleSkeleton(color: blockColor, width: 132),
          const SizedBox(height: OrbituneSpacing.md),
          _QuickPicksGridSkeleton(color: blockColor),
          const SizedBox(height: OrbituneSpacing.xl),
          _SectionTitleSkeleton(color: blockColor, width: 156),
          const SizedBox(height: OrbituneSpacing.md),
          _SpotlightSkeleton(color: blockColor),
          const SizedBox(height: OrbituneSpacing.xl),
          _SectionTitleSkeleton(color: blockColor, width: 124),
          const SizedBox(height: OrbituneSpacing.sm),
          for (var i = 0; i < 4; i++) ...<Widget>[
            _TrackRowSkeleton(color: blockColor, tokens: tokens),
            if (i < 3) const SizedBox(height: OrbituneSpacing.sm),
          ],
        ],
      ),
    );

    if (disableMotion) {
      return skeleton;
    }

    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHigh,
      highlightColor: scheme.surfaceContainerLowest,
      child: skeleton,
    );
  }
}

final class _SectionTitleSkeleton extends StatelessWidget {
  const _SectionTitleSkeleton({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 20,
      width: width,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

final class _HeroCardSkeleton extends StatelessWidget {
  const _HeroCardSkeleton({required this.color, required this.tokens});

  final Color color;
  final OrbituneDesignTokens tokens;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(tokens.artworkRadius),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        height: 10,
                        width: 72,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 16,
                        width: 160,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 12,
                        width: 112,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 4,
              width: double.infinity,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _QuickPicksGridSkeleton extends StatelessWidget {
  const _QuickPicksGridSkeleton({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final columns = constraints.maxWidth >= OrbituneBreakpoints.medium
            ? 3
            : 2;
        return Column(
          children: <Widget>[
            for (var r = 0; r < 3; r++) ...<Widget>[
              if (r > 0) const SizedBox(height: OrbituneSpacing.sm),
              Row(
                children: <Widget>[
                  for (var c = 0; c < columns; c++) ...<Widget>[
                    if (c > 0) const SizedBox(width: OrbituneSpacing.sm),
                    Expanded(
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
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

final class _SpotlightSkeleton extends StatelessWidget {
  const _SpotlightSkeleton({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          height: 188,
          width: double.infinity,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              width: 20,
              height: 6,
              decoration: ShapeDecoration(
                color: color,
                shape: const StadiumBorder(),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ],
        ),
      ],
    );
  }
}

final class _TrackRowSkeleton extends StatelessWidget {
  const _TrackRowSkeleton({required this.color, required this.tokens});

  final Color color;
  final OrbituneDesignTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(tokens.artworkRadius),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  height: 14,
                  width: 180,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 12,
                  width: 120,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
