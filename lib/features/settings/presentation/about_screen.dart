import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// #22 About Orbitune screen displaying version metadata and open-source values.
class AboutScreen extends ConsumerWidget {
  /// Creates an [AboutScreen].
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final packageInfoAsync = ref.watch(packageInfoProvider);

    return Scaffold(
      key: const ValueKey<String>('about_screen'),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar.large(title: Text(l10n.aboutTitle)),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: OrbituneBreakpoints.maxContentWidth,
                ),
                child: Padding(
                  padding: EdgeInsets.all(tokens.pagePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Card(
                        color: scheme.surfaceContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.cardRadius,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: <Widget>[
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 40,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                l10n.appTitle,
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 6),
                              packageInfoAsync.when(
                                data: (info) => Text(
                                  l10n.settingsVersion(
                                    info.version,
                                    info.buildNumber,
                                  ),
                                  style: theme.textTheme.bodySmall,
                                ),
                                loading: () => const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                error: (_, _) => Text(
                                  AppConstants.licenseName,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.appTagline,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _AboutInfoTile(
                        icon: Icons.verified_user_outlined,
                        title: l10n.aboutOpenSourceTitle,
                        body: l10n.aboutOpenSourceBody,
                      ),
                      const SizedBox(height: 12),
                      _AboutInfoTile(
                        icon: Icons.layers_outlined,
                        title: l10n.aboutTechStackTitle,
                        body: l10n.aboutTechStackBody,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('about_licenses_btn'),
                        onPressed: () => context.push(AppRoutes.licenses),
                        icon: const Icon(Icons.description_outlined),
                        label: Text(l10n.aboutLicensesButton),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutInfoTile extends StatelessWidget {
  const _AboutInfoTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    return Card(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: scheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
