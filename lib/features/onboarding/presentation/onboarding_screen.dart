import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';

/// Callback type for requesting initial audio/notification permissions.
typedef PermissionRequester = Future<bool> Function();

/// #2 Onboarding screen introducing Orbitune's offline/online features and
/// requesting optional runtime permissions.
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Creates an [OnboardingScreen].
  const OnboardingScreen({this.permissionRequester, super.key});

  /// Injectable permission callback for deterministic widget tests.
  final PermissionRequester? permissionRequester;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _permissionsGranted = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    HapticFeedback.lightImpact();
    final requester = widget.permissionRequester;
    bool granted;
    if (requester != null) {
      granted = await requester();
    } else {
      final statuses = await <Permission>[
        Permission.notification,
        Permission.audio,
      ].request();
      granted = statuses.values.any((PermissionStatus s) => s.isGranted);
    }

    if (mounted) {
      setState(() => _permissionsGranted = granted);
    }
  }

  Future<void> _finishOnboarding() async {
    HapticFeedback.lightImpact();
    await ref.read(settingsProvider.notifier).completeOnboarding();
    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  void _nextPage(int totalPages) {
    HapticFeedback.lightImpact();
    if (_currentPage >= totalPages - 1) {
      _finishOnboarding();
      return;
    }

    final duration = OrbituneDurations.resolve(
      context,
      OrbituneDurations.route,
    );
    if (duration == Duration.zero) {
      _pageController.jumpToPage(_currentPage + 1);
    } else {
      _pageController.animateToPage(
        _currentPage + 1,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = OrbituneDesignTokens.of(context);

    final pages = <({IconData icon, String title, String body, Color accent})>[
      (
        icon: Icons.explore_rounded,
        title: l10n.onboardingTitle1,
        body: l10n.onboardingBody1,
        accent: scheme.primary,
      ),
      (
        icon: Icons.graphic_eq_rounded,
        title: l10n.onboardingTitle2,
        body: l10n.onboardingBody2,
        accent: tokens.playAccent,
      ),
      (
        icon: Icons.verified_user_rounded,
        title: l10n.onboardingTitle3,
        body: l10n.onboardingBody3,
        accent: scheme.tertiary,
      ),
    ];

    final isLastPage = _currentPage == pages.length - 1;

    return Scaffold(
      key: const ValueKey<String>('onboarding_screen'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: OrbituneBreakpoints.maxContentWidth,
            ),
            child: Column(
              children: <Widget>[
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: TextButton(
                      key: const ValueKey<String>('onboarding_skip_btn'),
                      onPressed: _finishOnboarding,
                      child: Text(l10n.onboardingSkip),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: pages.length,
                    onPageChanged: (int index) =>
                        setState(() => _currentPage = index),
                    itemBuilder: (BuildContext context, int index) {
                      final page = pages[index];
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            const SizedBox(height: 24),
                            Container(
                              width: 112,
                              height: 112,
                              decoration: BoxDecoration(
                                color: page.accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(32),
                              ),
                              child: Icon(
                                page.icon,
                                size: 56,
                                color: page.accent,
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(
                              page.title,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.displaySmall,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              page.body,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            if (index == pages.length - 1) ...[
                              const SizedBox(height: 28),
                              OutlinedButton.icon(
                                key: const ValueKey<String>(
                                  'onboarding_permissions_btn',
                                ),
                                onPressed: _permissionsGranted
                                    ? null
                                    : _requestPermissions,
                                icon: Icon(
                                  _permissionsGranted
                                      ? Icons.check_circle_rounded
                                      : Icons.notifications_active_outlined,
                                ),
                                label: Text(
                                  _permissionsGranted
                                      ? l10n.onboardingPermissionsGranted
                                      : l10n.onboardingAllowPermissions,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        children: List<Widget>.generate(pages.length, (int i) {
                          final active = i == _currentPage;
                          return AnimatedContainer(
                            duration: OrbituneDurations.resolve(
                              context,
                              OrbituneDurations.micro,
                            ),
                            margin: const EdgeInsets.only(right: 8),
                            height: 8,
                            width: active ? 24 : 8,
                            decoration: BoxDecoration(
                              color: active
                                  ? scheme.primary
                                  : scheme.outlineVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                      FilledButton.icon(
                        key: const ValueKey<String>('onboarding_next_btn'),
                        onPressed: () => _nextPage(pages.length),
                        icon: Icon(
                          isLastPage
                              ? Icons.check_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                        label: Text(
                          isLastPage
                              ? l10n.onboardingGetStarted
                              : l10n.onboardingNext,
                        ),
                      ),
                    ],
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
