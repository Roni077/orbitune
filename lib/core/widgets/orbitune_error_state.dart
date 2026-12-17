import 'package:flutter/material.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';

/// User-friendly error presentation mapped from a sealed [AppFailure].
class OrbituneErrorState extends StatelessWidget {
  /// Creates an [OrbituneErrorState] with one primary recovery CTA.
  const OrbituneErrorState({
    required this.failure,
    required this.actionLabel,
    required this.onRetry,
    super.key,
  });

  /// Typed failure to translate into an icon and friendly message.
  final AppFailure failure;

  /// Label for the single recovery button.
  final String actionLabel;

  /// Callback invoked when the user triggers recovery.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    final IconData icon = switch (failure) {
      NetworkFailure(:final isOffline) =>
        isOffline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
      StreamUnavailableFailure() => Icons.music_off_rounded,
      DatabaseFailure() => Icons.storage_rounded,
      PermissionFailure() => Icons.lock_outline_rounded,
      UnauthorizedDownloadFailure() => Icons.block_rounded,
      ValidationFailure() => Icons.warning_amber_rounded,
      UnexpectedFailure() => Icons.error_outline_rounded,
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: EdgeInsets.all(tokens.pagePadding * 1.5),
          child: Card(
            color: scheme.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 48, color: scheme.error),
                  const SizedBox(height: 16),
                  Text(
                    failure.message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(actionLabel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
