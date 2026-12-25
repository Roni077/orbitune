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

const Set<String> _traditionalChineseRegions = <String>{'TW', 'HK', 'MO'};

/// Parses a persisted BCP-47 locale identifier into a [Locale], returning
/// `null` when [code] is unset or empty so Flutter follows the system locale.
Locale? parseAppLocale(String? code) {
  final trimmed = code?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return null;
  }

  final parts = trimmed
      .split(RegExp(r'[-_]'))
      .where((String part) => part.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty) {
    return null;
  }

  final languageCode = parts[0].toLowerCase();
  if (parts.length == 1) {
    return Locale(languageCode);
  }

  if (parts.length == 2) {
    final second = parts[1];
    if (second.length == 4) {
      return Locale.fromSubtags(
        languageCode: languageCode,
        scriptCode: _normalizeScriptSubtag(second),
      );
    }
    if (second.length == 2 || second.length == 3) {
      return Locale.fromSubtags(
        languageCode: languageCode,
        countryCode: second.toUpperCase(),
      );
    }
    return Locale(languageCode);
  }

  final script = parts[1];
  final country = parts[2];
  if (script.length == 4 && (country.length == 2 || country.length == 3)) {
    return Locale.fromSubtags(
      languageCode: languageCode,
      scriptCode: _normalizeScriptSubtag(script),
      countryCode: country.toUpperCase(),
    );
  }
  return Locale(languageCode);
}

String _normalizeScriptSubtag(String subtag) =>
    '${subtag[0].toUpperCase()}${subtag.substring(1).toLowerCase()}';

/// Resolves the best supported [Locale] for [preferredLocales], mapping
/// Traditional Chinese script tags and `TW`/`HK`/`MO` region codes to
/// `zh-Hant` and defaulting to English when no preference matches.
Locale resolveAppLocale(
  List<Locale>? preferredLocales,
  Iterable<Locale> supportedLocales,
) {
  const simplifiedZh = Locale('zh');
  const traditionalZh = Locale.fromSubtags(
    languageCode: 'zh',
    scriptCode: 'Hant',
  );

  Locale findOrFallback(Locale target) {
    for (final supported in supportedLocales) {
      if (supported.languageCode == target.languageCode &&
          supported.scriptCode == target.scriptCode) {
        return supported;
      }
    }
    return target;
  }

  if (preferredLocales != null) {
    for (final preferred in preferredLocales) {
      final lang = preferred.languageCode.toLowerCase();
      final script = preferred.scriptCode?.toLowerCase();

      if (lang == 'zh') {
        if (script == 'hant') {
          return findOrFallback(traditionalZh);
        }
        if (script == 'hans') {
          return findOrFallback(simplifiedZh);
        }
        if (script == null || script.isEmpty) {
          final country = preferred.countryCode?.toUpperCase();
          if (country != null && _traditionalChineseRegions.contains(country)) {
            return findOrFallback(traditionalZh);
          }
          return findOrFallback(simplifiedZh);
        }
      }

      for (final supported in supportedLocales) {
        if (supported.languageCode == lang &&
            supported.scriptCode?.toLowerCase() == script) {
          return supported;
        }
      }

      for (final supported in supportedLocales) {
        if (supported.languageCode == lang &&
            (supported.scriptCode == null || supported.scriptCode!.isEmpty)) {
          return supported;
        }
      }
    }
  }

  return const Locale('en');
}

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
    final locale = parseAppLocale(settings.localeCode);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp.router(
          onGenerateTitle: (BuildContext ctx) =>
              AppLocalizations.of(ctx)!.appTitle,
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          locale: locale,
          localeListResolutionCallback: resolveAppLocale,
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
