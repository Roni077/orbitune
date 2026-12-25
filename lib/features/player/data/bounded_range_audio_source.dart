// ignore_for_file: experimental_member_use

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';
import 'package:orbitune/core/logging/app_logger.dart';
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
    this.maxRetries = maxShortReadRetries,
    this.chunkTimeout = defaultChunkTimeout,
    this.onRefreshStream,
    HttpClient Function()? httpClientFactory,
    this._logger,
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

  /// Maximum retries for short HTTP `206` reads or zero-byte stalls.
  static const int maxShortReadRetries = 2;

  /// Default timeout for opening an upstream HTTP `Range` chunk.
  static const Duration defaultChunkTimeout = Duration(seconds: 12);

  Uri _uri;
  Map<String, String>? _headers;
  int? _totalLength;
  String _mimeType;
  String? _clientName;

  /// Maximum bytes requested per upstream HTTP `Range` request.
  final int chunkSizeBytes;

  /// Maximum number of retry attempts on short HTTP `206` reads or stalls.
  final int maxRetries;

  /// Timeout applied when opening an upstream HTTP `Range` chunk.
  final Duration chunkTimeout;

  /// Optional callback invoked once per failure to obtain a fresh stream URI
  /// (e.g., WebView-attested BotGuard stream) and continue mid-stream.
  final StreamRefreshCallback? onRefreshStream;

  final HttpClient Function() _httpClientFactory;
  final AppLogger? _logger;
  final Set<String> _failedRefreshClients = <String>{};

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

    _logger?.debug(
      'BoundedRange',
      'request(start=$start, end=$end) effectiveStart=$effectiveStart '
          'totalBefore=$totalBefore client=${_clientName ?? "<none>"} '
          'mime=$_mimeType url=${AppLogger.sanitizeUrlForLog(_uri)}',
    );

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
    } catch (error, stack) {
      _logger?.warning(
        'BoundedRange',
        'Initial chunk open failed for bytes=$effectiveStart-'
            '${initialEndExclusive - 1} client=${_clientName ?? "<none>"}: $error',
        error: error,
        stackTrace: stack,
      );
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
    var emittedTotal = 0;
    void closeClient({bool force = false}) {
      if (!clientClosed) {
        clientClosed = true;
        httpClient.close(force: force);
      }
    }

    controller.onCancel = () {
      cancelled = true;
      _logger?.debug(
        'BoundedRange',
        'Stream cancelled at emittedTotal=$emittedTotal '
            'from start=$effectiveStart client=${_clientName ?? "<none>"}',
      );
      closeClient(force: true);
    };

    unawaited(() async {
      try {
        var cursor = effectiveStart;
        var currentChunk = firstChunk;
        var shortReadRetries = 0;
        var zeroByteStalls = 0;
        var transientReadRetries = 0;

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
          Object? readError;
          StackTrace? readStack;

          try {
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
          } on SocketException catch (error, stack) {
            readError = error;
            readStack = stack;
          } on TimeoutException catch (error, stack) {
            readError = error;
            readStack = stack;
          } on HttpException catch (error, stack) {
            readError = error;
            readStack = stack;
          }

          cursor += chunkEmitted;
          emittedTotal = cursor - effectiveStart;
          if (cancelled) {
            break;
          }
          if (readError != null) {
            if (!currentChunk.isCompleteFile &&
                transientReadRetries < maxRetries &&
                (resolvedTotal == null || cursor < finalEndExclusive)) {
              transientReadRetries++;
              final retryEndExclusive = _clampChunkEnd(
                cursor,
                requestedEndExclusive: end,
                totalLength: _totalLength,
              );
              _logger?.warning(
                'BoundedRange',
                'Stream read ${readError.runtimeType} at cursor=$cursor '
                    'retrying $transientReadRetries/$maxRetries '
                    'client=${_clientName ?? "<none>"}: $readError',
              );
              currentChunk = await _openChunkWithRefresh(
                httpClient,
                cursor,
                retryEndExclusive - 1,
              );
              continue;
            }
            Error.throwWithStackTrace(readError, readStack!);
          }
          if (chunkEmitted == 0) {
            zeroByteStalls++;
            if (!currentChunk.isCompleteFile &&
                zeroByteStalls <= maxRetries &&
                (resolvedTotal == null || cursor < finalEndExclusive)) {
              final retryEndExclusive = _clampChunkEnd(
                cursor,
                requestedEndExclusive: end,
                totalLength: _totalLength,
              );
              _logger?.warning(
                'BoundedRange',
                'Zero-byte chunk stall at cursor=$cursor '
                    'requestedSpan=$requestedSpan '
                    'retrying $zeroByteStalls/$maxRetries '
                    'client=${_clientName ?? "<none>"}',
              );
              currentChunk = await _openChunkWithRefresh(
                httpClient,
                cursor,
                retryEndExclusive - 1,
              );
              continue;
            }
            _logger?.warning(
              'BoundedRange',
              'Zero-byte chunk stall persisted at cursor=$cursor '
                  'requestedSpan=$requestedSpan attempts=$zeroByteStalls '
                  'client=${_clientName ?? "<none>"}',
            );
            throw HttpException(
              'Zero-byte chunk stall at byte $cursor after '
              '$zeroByteStalls attempts',
              uri: _uri,
            );
          }
          if (resolvedTotal != null && cursor >= finalEndExclusive) {
            _logger?.debug(
              'BoundedRange',
              'Stream completed cursor=$cursor expected=$finalEndExclusive '
                  'emittedTotal=$emittedTotal',
            );
            break;
          }
          if (end != null && cursor >= end) {
            _logger?.debug(
              'BoundedRange',
              'Stream reached requested end=$end cursor=$cursor '
                  'emittedTotal=$emittedTotal',
            );
            break;
          }
          if (!currentChunk.isCompleteFile && chunkEmitted < requestedSpan) {
            shortReadRetries++;
            if (shortReadRetries <= maxRetries) {
              final retryEndExclusive = _clampChunkEnd(
                cursor,
                requestedEndExclusive: end,
                totalLength: _totalLength,
              );
              _logger?.warning(
                'BoundedRange',
                'Short HTTP 206 read at cursor=$cursor '
                    'chunkEmitted=$chunkEmitted requestedSpan=$requestedSpan '
                    'retrying $shortReadRetries/$maxRetries '
                    'client=${_clientName ?? "<none>"} mime=$_mimeType',
              );
              currentChunk = await _openChunkWithRefresh(
                httpClient,
                cursor,
                retryEndExclusive - 1,
              );
              continue;
            }
            _logger?.warning(
              'BoundedRange',
              'Short HTTP 206 read persisted at cursor=$cursor '
                  'chunkEmitted=$chunkEmitted requestedSpan=$requestedSpan '
                  'attempts=$shortReadRetries '
                  'client=${_clientName ?? "<none>"} mime=$_mimeType',
            );
            throw HttpException(
              'Short HTTP 206 read at byte $cursor '
              '($chunkEmitted/$requestedSpan bytes after $shortReadRetries retries)',
              uri: _uri,
            );
          }
          if (currentChunk.isCompleteFile) {
            _logger?.debug(
              'BoundedRange',
              'Complete HTTP 200 stream finished cursor=$cursor '
                  'emittedTotal=$emittedTotal',
            );
            break;
          }

          shortReadRetries = 0;
          zeroByteStalls = 0;
          transientReadRetries = 0;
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
        _logger?.warning(
          'BoundedRange',
          'Stream loop error emittedTotal=$emittedTotal '
              'client=${_clientName ?? "<none>"}: $error',
          error: error,
          stackTrace: stack,
        );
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
    Object? lastError;
    StackTrace? lastStack;

    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await _openSingleChunk(httpClient, startInclusive, endInclusive);
      } on HttpException catch (error, stack) {
        lastError = error;
        lastStack = stack;
        break;
      } on SocketException catch (error, stack) {
        lastError = error;
        lastStack = stack;
        if (attempt < maxRetries) {
          _logger?.warning(
            'BoundedRange',
            'SocketException at bytes=$startInclusive-$endInclusive '
                'retrying same URI ${attempt + 1}/$maxRetries '
                'client=${_clientName ?? "<none>"}: $error',
          );
          continue;
        }
      } on TimeoutException catch (error, stack) {
        lastError = error;
        lastStack = stack;
        if (attempt < maxRetries) {
          _logger?.warning(
            'BoundedRange',
            'TimeoutException at bytes=$startInclusive-$endInclusive '
                'retrying same URI ${attempt + 1}/$maxRetries '
                'client=${_clientName ?? "<none>"}: $error',
          );
          continue;
        }
      }
    }

    final refresh = onRefreshStream;
    if (refresh == null) {
      Error.throwWithStackTrace(lastError!, lastStack!);
    }
    final failedClient = _clientName;
    if (failedClient != null && failedClient.isNotEmpty) {
      _failedRefreshClients.add(failedClient);
    }
    _logger?.warning(
      'BoundedRange',
      'Chunk error (${lastError.runtimeType}) at '
          'bytes=$startInclusive-$endInclusive '
          'failedClient=${failedClient ?? "<none>"}; invoking onRefreshStream: '
          '$lastError',
    );
    final refreshed = await refresh(failedClientName: failedClient);
    if (refreshed == null) {
      _logger?.warning(
        'BoundedRange',
        'onRefreshStream returned null for bytes=$startInclusive-$endInclusive '
            'failedClient=${failedClient ?? "<none>"}.',
      );
      Error.throwWithStackTrace(lastError!, lastStack!);
    }
    final refreshedClient = refreshed.clientName;
    if (refreshedClient != null &&
        refreshedClient.isNotEmpty &&
        _failedRefreshClients.contains(refreshedClient)) {
      _logger?.warning(
        'BoundedRange',
        'Refusing already-failed client=$refreshedClient returned by '
            'onRefreshStream at bytes=$startInclusive-$endInclusive '
            '(failedClients=${_failedRefreshClients.toList()}).',
      );
      Error.throwWithStackTrace(lastError!, lastStack!);
    }
    final activeMime = _normalizeMimeType(_mimeType);
    final refreshedMime = _normalizeMimeType(refreshed.mimeType);
    if (startInclusive > 0) {
      final mimeMismatch =
          refreshedMime != null &&
          activeMime != null &&
          refreshedMime != activeMime;
      final lengthMismatch =
          refreshed.contentLength != null &&
          refreshed.contentLength! > 0 &&
          _totalLength != null &&
          _totalLength! > 0 &&
          refreshed.contentLength != _totalLength;
      if (mimeMismatch || lengthMismatch) {
        _logger?.warning(
          'BoundedRange',
          'Refusing incompatible mid-stream refresh at '
              'bytes=$startInclusive-$endInclusive: '
              'prevMime=$_mimeType newMime=${refreshed.mimeType ?? "<none>"} '
              'prevLen=$_totalLength '
              'newLen=${refreshed.contentLength ?? "<none>"} '
              'newClient=${refreshed.clientName ?? "<none>"}',
        );
        Error.throwWithStackTrace(lastError!, lastStack!);
      }
    }

    final prevUri = _uri;
    final prevHeaders = _headers;
    final prevClientName = _clientName;
    final prevTotalLength = _totalLength;
    final prevMimeType = _mimeType;

    void restorePrevious() {
      _uri = prevUri;
      _headers = prevHeaders;
      _clientName = prevClientName;
      _totalLength = prevTotalLength;
      _mimeType = prevMimeType;
    }

    _logger?.info(
      'BoundedRange',
      'onRefreshStream succeeded at bytes=$startInclusive-$endInclusive '
          'prevClient=${_clientName ?? "<none>"} '
          'newClient=${refreshed.clientName ?? "<none>"} '
          'prevMime=$_mimeType newMime=${refreshed.mimeType ?? "<none>"} '
          'prevLen=$_totalLength newLen=${refreshed.contentLength ?? "<none>"} '
          'url=${AppLogger.sanitizeUrlForLog(refreshed.uri)}',
    );
    _uri = refreshed.uri;
    _headers = refreshed.headers ?? _headers;
    _clientName = refreshed.clientName ?? _clientName;
    if (refreshed.contentLength != null && refreshed.contentLength! > 0) {
      _totalLength = refreshed.contentLength;
    }
    if (refreshed.mimeType != null && refreshed.mimeType!.isNotEmpty) {
      _mimeType = refreshed.mimeType!;
    }

    late final _OpenedChunk opened;
    try {
      opened = await _openSingleChunk(httpClient, startInclusive, endInclusive);
    } catch (_) {
      restorePrevious();
      rethrow;
    }

    if (startInclusive > 0) {
      final openedMime = _normalizeMimeType(opened.contentType);
      final responseMimeMismatch =
          openedMime != null && activeMime != null && openedMime != activeMime;
      final responseLengthMismatch =
          opened.totalLength != null &&
          opened.totalLength! > 0 &&
          prevTotalLength != null &&
          prevTotalLength > 0 &&
          opened.totalLength != prevTotalLength;
      if (responseMimeMismatch || responseLengthMismatch) {
        await opened.response.drain<void>();
        restorePrevious();
        _logger?.warning(
          'BoundedRange',
          'Refusing incompatible refreshed chunk response at '
              'bytes=$startInclusive-$endInclusive: '
              'prevMime=$prevMimeType '
              'responseMime=${opened.contentType ?? "<none>"} '
              'prevLen=$prevTotalLength '
              'responseLen=${opened.totalLength ?? "<none>"}',
        );
        throw HttpException(
          'Refreshed stream container/length mismatch at byte $startInclusive',
          uri: refreshed.uri,
        );
      }
    }
    return opened;
  }

  Future<_OpenedChunk> _openSingleChunk(
    HttpClient httpClient,
    int startInclusive,
    int endInclusive,
  ) async {
    final stopwatch = Stopwatch()..start();
    final request = await httpClient.getUrl(_uri).timeout(chunkTimeout);
    _headers?.forEach((String key, String value) {
      if (key.toLowerCase() == 'range') return;
      request.headers.set(key, value);
    });
    request.headers.set(
      HttpHeaders.rangeHeader,
      'bytes=$startInclusive-$endInclusive',
    );
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');

    final response = await request.close().timeout(chunkTimeout);
    stopwatch.stop();
    final contentRange = response.headers.value(HttpHeaders.contentRangeHeader);
    final rawMime = response.headers.contentType?.mimeType;
    final declaredLength = response.contentLength >= 0
        ? response.contentLength
        : null;

    if (response.statusCode != HttpStatus.ok &&
        response.statusCode != HttpStatus.partialContent) {
      _logger?.warning(
        'BoundedRange',
        'Chunk HTTP ${response.statusCode} range=$startInclusive-$endInclusive '
            'contentRange=${contentRange ?? "<none>"} '
            'contentType=${rawMime ?? "<none>"} '
            'elapsedMs=${stopwatch.elapsedMilliseconds} '
            'url=${AppLogger.sanitizeUrlForLog(_uri)}',
      );
      await response.drain<void>();
      throw HttpException(
        'HTTP ${response.statusCode} while streaming audio range '
        '$startInclusive-$endInclusive',
        uri: _uri,
      );
    }

    _logger?.debug(
      'BoundedRange',
      'Chunk HTTP ${response.statusCode} range=$startInclusive-$endInclusive '
          'contentRange=${contentRange ?? "<none>"} '
          'contentType=${rawMime ?? "<none>"} '
          'contentLength=${declaredLength ?? -1} '
          'elapsedMs=${stopwatch.elapsedMilliseconds} '
          'client=${_clientName ?? "<none>"}',
    );

    final parsedTotal = _parseTotalFromContentRange(contentRange);
    return _OpenedChunk(
      response: response,
      requestedEndInclusive: endInclusive,
      totalLength: parsedTotal,
      contentLength: declaredLength,
      contentType: rawMime,
      isCompleteFile: response.statusCode == HttpStatus.ok,
    );
  }

  static String? _normalizeMimeType(String? raw) {
    if (raw == null) {
      return null;
    }
    final clean = raw.split(';').first.trim().toLowerCase();
    return clean.isEmpty ? null : clean;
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
