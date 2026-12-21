// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';

/// Callback resolving a refreshed stream target when an active chunk returns
/// HTTP `403`/`410` (for example, mid-track expiry or 1 MB PO-token enforcement).
typedef StreamRefreshCallback =
    Future<ResolvedTrackSource?> Function({String? failedClientName});

/// Progressive [StreamAudioSource] fetching remote audio in bounded HTTP
/// `Range: bytes=start-end` chunks (e.g. `<= 512 KB`) over a reused
/// [HttpClient] per request and streaming chunk bytes immediately as they
/// arrive from the socket.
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

    final httpClient = _httpClientFactory();
    _OpenedChunk firstChunk;
    try {
      firstChunk = await _openChunkWithRefresh(
        httpClient,
        effectiveStart,
        initialEndExclusive - 1,
      );
    } catch (_) {
      httpClient.close(force: true);
      rethrow;
    }

    final resolvedTotal =
        firstChunk.totalLength ??
        _totalLength ??
        (firstChunk.isCompleteFile && firstChunk.contentLength != null
            ? firstChunk.contentLength
            : null);
    if (resolvedTotal != null && resolvedTotal > 0) {
      _totalLength = resolvedTotal;
    }
    if (firstChunk.contentType != null && firstChunk.contentType!.isNotEmpty) {
      _mimeType = firstChunk.contentType!;
    }

    final finalEndExclusive = _resolveFinalEnd(
      requestedEndExclusive: end,
      resolvedTotal: resolvedTotal,
      fallbackEnd:
          effectiveStart + (firstChunk.contentLength ?? chunkSizeBytes),
    );
    final responseContentLength = resolvedTotal != null || end != null
        ? math.max(0, finalEndExclusive - effectiveStart)
        : null;

    final controller = StreamController<List<int>>();
    var cancelled = false;
    var clientClosed = false;
    void closeClient({bool force = false}) {
      if (!clientClosed) {
        clientClosed = true;
        httpClient.close(force: force);
      }
    }

    controller.onCancel = () {
      cancelled = true;
      closeClient(force: true);
    };

    unawaited(() async {
      try {
        var cursor = effectiveStart;
        var currentChunk = firstChunk;

        while (!cancelled) {
          final chunkStart = cursor;
          final remaining = responseContentLength != null
              ? math.max(0, finalEndExclusive - cursor)
              : null;
          if (remaining != null && remaining <= 0) {
            await currentChunk.response.drain<void>();
            break;
          }

          final requestedSpan =
              (currentChunk.requestedEndInclusive - chunkStart) + 1;
          var chunkEmitted = 0;

          await for (final packet in currentChunk.response) {
            if (cancelled) {
              break;
            }
            if (packet.isEmpty) {
              continue;
            }
            if (remaining != null) {
              final left = remaining - chunkEmitted;
              if (left <= 0) {
                break;
              }
              final slice = packet.length <= left
                  ? packet
                  : packet.sublist(0, left);
              controller.add(slice);
              chunkEmitted += slice.length;
              if (chunkEmitted >= remaining) {
                break;
              }
            } else {
              controller.add(packet);
              chunkEmitted += packet.length;
            }
          }

          cursor += chunkEmitted;
          if (cancelled || chunkEmitted == 0) {
            break;
          }
          if (resolvedTotal != null && cursor >= finalEndExclusive) {
            break;
          }
          if (end != null && cursor >= end) {
            break;
          }
          if (!currentChunk.isCompleteFile && chunkEmitted < requestedSpan) {
            break;
          }
          if (currentChunk.isCompleteFile) {
            break;
          }

          final nextEndExclusive = _clampChunkEnd(
            cursor,
            requestedEndExclusive: end,
            totalLength: _totalLength,
          );
          if (nextEndExclusive <= cursor) {
            break;
          }
          currentChunk = await _openChunkWithRefresh(
            httpClient,
            cursor,
            nextEndExclusive - 1,
          );
        }
      } catch (error, stack) {
        if (!cancelled && !controller.isClosed) {
          controller.addError(error, stack);
        }
      } finally {
        closeClient(force: false);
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

  Future<_OpenedChunk> _openChunkWithRefresh(
    HttpClient httpClient,
    int startInclusive,
    int endInclusive,
  ) async {
    try {
      return await _openSingleChunk(httpClient, startInclusive, endInclusive);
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
      return _openSingleChunk(httpClient, startInclusive, endInclusive);
    }
  }

  Future<_OpenedChunk> _openSingleChunk(
    HttpClient httpClient,
    int startInclusive,
    int endInclusive,
  ) async {
    final request = await httpClient.getUrl(_uri);
    _headers?.forEach((String key, String value) {
      if (key.toLowerCase() == 'range') return;
      request.headers.set(key, value);
    });
    request.headers.set(
      HttpHeaders.rangeHeader,
      'bytes=$startInclusive-$endInclusive',
    );
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');

    final response = await request.close().timeout(const Duration(seconds: 12));
    if (response.statusCode != HttpStatus.ok &&
        response.statusCode != HttpStatus.partialContent) {
      await response.drain<void>();
      throw HttpException(
        'HTTP ${response.statusCode} while streaming audio range '
        '$startInclusive-$endInclusive',
        uri: _uri,
      );
    }

    final contentRange = response.headers.value(HttpHeaders.contentRangeHeader);
    final parsedTotal = _parseTotalFromContentRange(contentRange);
    final declaredLength = response.contentLength >= 0
        ? response.contentLength
        : null;
    final rawMime = response.headers.contentType?.mimeType;
    return _OpenedChunk(
      response: response,
      requestedEndInclusive: endInclusive,
      totalLength: parsedTotal,
      contentLength: declaredLength,
      contentType: rawMime,
      isCompleteFile: response.statusCode == HttpStatus.ok,
    );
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

final class _OpenedChunk {
  const _OpenedChunk({
    required this.response,
    required this.requestedEndInclusive,
    required this.totalLength,
    required this.contentLength,
    required this.contentType,
    required this.isCompleteFile,
  });

  final HttpClientResponse response;
  final int requestedEndInclusive;
  final int? totalLength;
  final int? contentLength;
  final String? contentType;
  final bool isCompleteFile;
}
