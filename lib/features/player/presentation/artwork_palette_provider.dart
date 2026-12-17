import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:palette_generator_plus/palette_generator_plus.dart';

/// Extracted artwork gradient stops and contrast scrim values for Now Playing.
@immutable
final class ArtworkGradientColors {
  /// Creates an [ArtworkGradientColors] set.
  const ArtworkGradientColors({
    required this.topColor,
    required this.middleColor,
    required this.bottomColor,
    required this.accentColor,
  });

  /// Fallback palette when artwork is missing or still decoding.
  static const ArtworkGradientColors fallback = ArtworkGradientColors(
    topColor: Color(0xFF1E1B4B),
    middleColor: Color(0xFF0F0F23),
    bottomColor: Color(0xFF090918),
    accentColor: Color(0xFF818CF8),
  );

  /// Top gradient color stop.
  final Color topColor;

  /// Middle gradient color stop.
  final Color middleColor;

  /// Bottom gradient color stop.
  final Color bottomColor;

  /// Highlight color for active visualizer and progress accents.
  final Color accentColor;
}

final Map<String, ArtworkGradientColors> _paletteCache =
    <String, ArtworkGradientColors>{};
const int _maxPaletteEntries = 20;

/// Extracts a 3-stop gradient palette from artwork (`url` or `localPath`)
/// using `palette_generator_plus` + `ColorScheme.fromImageProvider` with an
/// LRU-bounded in-memory cache.
final artworkPaletteProvider =
    FutureProvider.family<ArtworkGradientColors, ({String? url, String? path})>(
      (Ref ref, ({String? url, String? path}) key) async {
        final cacheKey = '${key.url ?? ''}|${key.path ?? ''}';
        final cached = _paletteCache[cacheKey];
        if (cached != null) {
          return cached;
        }

        final ImageProvider? provider = _resolveProvider(
          url: key.url,
          path: key.path,
        );
        if (provider == null) {
          return ArtworkGradientColors.fallback;
        }

        try {
          final resized = ResizeImage(provider, width: 64, height: 64);
          final palette = await PaletteGenerator.fromImageProvider(
            resized,
            maximumColorCount: 12,
          );
          final generatedScheme = await ColorScheme.fromImageProvider(
            provider: resized,
            brightness: Brightness.dark,
          );

          final dominant =
              palette.darkMutedColor?.color ??
              palette.dominantColor?.color ??
              generatedScheme.primaryContainer;
          final vibrant =
              palette.vibrantColor?.color ??
              palette.lightVibrantColor?.color ??
              generatedScheme.primary;

          final resolved = ArtworkGradientColors(
            topColor: Color.lerp(dominant, const Color(0xFF0F0F23), 0.25)!,
            middleColor: Color.lerp(
              generatedScheme.surfaceContainer,
              const Color(0xFF0F0F23),
              0.45,
            )!,
            bottomColor: const Color(0xFF090918),
            accentColor: vibrant,
          );

          if (_paletteCache.length >= _maxPaletteEntries) {
            _paletteCache.remove(_paletteCache.keys.first);
          }
          _paletteCache[cacheKey] = resolved;
          return resolved;
        } catch (_) {
          return ArtworkGradientColors.fallback;
        }
      },
    );

ImageProvider? _resolveProvider({String? url, String? path}) {
  if (path != null && path.isNotEmpty) {
    final file = File(path);
    if (file.existsSync()) {
      return FileImage(file);
    }
  }
  if (url != null && url.isNotEmpty) {
    final parsed = Uri.tryParse(url);
    if (parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https')) {
      return CachedNetworkImageProvider(url);
    }
  }
  return null;
}
