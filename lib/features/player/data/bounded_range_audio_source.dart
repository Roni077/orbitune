// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:just_audio/just_audio.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';

/// Callback resolving a refreshed stream target when an active chunk returns
/// HTTP `403`/`410` (for example, mid-track expiry or 1 MB PO-token enforcement).
typedef StreamRefreshCallback =
    Future<ResolvedTrackSource?> Function({String? failedClientName});

/// Progressive [StreamAudioSource] fetching remote audio in bounded HTTP
/// `Range: bytes=start-end` chunks (e.g. `<= 512 KB`) instead of plain `GET`
/// or open-ended `Range: bytes=0-` requests that `googlevideo.com` rejects
/// with HTTP `403`.
/// Chunked progressive [StreamAudioSource] implementation.
class BoundedRangeAudioSource extends StreamAudioSource {
  /// Creates a [BoundedRangeAudioSource].
  BoundedRangeAudioSource({
    required this._uri,
    this._headers,
    int? contentLength,
    String? mimeType,
    this._clientName,
    this.chunkSizeBytes = defaultChunkSizeBytes,
    this.onRefreshStream,
    HttpClient Function()? httpClientFactory,
    super.tag,
  }) : _totalLength = (contentLength != null && contentLength > 0)
           ? contentLength
           : null,
       _mimeType = (mimeType != null && mimeType.trim().isNotEmpty)
           ? mimeType.trim()
           : 'audio/mp4',
       _httpClientFactory = httpClientFactory ?? _defaultHttpClient;

  /// Default bounded byte-range chunk size (`512 KB`).
  static const int defaultChunkSizeBytes = 512 * 1024;

  Uri _uri;
  Map<String, String>? _headers;
  int? _totalLength;
  String _mimeType;
  String? _clientName;

  /// Maximum bytes requested per upstream HTTP `Range` request.
  final int chunkSizeBytes;

  /// Optional callback invoked once per failure to obtain a fresh stream URI
  /// (e.g., WebView-attested BotGuard stream) and continue mid-stream.
  final StreamRefreshCallback? onRefreshStream;

  final HttpClient Function() _httpClientFactory;

  static HttpClient _defaultHttpClient() => HttpClient()
    ..connectionTimeout = const Duration(seconds: 8)
    ..idleTimeout = const Duration(seconds: 15)
    ..autoUncompress = false;

  /// Current active upstream stream URI.
  Uri get activeUri => _uri;

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    final effectiveStart = math.max(0, start ?? 0);
    final totalBefore = _totalLength;

    if (totalBefore != null && effectiveStart >= totalBefore) {
      return StreamAudioResponse(
        rangeRequestsSupported: true,
        sourceLength: totalBefore,
        contentLength: 0,
        offset: start != null ? effectiveStart : null,
        contentType: _mimeType,
        stream: const Stream<List<int>>.empty(),
      );
    }

    final initialEndExclusive = _clampChunkEnd(
      effectiveStart,
      requestedEndExclusive: end,
      totalLength: totalBefore,
    );

    final firstChunk = await _fetchChunkWithRefresh(
      effectiveStart,
      initialEndExclusive - 1,
    );

    final resolvedTotal =
        firstChunk.totalLength ??
        _totalLength ??
        (firstChunk.isCompleteFile ? firstChunk.bytes.length : null);
    if (resolvedTotal != null && resolvedTotal > 0) {
      _totalLength = resolvedTotal;
    }
    if (firstChunk.contentType != null && firstChunk.contentType!.isNotEmpty) {
      _mimeType = firstChunk.contentType!;
    }

    final finalEndExclusive = _resolveFinalEnd(
      requestedEndExclusive: end,
      resolvedTotal: resolvedTotal,
      fallbackEnd: effectiveStart + firstChunk.bytes.length,
    );
    final responseContentLength = math.max(
      0,
      finalEndExclusive - effectiveStart,
    );

    final controller = StreamController<List<int>>();
    var cancelled = false;
    controller.onCancel = () {
      cancelled = true;
    };

    unawaited(() async {
      try {
        if (firstChunk.bytes.isNotEmpty && !cancelled) {
          final sliceEnd = math.min(
            firstChunk.bytes.length,
            responseContentLength,
          );
          if (sliceEnd > 0) {
            controller.add(
              sliceEnd == firstChunk.bytes.length
                  ? firstChunk.bytes
                  : firstChunk.bytes.sublist(0, sliceEnd),
            );
          }
        }

        var cursor = effectiveStart + firstChunk.bytes.length;
        while (!cancelled && cursor < finalEndExclusive) {
          final nextEndExclusive = math.min(
            cursor + chunkSizeBytes,
            finalEndExclusive,
          );
          final chunk = await _fetchChunkWithRefresh(
            cursor,
            nextEndExclusive - 1,
          );
          if (cancelled || chunk.bytes.isEmpty) {
            break;
          }
          final remaining = finalEndExclusive - cursor;
          final emitLen = math.min(chunk.bytes.length, remaining);
          controller.add(
            emitLen == chunk.bytes.length
                ? chunk.bytes
                : chunk.bytes.sublist(0, emitLen),
          );
          cursor += emitLen;
          if (chunk.bytes.length < (nextEndExclusive - cursor + emitLen)) {
            break;
          }
        }
      } catch (error, stack) {
        if (!cancelled && !controller.isClosed) {
          controller.addError(error, stack);
        }
      } finally {
        if (!controller.isClosed) {
          await controller.close();
        }
      }
    }());

    return StreamAudioResponse(
      rangeRequestsSupported: true,
      sourceLength: resolvedTotal,
      contentLength: responseContentLength,
      offset: start != null ? effectiveStart : null,
      contentType: _mimeType,
      stream: controller.stream,
    );
  }

  int _clampChunkEnd(
    int start, {
    int? requestedEndExclusive,
    int? totalLength,
  }) {
    var targetEnd = start + chunkSizeBytes;
    if (requestedEndExclusive != null && requestedEndExclusive < targetEnd) {
      targetEnd = requestedEndExclusive;
    }
    if (totalLength != null && totalLength < targetEnd) {
      targetEnd = totalLength;
    }
    return math.max(start + 1, targetEnd);
  }

  int _resolveFinalEnd({
    int? requestedEndExclusive,
    int? resolvedTotal,
    required int fallbackEnd,
  }) {
    if (requestedEndExclusive != null && resolvedTotal != null) {
      return math.min(requestedEndExclusive, resolvedTotal);
    }
    if (requestedEndExclusive != null) {
      return requestedEndExclusive;
    }
    if (resolvedTotal != null) {
      return resolvedTotal;
    }
    return fallbackEnd;
  }

  Future<_FetchedChunk> _fetchChunkWithRefresh(
    int startInclusive,
    int endInclusive,
  ) async {
    try {
      return await _fetchSingleChunk(startInclusive, endInclusive);
    } on HttpException {
      final refresh = onRefreshStream;
      if (refresh == null) {
        rethrow;
      }
      final refreshed = await refresh(failedClientName: _clientName);
      if (refreshed == null) {
        rethrow;
      }
      _uri = refreshed.uri;
      _headers = refreshed.headers ?? _headers;
      _clientName = refreshed.clientName ?? _clientName;
      if (refreshed.contentLength != null && refreshed.contentLength! > 0) {
        _totalLength = refreshed.contentLength;
      }
      if (refreshed.mimeType != null && refreshed.mimeType!.isNotEmpty) {
        _mimeType = refreshed.mimeType!;
      }
      return _fetchSingleChunk(startInclusive, endInclusive);
    }
  }

  Future<_FetchedChunk> _fetchSingleChunk(
    int startInclusive,
    int endInclusive,
  ) async {
    final client = _httpClientFactory();
    try {
      final request = await client.getUrl(_uri);
      _headers?.forEach((String key, String value) {
        if (key.toLowerCase() == 'range') return;
        request.headers.set(key, value);
      });
      request.headers.set(
        HttpHeaders.rangeHeader,
        'bytes=$startInclusive-$endInclusive',
      );
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');

      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      if (response.statusCode != HttpStatus.ok &&
          response.statusCode != HttpStatus.partialContent) {
        await response.drain<void>();
        throw HttpException(
          'HTTP ${response.statusCode} while streaming audio range '
          '$startInclusive-$endInclusive',
          uri: _uri,
        );
      }

      final bytes = await _collectBytes(response);
      final contentRange = response.headers.value(
        HttpHeaders.contentRangeHeader,
      );
      final parsedTotal = _parseTotalFromContentRange(contentRange);
      final rawMime = response.headers.contentType?.mimeType;
      return _FetchedChunk(
        bytes: bytes,
        totalLength: parsedTotal,
        contentType: rawMime,
        isCompleteFile: response.statusCode == HttpStatus.ok,
      );
    } finally {
      client.close(force: false);
    }
  }

  static Future<List<int>> _collectBytes(HttpClientResponse response) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  static int? _parseTotalFromContentRange(String? header) {
    if (header == null || header.isEmpty) {
      return null;
    }
    final slash = header.lastIndexOf('/');
    if (slash < 0 || slash + 1 >= header.length) {
      return null;
    }
    final rawTotal = header.substring(slash + 1).trim();
    if (rawTotal == '*') {
      return null;
    }
    return int.tryParse(rawTotal);
  }
}

final class _FetchedChunk {
  const _FetchedChunk({
    required this.bytes,
    required this.totalLength,
    required this.contentType,
    required this.isCompleteFile,
  });

  final List<int> bytes;
  final int? totalLength;
  final String? contentType;
  final bool isCompleteFile;
}
