import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:orbitune/core/utils/path_utils.dart';

/// Result of compressing/downscaling artwork bytes via [ArtworkCompressor].
@immutable
final class CompressedArtworkResult {
  /// Creates a [CompressedArtworkResult].
  const CompressedArtworkResult({
    required this.bytes,
    required this.extension,
    required this.wasCompressed,
  });

  /// Output image bytes ready to persist to disk.
  final Uint8List bytes;

  /// Canonical lowercase file extension (for example `'.png'` or `'.jpg'`).
  final String extension;

  /// Whether the image was resized/re-encoded to fit within bounds.
  final bool wasCompressed;
}

/// Downscales oversized artwork images to bound disk storage and decode memory.
abstract final class ArtworkCompressor {
  /// Maximum width or height in pixels retained for persisted custom artwork.
  static const int defaultMaxDimension = 512;

  /// Compresses [bytes] so neither width nor height exceeds [maxDimension].
  ///
  /// Returns original [bytes] unchanged when dimensions already fit within
  /// [maxDimension] or when platform image decoding is unavailable.
  static Future<CompressedArtworkResult> compressImageBytes(
    Uint8List bytes, {
    String originalExtension = '.jpg',
    int maxDimension = defaultMaxDimension,
  }) async {
    final normalizedExt = PathUtils.extension('image$originalExtension');
    final safeExt = normalizedExt.isEmpty ? '.jpg' : normalizedExt;
    if (bytes.isEmpty || maxDimension <= 0) {
      return CompressedArtworkResult(
        bytes: bytes,
        extension: safeExt,
        wasCompressed: false,
      );
    }

    ui.Codec? probeCodec;
    ui.FrameInfo? probeFrame;
    ui.Codec? resizedCodec;
    ui.FrameInfo? resizedFrame;

    try {
      probeCodec = await ui.instantiateImageCodec(bytes);
      probeFrame = await probeCodec.getNextFrame();
      final srcWidth = probeFrame.image.width;
      final srcHeight = probeFrame.image.height;

      if (srcWidth <= maxDimension && srcHeight <= maxDimension) {
        return CompressedArtworkResult(
          bytes: bytes,
          extension: safeExt,
          wasCompressed: false,
        );
      }

      final isLandscape = srcWidth >= srcHeight;
      resizedCodec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: isLandscape ? maxDimension : null,
        targetHeight: isLandscape ? null : maxDimension,
      );
      resizedFrame = await resizedCodec.getNextFrame();
      final encoded = await resizedFrame.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (encoded == null) {
        return CompressedArtworkResult(
          bytes: bytes,
          extension: safeExt,
          wasCompressed: false,
        );
      }

      return CompressedArtworkResult(
        bytes: encoded.buffer.asUint8List(),
        extension: '.png',
        wasCompressed: true,
      );
    } catch (_) {
      return CompressedArtworkResult(
        bytes: bytes,
        extension: safeExt,
        wasCompressed: false,
      );
    } finally {
      probeFrame?.image.dispose();
      probeCodec?.dispose();
      resizedFrame?.image.dispose();
      resizedCodec?.dispose();
    }
  }
}
