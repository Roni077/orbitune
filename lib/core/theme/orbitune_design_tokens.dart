import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

/// Timing tokens used across Orbitune animations and transitions.
abstract final class OrbituneDurations {
  /// Fast micro-interaction timing (tap states, toggles).
  static const Duration micro = Duration(milliseconds: 120);

  /// Mini-player swipe and transport control transition timing.
  static const Duration miniPlayer = Duration(milliseconds: 200);

  /// Route transition and Hero expansion timing.
  static const Duration route = Duration(milliseconds: 360);

  /// Resolves [duration] to [Duration.zero] when reduced motion is active.
  static Duration resolve(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Centralized 4dp/8dp spacing rhythm used across Orbitune screens.
abstract final class OrbituneSpacing {
  /// Tight inline icon/badge gap (`4dp`).
  static const double xs = 4;

  /// List item / chip internal gap (`8dp`).
  static const double sm = 8;

  /// Card grid & carousel separation (`12dp`).
  static const double md = 12;

  /// Default compact horizontal page gutter & card padding (`16dp`).
  static const double lg = 16;

  /// Section separation & bottom scroll clearance above mini-player (`24dp`).
  static const double xl = 24;

  /// Large hero spacing (`32dp`).
  static const double xxl = 32;
}

/// Adaptive width breakpoints used with `LayoutBuilder` and `MediaQuery`.
abstract final class OrbituneBreakpoints {
  /// Minimum width for Medium layout (`NavigationRail` and grids).
  static const double medium = 600;

  /// Minimum width for Expanded layout (extended rail and two-pane Now Playing).
  static const double expanded = 1024;

  /// Maximum readable width for forms, settings, and text columns on wide screens.
  static const double maxContentWidth = 800;

  /// Maximum width for dense wide-screen grid/dashboard containers.
  static const double maxDashboardWidth = 960;
}

/// Custom Material 3 Expressive design tokens for Orbitune.
@immutable
final class OrbituneDesignTokens extends ThemeExtension<OrbituneDesignTokens> {
  /// Creates a set of [OrbituneDesignTokens].
  const OrbituneDesignTokens({
    required this.playAccent,
    required this.onPlayAccent,
    required this.amoledBorder,
    required this.cardRadius,
    required this.artworkRadius,
    required this.miniPlayerRadius,
    required this.sheetRadius,
    required this.pagePadding,
    this.dialogRadius = 28,
    this.popupRadius = 16,
    this.navBarTopRadius = 36,
    this.navBarHeight = 72,
    this.thumbnailQuality = ThumbnailQualityPreference.high,
  });

  /// Dark / AMOLED default design tokens.
  static const OrbituneDesignTokens darkDefaults = OrbituneDesignTokens(
    playAccent: Color(0xFF22C55E),
    onPlayAccent: Color(0xFF052E16),
    amoledBorder: Color(0xFF26263A),
    cardRadius: 16,
    artworkRadius: 14,
    miniPlayerRadius: 20,
    sheetRadius: 28,
    pagePadding: 16,
    dialogRadius: 28,
    popupRadius: 16,
    navBarTopRadius: 36,
    navBarHeight: 72,
    thumbnailQuality: ThumbnailQualityPreference.high,
  );

  /// Light mode design tokens.
  static const OrbituneDesignTokens lightDefaults = OrbituneDesignTokens(
    playAccent: Color(0xFF15803D),
    onPlayAccent: Color(0xFFFFFFFF),
    amoledBorder: Color(0xFFCBD5E1),
    cardRadius: 16,
    artworkRadius: 14,
    miniPlayerRadius: 20,
    sheetRadius: 28,
    pagePadding: 16,
    dialogRadius: 28,
    popupRadius: 16,
    navBarTopRadius: 36,
    navBarHeight: 72,
    thumbnailQuality: ThumbnailQualityPreference.high,
  );

  /// Accent color for primary play and live-streaming indicators.
  final Color playAccent;

  /// Foreground color rendered over [playAccent] (`>= 4.5:1` contrast).
  final Color onPlayAccent;

  /// Subtle hairline border color used on AMOLED and recessed surfaces.
  final Color amoledBorder;

  /// Corner radius for music cards, tiles, and containers.
  final double cardRadius;

  /// Corner radius for standard square album artwork thumbnails.
  final double artworkRadius;

  /// Corner radius for the docked expandable mini-player container.
  final double miniPlayerRadius;

  /// Top corner radius for bottom sheets and modal drawers.
  final double sheetRadius;

  /// Default compact horizontal page gutter (`24` on `>= 600dp`).
  final double pagePadding;

  /// Corner radius for Material 3 Expressive dialogs (`28dp`).
  final double dialogRadius;

  /// Corner radius for popup menus and dropdown menus (`16dp`).
  final double popupRadius;

  /// Top-left and top-right arch corner radius for the compact bottom navbar (`36dp`).
  final double navBarTopRadius;

  /// Minimum height of the compact bottom navbar container (`72dp`).
  final double navBarHeight;

  /// Active thumbnail resolution preference propagated to [ArtworkImage].
  final ThumbnailQualityPreference thumbnailQuality;

  /// Reads [OrbituneDesignTokens] from the current [ThemeData].
  static OrbituneDesignTokens of(BuildContext context) =>
      Theme.of(context).extension<OrbituneDesignTokens>() ?? darkDefaults;

  @override
  OrbituneDesignTokens copyWith({
    Color? playAccent,
    Color? onPlayAccent,
    Color? amoledBorder,
    double? cardRadius,
    double? artworkRadius,
    double? miniPlayerRadius,
    double? sheetRadius,
    double? pagePadding,
    double? dialogRadius,
    double? popupRadius,
    double? navBarTopRadius,
    double? navBarHeight,
    ThumbnailQualityPreference? thumbnailQuality,
  }) {
    return OrbituneDesignTokens(
      playAccent: playAccent ?? this.playAccent,
      onPlayAccent: onPlayAccent ?? this.onPlayAccent,
      amoledBorder: amoledBorder ?? this.amoledBorder,
      cardRadius: cardRadius ?? this.cardRadius,
      artworkRadius: artworkRadius ?? this.artworkRadius,
      miniPlayerRadius: miniPlayerRadius ?? this.miniPlayerRadius,
      sheetRadius: sheetRadius ?? this.sheetRadius,
      pagePadding: pagePadding ?? this.pagePadding,
      dialogRadius: dialogRadius ?? this.dialogRadius,
      popupRadius: popupRadius ?? this.popupRadius,
      navBarTopRadius: navBarTopRadius ?? this.navBarTopRadius,
      navBarHeight: navBarHeight ?? this.navBarHeight,
      thumbnailQuality: thumbnailQuality ?? this.thumbnailQuality,
    );
  }

  @override
  OrbituneDesignTokens lerp(
    covariant ThemeExtension<OrbituneDesignTokens>? other,
    double t,
  ) {
    if (other is! OrbituneDesignTokens) {
      return this;
    }
    return OrbituneDesignTokens(
      playAccent: Color.lerp(playAccent, other.playAccent, t) ?? playAccent,
      onPlayAccent:
          Color.lerp(onPlayAccent, other.onPlayAccent, t) ?? onPlayAccent,
      amoledBorder:
          Color.lerp(amoledBorder, other.amoledBorder, t) ?? amoledBorder,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t) ?? cardRadius,
      artworkRadius:
          lerpDouble(artworkRadius, other.artworkRadius, t) ?? artworkRadius,
      miniPlayerRadius:
          lerpDouble(miniPlayerRadius, other.miniPlayerRadius, t) ??
          miniPlayerRadius,
      sheetRadius: lerpDouble(sheetRadius, other.sheetRadius, t) ?? sheetRadius,
      pagePadding: lerpDouble(pagePadding, other.pagePadding, t) ?? pagePadding,
      dialogRadius:
          lerpDouble(dialogRadius, other.dialogRadius, t) ?? dialogRadius,
      popupRadius: lerpDouble(popupRadius, other.popupRadius, t) ?? popupRadius,
      navBarTopRadius:
          lerpDouble(navBarTopRadius, other.navBarTopRadius, t) ??
          navBarTopRadius,
      navBarHeight:
          lerpDouble(navBarHeight, other.navBarHeight, t) ?? navBarHeight,
      thumbnailQuality: t < 0.5 ? thumbnailQuality : other.thumbnailQuality,
    );
  }
}
