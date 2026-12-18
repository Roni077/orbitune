import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

/// Builds Orbitune's Material 3 Expressive [ThemeData] for Light, Dark
/// (Obsidian), and AMOLED Black modes with optional Android Dynamic Color.
abstract final class AppTheme {
  /// Default Obsidian Dark [ColorScheme] matching `docs/design.md`.
  static const ColorScheme obsidianDarkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF818CF8),
    onPrimary: Color(0xFF0F0F23),
    primaryContainer: Color(0xFF312E81),
    onPrimaryContainer: Color(0xFFE0E7FF),
    secondary: Color(0xFF22C55E),
    onSecondary: Color(0xFF052E16),
    secondaryContainer: Color(0xFF14532D),
    onSecondaryContainer: Color(0xFFDCFCE7),
    tertiary: Color(0xFF38BDF8),
    onTertiary: Color(0xFF082F49),
    tertiaryContainer: Color(0xFF0C4A6E),
    onTertiaryContainer: Color(0xFFE0F2FE),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorContainer: Color(0xFF7F1D1D),
    onErrorContainer: Color(0xFFFEE2E2),
    surface: Color(0xFF0F0F23),
    onSurface: Color(0xFFF8FAFC),
    surfaceContainerLowest: Color(0xFF090918),
    surfaceContainerLow: Color(0xFF16162A),
    surfaceContainer: Color(0xFF1B1B30),
    surfaceContainerHigh: Color(0xFF27273B),
    surfaceContainerHighest: Color(0xFF32324A),
    onSurfaceVariant: Color(0xFF94A3B8),
    outline: Color(0xFF475569),
    outlineVariant: Color(0xFF312E81),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF8FAFC),
    onInverseSurface: Color(0xFF0F172A),
    inversePrimary: Color(0xFF3730A3),
  );

  /// Pure AMOLED Black [ColorScheme] matching `docs/design.md`.
  static const ColorScheme amoledDarkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF818CF8),
    onPrimary: Color(0xFF000000),
    primaryContainer: Color(0xFF242164),
    onPrimaryContainer: Color(0xFFEEF2FF),
    secondary: Color(0xFF22C55E),
    onSecondary: Color(0xFF052E16),
    secondaryContainer: Color(0xFF14532D),
    onSecondaryContainer: Color(0xFFDCFCE7),
    tertiary: Color(0xFF38BDF8),
    onTertiary: Color(0xFF000000),
    tertiaryContainer: Color(0xFF0C4A6E),
    onTertiaryContainer: Color(0xFFE0F2FE),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorContainer: Color(0xFF7F1D1D),
    onErrorContainer: Color(0xFFFEE2E2),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFF8FAFC),
    surfaceContainerLowest: Color(0xFF000000),
    surfaceContainerLow: Color(0xFF08080F),
    surfaceContainer: Color(0xFF10101A),
    surfaceContainerHigh: Color(0xFF181826),
    surfaceContainerHighest: Color(0xFF222234),
    onSurfaceVariant: Color(0xFFA1A1B5),
    outline: Color(0xFF475569),
    outlineVariant: Color(0xFF26263A),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF8FAFC),
    onInverseSurface: Color(0xFF0F172A),
    inversePrimary: Color(0xFF3730A3),
  );

  /// High-clarity Light [ColorScheme] matching `docs/design.md`.
  static const ColorScheme crispLightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF3730A3),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE0E7FF),
    onPrimaryContainer: Color(0xFF1E1B4B),
    secondary: Color(0xFF15803D),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDCFCE7),
    onSecondaryContainer: Color(0xFF052E16),
    tertiary: Color(0xFF0369A1),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFE0F2FE),
    onTertiaryContainer: Color(0xFF082F49),
    error: Color(0xFFDC2626),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFEE2E2),
    onErrorContainer: Color(0xFF7F1D1D),
    surface: Color(0xFFF8FAFC),
    onSurface: Color(0xFF0F172A),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF1F5F9),
    surfaceContainer: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFE2E8F0),
    surfaceContainerHighest: Color(0xFFCBD5E1),
    onSurfaceVariant: Color(0xFF475569),
    outline: Color(0xFF64748B),
    outlineVariant: Color(0xFFCBD5E1),
    shadow: Color(0xFF0F172A),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF0F172A),
    onInverseSurface: Color(0xFFF8FAFC),
    inversePrimary: Color(0xFF818CF8),
  );

  /// Offline bundled `Space Grotesk` + `Inter` typography scale.
  static TextTheme buildTextTheme(ColorScheme scheme) {
    return TextTheme(
      displaySmall: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: scheme.onSurface,
      ),
      headlineLarge: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: scheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 26,
        height: 34 / 26,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 22,
        height: 30 / 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.0,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: scheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.15,
        color: scheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.25,
        color: scheme.onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.3,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: scheme.onSurface,
      ),
      labelMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        color: scheme.onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        height: 16 / 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: scheme.onSurfaceVariant,
      ),
    );
  }

  /// Resolves the Flutter [ThemeMode] from [AppThemeMode].
  static ThemeMode resolveThemeMode(AppThemeMode mode) => switch (mode) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark || AppThemeMode.amoled => ThemeMode.dark,
  };

  /// Builds the Light [ThemeData], optionally seeded by [dynamicScheme].
  static ThemeData light({
    ColorScheme? dynamicScheme,
    bool useDynamicColor = true,
    ThumbnailQualityPreference thumbnailQuality =
        ThumbnailQualityPreference.high,
  }) {
    final scheme = useDynamicColor && dynamicScheme != null
        ? dynamicScheme
        : crispLightScheme;
    final textTheme = buildTextTheme(scheme);

    return FlexThemeData.light(
      colorScheme: scheme,
      useMaterial3: true,
      blendLevel: 0,
      fontFamily: 'Inter',
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      scaffoldBackground: scheme.surface,
      subThemesData: const FlexSubThemesData(
        defaultRadius: 16,
        cardRadius: 16,
        bottomSheetRadius: 28,
        dialogRadius: 28,
        popupMenuRadius: 16,
        navigationBarSelectedLabelSchemeColor: SchemeColor.primary,
        navigationBarIndicatorSchemeColor: SchemeColor.primaryContainer,
        navigationRailIndicatorSchemeColor: SchemeColor.primaryContainer,
        inputDecoratorBorderType: FlexInputBorderType.outline,
        inputDecoratorRadius: 16,
      ),
    ).copyWith(
      popupMenuTheme: _buildPopupMenuTheme(scheme),
      dialogTheme: _buildDialogTheme(scheme, textTheme),
      menuTheme: _buildMenuTheme(scheme),
      dropdownMenuTheme: _buildDropdownMenuTheme(scheme),
      extensions: <ThemeExtension<dynamic>>[
        OrbituneDesignTokens.lightDefaults.copyWith(
          playAccent: scheme.secondary,
          onPlayAccent: scheme.onSecondary,
          thumbnailQuality: thumbnailQuality,
        ),
      ],
      pageTransitionsTheme: _pageTransitionsTheme,
    );
  }

  /// Builds Dark (Obsidian) or AMOLED Black [ThemeData].
  static ThemeData dark({
    required bool amoled,
    ColorScheme? dynamicScheme,
    bool useDynamicColor = true,
    ThumbnailQualityPreference thumbnailQuality =
        ThumbnailQualityPreference.high,
  }) {
    final baseScheme = amoled ? amoledDarkScheme : obsidianDarkScheme;
    final ColorScheme scheme;
    if (useDynamicColor && dynamicScheme != null) {
      scheme = amoled
          ? dynamicScheme.copyWith(
              surface: Colors.black,
              surfaceContainerLowest: Colors.black,
              surfaceContainerLow: const Color(0xFF08080F),
              surfaceContainer: const Color(0xFF10101A),
              surfaceContainerHigh: const Color(0xFF181826),
              outlineVariant: const Color(0xFF26263A),
            )
          : dynamicScheme;
    } else {
      scheme = baseScheme;
    }

    final textTheme = buildTextTheme(scheme);

    return FlexThemeData.dark(
      colorScheme: scheme,
      useMaterial3: true,
      blendLevel: 0,
      darkIsTrueBlack: amoled,
      fontFamily: 'Inter',
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      scaffoldBackground: amoled ? Colors.black : scheme.surface,
      subThemesData: const FlexSubThemesData(
        defaultRadius: 16,
        cardRadius: 16,
        bottomSheetRadius: 28,
        dialogRadius: 28,
        popupMenuRadius: 16,
        navigationBarSelectedLabelSchemeColor: SchemeColor.primary,
        navigationBarIndicatorSchemeColor: SchemeColor.primaryContainer,
        navigationRailIndicatorSchemeColor: SchemeColor.primaryContainer,
        inputDecoratorBorderType: FlexInputBorderType.outline,
        inputDecoratorRadius: 16,
      ),
    ).copyWith(
      popupMenuTheme: _buildPopupMenuTheme(scheme),
      dialogTheme: _buildDialogTheme(scheme, textTheme),
      menuTheme: _buildMenuTheme(scheme),
      dropdownMenuTheme: _buildDropdownMenuTheme(scheme),
      extensions: <ThemeExtension<dynamic>>[
        OrbituneDesignTokens.darkDefaults.copyWith(
          playAccent: scheme.secondary,
          onPlayAccent: scheme.onSecondary,
          amoledBorder: amoled
              ? const Color(0xFF26263A)
              : scheme.outlineVariant,
          thumbnailQuality: thumbnailQuality,
        ),
      ],
      pageTransitionsTheme: _pageTransitionsTheme,
    );
  }

  static PopupMenuThemeData _buildPopupMenuTheme(ColorScheme scheme) =>
      PopupMenuThemeData(
        color: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
      );

  static DialogThemeData _buildDialogTheme(
    ColorScheme scheme,
    TextTheme textTheme,
  ) => DialogThemeData(
    backgroundColor: scheme.surfaceContainerHigh,
    surfaceTintColor: Colors.transparent,
    elevation: 6,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    titleTextStyle: textTheme.headlineSmall,
    contentTextStyle: textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    ),
    actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
  );

  static MenuThemeData _buildMenuTheme(ColorScheme scheme) => MenuThemeData(
    style: MenuStyle(
      backgroundColor: WidgetStatePropertyAll<Color>(
        scheme.surfaceContainerHigh,
      ),
      surfaceTintColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );

  static DropdownMenuThemeData _buildDropdownMenuTheme(ColorScheme scheme) =>
      DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll<Color>(
            scheme.surfaceContainerHigh,
          ),
          surfaceTintColor: const WidgetStatePropertyAll<Color>(
            Colors.transparent,
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      );

  static const PageTransitionsTheme _pageTransitionsTheme =
      PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      );
}
