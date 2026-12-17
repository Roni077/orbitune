import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:orbitune/core/utils/path_utils.dart';

const Set<String> _imageExtensions = <String>{
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
  '.gif',
  '.bmp',
  '.heic',
};

/// Displays local or network album artwork with bounded memory/disk caching
/// and an accessible tonal fallback icon.
class ArtworkImage extends StatelessWidget {
  /// Creates an [ArtworkImage].
  const ArtworkImage({
    required this.artworkUrl,
    this.localPath,
    required this.size,
    required this.borderRadius,
    this.dataSaver = false,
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

  /// Optional icon size for the placeholder glyph.
  final double? iconSize;

  /// Fallback icon shown when no artwork is available.
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cachePx = (size * (dataSaver ? 1.0 : 2.0)).round().clamp(64, 1024);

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
      final file = File(path);
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.file(
            file,
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: cachePx,
            errorBuilder: (_, _, _) => fallback(),
          ),
        );
      }
    }

    final url = artworkUrl;
    if (url != null && url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: CachedNetworkImage(
            imageUrl: url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            memCacheWidth: cachePx,
            maxWidthDiskCache: cachePx,
            placeholder: (_, _) => fallback(),
            errorWidget: (_, _, _) => fallback(),
          ),
        );
      }
      final filePath = uri != null && uri.scheme == 'file'
          ? PathUtils.fromUri(uri)
          : url;
      final artFile = File(filePath);
      if (artFile.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.file(
            artFile,
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: cachePx,
            errorBuilder: (_, _, _) => fallback(),
          ),
        );
      }
    }

    return fallback();
  }
}
