import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// #1 Splash screen warming up SQLite and routing to Onboarding or Home.
class SplashScreen extends ConsumerStatefulWidget {
  /// Creates a [SplashScreen].
  const SplashScreen({
    this.startupDelay = const Duration(milliseconds: 500),
    super.key,
  });

  /// Minimum splash visibility duration (kept short for fast startup).
  final Duration startupDelay;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navigationTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    final logger = ref.read(appLoggerProvider);
    final dbHelper = ref.read(databaseHelperProvider);
    try {
      await dbHelper.database;
    } catch (error, stack) {
      logger.warning(
        'Splash',
        'Deferred database warmup failed on splash',
        error: error,
        stackTrace: stack,
      );
    }

    if (!mounted) {
      return;
    }
    final delay = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : widget.startupDelay;

    _navigationTimer = Timer(delay, _proceed);
  }

  void _proceed() {
    if (!mounted || _navigated) {
      return;
    }
    _navigated = true;
    final completed = ref.read(settingsProvider).onboardingCompleted;
    context.go(completed ? AppRoutes.home : AppRoutes.onboarding);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      key: const ValueKey<String>('splash_screen'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: OrbituneBreakpoints.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: disableMotion
                        ? Icon(
                            Icons.graphic_eq_rounded,
                            size: 72,
                            color: scheme.primary,
                          )
                        : Lottie.asset(
                            'assets/animations/splash_orbit.json',
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.graphic_eq_rounded,
                              size: 72,
                              color: scheme.primary,
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),
                  Text(l10n.appTitle, style: theme.textTheme.displaySmall),
                  const SizedBox(height: 8),
                  Text(
                    l10n.splashLoading,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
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
