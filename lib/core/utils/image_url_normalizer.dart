import 'package:orbitune/features/settings/domain/app_settings.dart';

/// Normalizes and scales artwork URLs according to the user's selected
/// [ThumbnailQualityPreference] and target display dimension.
abstract final class ImageUrlNormalizer {
  static final RegExp _googleUserContentSize = RegExp(
    r'=(?:w\d+-h\d+|s\d+)(?:-[a-zA-Z0-9-]+)*(?=$|\?)',
  );

  static final RegExp _ytImgSizeSegment = RegExp(
    r'/(?:default|mqdefault|hqdefault|sddefault|maxresdefault)\.(jpg|webp)$',
    caseSensitive: false,
  );

  /// Target pixel edge length for [quality], bounded for the requested display
  /// [logicalSize].
  static int targetPixelsFor(
    ThumbnailQualityPreference quality, {
    double logicalSize = 132,
  }) {
    final baseMax = switch (quality) {
      ThumbnailQualityPreference.low => 180,
      ThumbnailQualityPreference.medium => 360,
      ThumbnailQualityPreference.high => 720,
    };
    final desired = switch (quality) {
      ThumbnailQualityPreference.low => (logicalSize * 1.0).round(),
      ThumbnailQualityPreference.medium => (logicalSize * 1.5).round(),
      ThumbnailQualityPreference.high => (logicalSize * 2.5).round(),
    };
    return desired.clamp(96, baseMax);
  }

  /// Resolves [rawUrl] to a normalized HTTPS URL scaled for [quality].
  static String? resolve(
    String? rawUrl, {
    required ThumbnailQualityPreference quality,
    double logicalSize = 132,
  }) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final normalized = trimmed.startsWith('//') ? 'https:$trimmed' : trimmed;
    final uri = Uri.tryParse(normalized);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return normalized;
    }

    final host = uri.host.toLowerCase();
    final px = targetPixelsFor(quality, logicalSize: logicalSize);

    if (host.contains('googleusercontent.com') || host.contains('ggpht.com')) {
      final path = uri.path;
      final newPath = _googleUserContentSize.hasMatch(path)
          ? path.replaceFirst(_googleUserContentSize, '=w$px-h$px-l90-rj')
          : '$path=w$px-h$px-l90-rj';
      return uri.replace(scheme: 'https', path: newPath).toString();
    }

    if (host.contains('ytimg.com')) {
      final replacement = switch (quality) {
        ThumbnailQualityPreference.low => '/mqdefault.',
        ThumbnailQualityPreference.medium => '/hqdefault.',
        ThumbnailQualityPreference.high =>
          logicalSize >= 180 ? '/sddefault.' : '/hqdefault.',
      };
      final path = uri.path.replaceFirstMapped(
        _ytImgSizeSegment,
        (Match m) => '$replacement${m.group(1)!.toLowerCase()}',
      );
      return uri.replace(scheme: 'https', path: path).toString();
    }

    return normalized;
  }
}
