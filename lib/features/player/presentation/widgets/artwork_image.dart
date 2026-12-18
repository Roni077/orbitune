import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:orbitune/core/theme/orbitune_design_tokens.dart';
import 'package:orbitune/core/utils/image_url_normalizer.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

const Set<String> _imageExtensions = <String>{
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
  '.gif',
  '.bmp',
  '.heic',
};

/// Shared bounded artwork disk cache (400 objects, 14-day stale eviction).
final class OrbituneArtworkCacheManager {
  OrbituneArtworkCacheManager._();

  /// Singleton cache manager instance used by [ArtworkImage].
  static final CacheManager instance = CacheManager(
    Config(
      'orbituneArtworkCache',
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 400,
    ),
  );
}

/// Displays local or network album artwork with bounded memory/disk caching,
/// selectable quality resolution, and an accessible tonal fallback icon.
class ArtworkImage extends StatelessWidget {
  /// Creates an [ArtworkImage].
  const ArtworkImage({
    required this.artworkUrl,
    this.localPath,
    required this.size,
    required this.borderRadius,
    this.dataSaver = false,
    this.thumbnailQuality,
    this.iconSize,
    this.fallbackIcon = Icons.music_note_rounded,
    super.key,
  });

  /// Remote HTTP/HTTPS artwork URL, if available.
  final String? artworkUrl;

  /// Optional local artwork image file path.
  final String? localPath;

  /// Square width/height in logical pixels.
  final double size;

  /// Corner radius for clipping.
  final double borderRadius;

  /// Reduces memory and disk cache widths when Data-Saver mode is active.
  final bool dataSaver;

  /// Optional explicit thumbnail quality override.
  final ThumbnailQualityPreference? thumbnailQuality;

  /// Optional icon size for the placeholder glyph.
  final double? iconSize;

  /// Fallback icon shown when no artwork is available.
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrbituneDesignTokens.of(context);
    final effectiveQuality = dataSaver
        ? ThumbnailQualityPreference.low
        : (thumbnailQuality ?? tokens.thumbnailQuality);
    final cachePx = ImageUrlNormalizer.targetPixelsFor(
      effectiveQuality,
      logicalSize: size,
    ).clamp(64, 1024);

    Widget fallback() => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        fallbackIcon,
        size: iconSize ?? (size * 0.45),
        color: scheme.onSurfaceVariant,
      ),
    );

    final path = localPath;
    if (path != null &&
        path.isNotEmpty &&
        _imageExtensions.contains(PathUtils.extension(path))) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.file(
          File(path),
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: cachePx,
          errorBuilder: (_, _, _) => fallback(),
        ),
      );
    }

    final url = artworkUrl;
    if (url != null && url.isNotEmpty) {
      final resolvedUrl = ImageUrlNormalizer.resolve(
        url,
        quality: effectiveQuality,
        logicalSize: size,
      );
      final uri = resolvedUrl != null ? Uri.tryParse(resolvedUrl) : null;
      if (uri != null &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          resolvedUrl != null) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: CachedNetworkImage(
            imageUrl: resolvedUrl,
            cacheManager: OrbituneArtworkCacheManager.instance,
            width: size,
            height: size,
            fit: BoxFit.cover,
            memCacheWidth: cachePx,
            memCacheHeight: cachePx,
            maxWidthDiskCache: cachePx,
            maxHeightDiskCache: cachePx,
            placeholder: (_, _) => fallback(),
            errorWidget: (_, _, _) => fallback(),
          ),
        );
      }
      final filePath = uri != null && uri.scheme == 'file'
          ? PathUtils.fromUri(uri)
          : url;
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.file(
          File(filePath),
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: cachePx,
          errorBuilder: (_, _, _) => fallback(),
        ),
      );
    }

    return fallback();
  }
}
