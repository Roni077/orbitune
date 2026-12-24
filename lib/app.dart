import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/routing/app_router.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/core/theme/app_theme.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/settings/presentation/settings_notifier.dart';
import 'package:orbitune/l10n/app_localizations.dart';

/// Root Orbitune widget configuring theme modes, Dynamic Color, `l10n`, and
/// declarative `go_router` navigation.
class OrbituneApp extends ConsumerStatefulWidget {
  /// Creates an [OrbituneApp].
  const OrbituneApp({this.initialLocation = AppRoutes.splash, super.key});

  /// Initial route location (overridable in widget and integration tests).
  final String initialLocation;

  @override
  ConsumerState<OrbituneApp> createState() => _OrbituneAppState();
}

class _OrbituneAppState extends ConsumerState<OrbituneApp> {
  late final GoRouter _router;
  AppLifecycleListener? _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(ref, initialLocation: widget.initialLocation);
    _lifecycleListener = AppLifecycleListener(
      onPause: () =>
          unawaited(ref.read(sessionLogWriterProvider).exportCurrentSession()),
      onHide: () =>
          unawaited(ref.read(sessionLogWriterProvider).exportCurrentSession()),
      onDetach: () => unawaited(
        ref
            .read(sessionLogWriterProvider)
            .exportCurrentSession(markFinalized: true),
      ),
    );
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    _lifecycleListener = null;
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isAmoled = settings.themeMode == AppThemeMode.amoled;
    final locale = settings.localeCode != null
        ? Locale(settings.localeCode!)
        : null;

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp.router(
          onGenerateTitle: (BuildContext ctx) =>
              AppLocalizations.of(ctx)!.appTitle,
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          locale: locale,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          themeMode: AppTheme.resolveThemeMode(settings.themeMode),
          theme: AppTheme.light(
            dynamicScheme: lightDynamic?.harmonized(),
            useDynamicColor: settings.useDynamicColor,
            thumbnailQuality: settings.thumbnailQuality,
          ),
          darkTheme: AppTheme.dark(
            amoled: isAmoled,
            dynamicScheme: darkDynamic?.harmonized(),
            useDynamicColor: settings.useDynamicColor,
            thumbnailQuality: settings.thumbnailQuality,
          ),
        );
      },
    );
  }
}
