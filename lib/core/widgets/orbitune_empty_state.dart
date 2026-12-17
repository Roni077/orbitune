import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';

/// Reusable empty state widget pairing a Lottie visual with a single clear CTA.
class OrbituneEmptyState extends StatelessWidget {
  /// Creates an [OrbituneEmptyState].
  const OrbituneEmptyState({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.fallbackIcon = Icons.music_note_rounded,
    this.lottieAsset = 'assets/animations/empty_music.json',
    super.key,
  });

  /// Concise primary empty-state headline.
  final String title;

  /// Helpful explanation guiding the user's next step.
  final String subtitle;

  /// Optional label for the single primary CTA button.
  final String? actionLabel;

  /// Callback invoked when the CTA button is pressed.
  final VoidCallback? onAction;

  /// Vector icon displayed when animations are disabled or asset loading fails.
  final IconData fallbackIcon;

  /// Bundled Lottie JSON animation asset path.
  final String lottieAsset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsets.all(tokens.pagePadding * 1.5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: disableMotion
                    ? Icon(fallbackIcon, size: 64, color: scheme.primary)
                    : Lottie.asset(
                        lottieAsset,
                        fit: BoxFit.contain,
                        animate: true,
                        repeat: false,
                        errorBuilder: (_, _, _) =>
                            Icon(fallbackIcon, size: 64, color: scheme.primary),
                      ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                FilledButton.tonalIcon(
                  onPressed: onAction,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
