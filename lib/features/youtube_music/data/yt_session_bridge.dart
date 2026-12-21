import 'package:flutter/services.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/domain/track.dart';

/// Session metadata minted by the platform WebView bridge.
final class YouTubeSessionContext {
  /// Creates a [YouTubeSessionContext].
  const YouTubeSessionContext({this.visitorData, this.userAgent});

  /// Browser-attested YouTube `visitorData` token, when available.
  final String? visitorData;

  /// Matching Chromium `User-Agent` string from the WebView runtime.
  final String? userAgent;
}

/// Live audio stream captured via the platform WebView embed session.
final class YouTubeWebViewStream {
  /// Creates a [YouTubeWebViewStream].
  const YouTubeWebViewStream({
    required this.uri,
    required this.codec,
    this.mimeType,
    this.poToken,
    this.userAgent,
    this.contentLength,
  });

  /// Direct `googlevideo.com` audio URL with solved `n`/`sig`/`pot` parameters.
  final Uri uri;

  /// Detected [AudioCodec].
  final AudioCodec codec;

  /// MIME type reported by the stream URL.
  final String? mimeType;

  /// BotGuard `poToken` (`&pot=`) extracted from the request, if present.
  final String? poToken;

  /// Matching `User-Agent` header used by WebView when requesting the stream.
  final String? userAgent;

  /// Total media byte length (`clen`), if present.
  final int? contentLength;
}

/// Abstraction decoupling Android's headless WebView session channel from
/// unit-testable stream resolution code.
abstract interface class YouTubeSessionBridge {
  /// Resolves browser-attested `visitorData` and matching `User-Agent`.
  Future<YouTubeSessionContext?> getSessionContext();

  /// Resolves a playable audio stream for [videoId] via headless embed WebView.
  Future<YouTubeWebViewStream?> resolveEmbedStream(String videoId);
}

/// Production [YouTubeSessionBridge] backed by [AppConstants.ytSessionChannelName].
///
/// Gracefully returns `null` when running on unsupported platforms or inside
/// `flutter test` where no native Android channel is registered.
final class MethodChannelYouTubeSessionBridge implements YouTubeSessionBridge {
  /// Creates a [MethodChannelYouTubeSessionBridge].
  const MethodChannelYouTubeSessionBridge({
    this._channel = const MethodChannel(AppConstants.ytSessionChannelName),
    this._logger,
  });

  final MethodChannel _channel;
  final AppLogger? _logger;

  @override
  Future<YouTubeSessionContext?> getSessionContext() async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'getSessionContext',
      );
      if (raw == null) return null;
      final visitorData = (raw['visitorData'] as String?)?.trim();
      final userAgent = (raw['userAgent'] as String?)?.trim();
      if ((visitorData == null || visitorData.isEmpty) &&
          (userAgent == null || userAgent.isEmpty)) {
        return null;
      }
      return YouTubeSessionContext(
        visitorData: (visitorData != null && visitorData.isNotEmpty)
            ? visitorData
            : null,
        userAgent: (userAgent != null && userAgent.isNotEmpty)
            ? userAgent
            : null,
      );
    } on MissingPluginException {
      _logger?.debug(
        'YtSessionBridge',
        'getSessionContext skipped: native channel unavailable.',
      );
      return null;
    } on PlatformException catch (error, stack) {
      _logger?.warning(
        'YtSessionBridge',
        'getSessionContext PlatformException code=${error.code} '
            'message=${error.message}',
        error: error,
        stackTrace: stack,
      );
      return null;
    } catch (error, stack) {
      _logger?.warning(
        'YtSessionBridge',
        'getSessionContext failed: $error',
        error: error,
        stackTrace: stack,
      );
      return null;
    }
  }

  @override
  Future<YouTubeWebViewStream?> resolveEmbedStream(String videoId) async {
    final trimmed = videoId.trim();
    if (trimmed.isEmpty) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        'resolveEmbedStream',
        <String, Object?>{'videoId': trimmed},
      );
      if (raw == null) return null;
      final rawUri = (raw['uri'] as String?)?.trim();
      if (rawUri == null || rawUri.isEmpty) return null;
      final uri = Uri.tryParse(rawUri);
      if (uri == null ||
          !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
        return null;
      }
      final mimeType = (raw['mimeType'] as String?)?.trim();
      final codec = StreamingFormatDetector.detectFromUri(
        uri,
        mimeType: mimeType,
      );
      final poToken = (raw['poToken'] as String?)?.trim();
      final userAgent = (raw['userAgent'] as String?)?.trim();
      final contentLength = (raw['contentLength'] as num?)?.toInt();

      final stream = YouTubeWebViewStream(
        uri: uri,
        codec: codec,
        mimeType: (mimeType != null && mimeType.isNotEmpty) ? mimeType : null,
        poToken: (poToken != null && poToken.isNotEmpty) ? poToken : null,
        userAgent: (userAgent != null && userAgent.isNotEmpty)
            ? userAgent
            : null,
        contentLength: (contentLength != null && contentLength > 0)
            ? contentLength
            : null,
      );
      _logger?.debug(
        'YtSessionBridge',
        'resolveEmbedStream succeeded videoId=$trimmed '
            'codec=${stream.codec.name} '
            'mime=${stream.mimeType ?? "<none>"} '
            'hasPot=${stream.poToken != null} '
            'clen=${stream.contentLength ?? 0} '
            'hasUserAgent=${stream.userAgent != null} '
            'url=${AppLogger.sanitizeUrlForLog(stream.uri)}',
      );
      return stream;
    } on MissingPluginException {
      _logger?.debug(
        'YtSessionBridge',
        'resolveEmbedStream skipped for $trimmed: native channel unavailable.',
      );
      return null;
    } on PlatformException catch (error, stack) {
      _logger?.warning(
        'YtSessionBridge',
        'resolveEmbedStream PlatformException for $trimmed '
            'code=${error.code} message=${error.message}',
        error: error,
        stackTrace: stack,
      );
      return null;
    } catch (error, stack) {
      _logger?.warning(
        'YtSessionBridge',
        'resolveEmbedStream failed for $trimmed: $error',
        error: error,
        stackTrace: stack,
      );
      return null;
    }
  }
}
