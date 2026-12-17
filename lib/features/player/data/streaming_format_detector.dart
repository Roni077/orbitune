import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/player/domain/track.dart';

/// Detects supported streaming protocols and audio codecs (`HTTP`, `HTTPS`,
/// `HLS`, `M3U8`, `MP3`, `AAC`, `FLAC`, `OGG`, `WAV`).
abstract final class StreamingFormatDetector {
  /// Returns `true` when [scheme] is `http` or `https`.
  static bool isSupportedRemoteScheme(String scheme) {
    final normalized = scheme.trim().toLowerCase();
    return normalized == 'http' || normalized == 'https';
  }

  /// Detects [AudioCodec] from a [Uri]'s path extension, query parameters, or
  /// optional [mimeType].
  static AudioCodec detectFromUri(
    Uri uri, {
    String? mimeType,
    AudioCodec fallback = AudioCodec.unknown,
  }) {
    final fromMime = detectFromMimeType(mimeType);
    if (fromMime != AudioCodec.unknown) {
      return fromMime;
    }

    final fromPath = detectFromPath(uri.path, fallback: AudioCodec.unknown);
    if (fromPath != AudioCodec.unknown) {
      return fromPath;
    }

    final mimeParam = uri.queryParameters['mime'] ?? uri.queryParameters['ext'];
    if (mimeParam != null) {
      final fromParam = detectFromMimeType(mimeParam);
      if (fromParam != AudioCodec.unknown) {
        return fromParam;
      }
      final fromDotParam = detectFromPath(
        'track.$mimeParam',
        fallback: AudioCodec.unknown,
      );
      if (fromDotParam != AudioCodec.unknown) {
        return fromDotParam;
      }
    }

    return fallback;
  }

  /// Detects [AudioCodec] from a file system path using `package:path`.
  static AudioCodec detectFromPath(
    String path, {
    AudioCodec fallback = AudioCodec.unknown,
  }) {
    final ext = PathUtils.extension(path);
    return switch (ext) {
      '.mp3' => AudioCodec.mp3,
      '.aac' || '.m4a' || '.mp4' => AudioCodec.aac,
      '.flac' => AudioCodec.flac,
      '.ogg' || '.oga' || '.opus' => AudioCodec.ogg,
      '.wav' || '.wave' => AudioCodec.wav,
      '.m3u8' => AudioCodec.m3u8,
      _ => fallback,
    };
  }

  /// Detects [AudioCodec] from an HTTP `Content-Type` / MIME string.
  static AudioCodec detectFromMimeType(String? mimeType) {
    if (mimeType == null || mimeType.trim().isEmpty) {
      return AudioCodec.unknown;
    }
    final normalized = mimeType.toLowerCase();
    if (normalized.contains('mpegurl') || normalized.contains('m3u8')) {
      return AudioCodec.m3u8;
    }
    if (normalized.contains('hls')) {
      return AudioCodec.hls;
    }
    if (normalized.contains('mpeg') || normalized.contains('mp3')) {
      return AudioCodec.mp3;
    }
    if (normalized.contains('aac') ||
        normalized.contains('mp4') ||
        normalized.contains('m4a')) {
      return AudioCodec.aac;
    }
    if (normalized.contains('flac')) {
      return AudioCodec.flac;
    }
    if (normalized.contains('ogg') || normalized.contains('opus')) {
      return AudioCodec.ogg;
    }
    if (normalized.contains('wav') || normalized.contains('wave')) {
      return AudioCodec.wav;
    }
    return AudioCodec.unknown;
  }
}
