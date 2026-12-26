import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/data/yt_session_bridge.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Custom [YoutubeHttpClient] configuring explicit TCP connect timeouts,
/// per-request read timeouts, automatic decompression, and redirect limits.
final class OrbituneYoutubeHttpClient extends YoutubeHttpClient {
  /// Creates an [OrbituneYoutubeHttpClient].
  OrbituneYoutubeHttpClient({
    Duration connectTimeout = const Duration(seconds: 6),
    this.requestTimeout = AppConstants.streamRequestTimeout,
    http.Client? httpClient,
  }) : super(
         httpClient ??
             IOClient(
               HttpClient()
                 ..connectionTimeout = connectTimeout
                 ..idleTimeout = const Duration(seconds: 15)
                 ..autoUncompress = true,
             ),
       );

  /// Maximum duration allowed per HTTP request.
  final Duration requestTimeout;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    request.followRedirects = true;
    request.maxRedirects = 5;
    return super.send(request).timeout(requestTimeout);
  }
}

/// Candidate playable audio stream returned by [YtStreamManifestClient].
final class YtAudioCandidate {
  /// Creates a [YtAudioCandidate].
  const YtAudioCandidate({
    required this.uri,
    required this.codec,
    required this.bitrateKbps,
    this.isHls = false,
    this.headers,
    this.contentLength,
    this.mimeType,
    this.itag,
    this.artist,
    this.durationMs,
  });

  /// Direct playable stream URI.
  final Uri uri;

  /// Audio container/codec format.
  final AudioCodec codec;

  /// Stream bitrate in kbps.
  final int bitrateKbps;

  /// Whether this candidate is an HLS playlist stream.
  final bool isHls;

  /// Optional HTTP headers.
  final Map<String, String>? headers;

  /// Total byte length (`clen`), when known.
  final int? contentLength;

  /// Upstream MIME type (e.g., `audio/mp4`, `audio/webm`), when known.
  final String? mimeType;

  /// Optional InnerTube format `itag`, when known.
  final int? itag;

  /// Optional author/artist label from InnerTube `videoDetails`.
  final String? artist;

  /// Optional duration in milliseconds from InnerTube `videoDetails`.
  final int? durationMs;
}

/// Mockable stream extraction client decoupling `youtube_explode_dart` from
/// retry/fallback/error-mapping logic.
abstract interface class YtStreamManifestClient {
  /// Extracts audio candidates for [videoId] using the specified [client].
  Future<List<YtAudioCandidate>> fetchAudioStreams(
    String videoId, {
    required YoutubeApiClient client,
    required bool requireWatchPage,
    bool Function()? isCancelled,
  });

  /// Fetches optional plain-text video description metadata for [videoId].
  Future<String?> fetchVideoDescription(String videoId);

  /// Releases underlying HTTP resources.
  void close();
}

typedef _DirectInnerTubeResult = ({
  List<YtAudioCandidate> candidates,
  AppFailure? terminalFailure,
});

/// Production implementation backed by direct InnerTube `/player` extraction
/// with bounded `Range` reachability verification, `visitorData` fetching,
/// unrestricted client payload flags, and `youtube_explode_dart` fallback.
final class YoutubeExplodeStreamClient implements YtStreamManifestClient {
  /// Creates a [YoutubeExplodeStreamClient].
  YoutubeExplodeStreamClient({
    YoutubeExplode? explode,
    OrbituneYoutubeHttpClient? httpClient,
    this._sessionBridge,
    this.verifyReachability = false,
    this._logger,
    this._videoMetadataFetcher,
    DateTime Function()? clock,
    this.visitorDataCooldown = const Duration(minutes: 2),
  }) : _clock = clock ?? DateTime.now {
    final resolvedHttpClient =
        httpClient ?? (explode == null ? OrbituneYoutubeHttpClient() : null);
    _directHttpClient = resolvedHttpClient;
    _explode = explode ?? YoutubeExplode(httpClient: resolvedHttpClient);
  }

  late final YoutubeExplode _explode;
  late final OrbituneYoutubeHttpClient? _directHttpClient;
  final YouTubeSessionBridge? _sessionBridge;
  final AppLogger? _logger;
  final Future<({String? artist, int? durationMs})> Function(String videoId)?
  _videoMetadataFetcher;
  final DateTime Function() _clock;

  /// Negative-cache window applied when `visitorData` lookup fails across
  /// both `sw.js_data` and the WebView session bridge.
  final Duration visitorDataCooldown;

  static const int _maxVideoMetadataCacheEntries = 200;
  static const Set<String> _tokenlessClientNames = <String>{
    'VISIONOS',
    'ANDROID',
  };
  final Map<String, ({String? artist, int? durationMs})> _videoMetadataCache =
      <String, ({String? artist, int? durationMs})>{};

  /// Whether to run a blocking pre-flight `Range: bytes=0-1023` reachability
  /// probe on direct InnerTube candidates before returning them.
  ///
  /// Defaults to `false` so playback starts immediately and
  /// `BoundedRangeAudioSource` handles any HTTP `403`/`410` transparently.
  final bool verifyReachability;
  String? _cachedVisitorData;
  DateTime? _swJsDataCooldownUntil;
  DateTime? _visitorDataCooldownUntil;
  Future<String?>? _inFlightSwJsData;
  Future<String?>? _inFlightBridgeVisitorData;

  @override
  Future<List<YtAudioCandidate>> fetchAudioStreams(
    String videoId, {
    required YoutubeApiClient client,
    required bool requireWatchPage,
    bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() == true) {
      return const <YtAudioCandidate>[];
    }
    final clientHeaders = YtStreamResolver.headersForClient(client);
    final baseClientName =
        YoutubeExplodeStreamClient._extractClientName(client) ?? 'unknown';
    Object? manifestError;
    StackTrace? manifestStack;

    if (_directHttpClient != null) {
      final directResult = await _fetchDirectInnerTubeStreams(
        videoId,
        client: client,
        clientHeaders: clientHeaders,
        isCancelled: isCancelled,
      );
      if (directResult.candidates.isNotEmpty) {
        return directResult.candidates;
      }
      if (isCancelled?.call() == true) {
        return const <YtAudioCandidate>[];
      }
      if (directResult.terminalFailure != null) {
        _logger?.debug(
          'YtStreamResolver',
          'Direct InnerTube terminal failure for $videoId '
              'client=$baseClientName; skipping youtube_explode_dart fallback '
              '(${directResult.terminalFailure!.message}).',
        );
        return const <YtAudioCandidate>[];
      }
      _logger?.debug(
        'YtStreamResolver',
        'Direct InnerTube returned 0 candidates for $videoId; '
            'falling back to youtube_explode_dart (requireWatchPage=$requireWatchPage).',
      );
    }

    var timedOut = false;
    bool effectiveCancelled() => timedOut || (isCancelled?.call() ?? false);
    if (effectiveCancelled()) {
      return const <YtAudioCandidate>[];
    }

    try {
      final manifest = await _explode.videos.streamsClient
          .getManifest(
            videoId,
            ytClients: <YoutubeApiClient>[client],
            requireWatchPage: requireWatchPage,
            audioOnly: true,
            isCancelled: effectiveCancelled,
          )
          .timeout(
            AppConstants.streamRequestTimeout,
            onTimeout: () {
              timedOut = true;
              throw TimeoutException(
                'Timed out waiting for stream manifest.',
                AppConstants.streamRequestTimeout,
              );
            },
          );

      final rawCandidates = _candidatesFromManifest(
        manifest,
        clientHeaders: clientHeaders,
      );
      final candidates = rawCandidates.isEmpty || effectiveCancelled()
          ? rawCandidates
          : await () async {
              final meta = await _lookupVideoMetadata(videoId);
              if (meta.artist == null && meta.durationMs == null) {
                return rawCandidates;
              }
              return _candidatesFromManifest(
                manifest,
                clientHeaders: clientHeaders,
                artist: meta.artist,
                durationMs: meta.durationMs,
              );
            }();
      _logger?.debug(
        'YtStreamResolver',
        'Manifest extracted for $videoId: '
            'audioOnly=${manifest.audioOnly.length} '
            'hls=${manifest.hls.length} '
            'muxed=${manifest.muxed.length} '
            'candidates=${candidates.length}',
      );
      if (candidates.isNotEmpty) {
        return candidates;
      }
    } catch (error, stack) {
      _logger?.warning(
        'YtStreamResolver',
        'youtube_explode_dart manifest failed for $videoId: $error '
            '(topFrame=${_compactStackFrame(stack)})',
        error: error,
      );
      manifestError = error;
      manifestStack = stack;
    }

    if (manifestError != null && manifestStack != null) {
      Error.throwWithStackTrace(manifestError, manifestStack);
    }
    return const <YtAudioCandidate>[];
  }

  Future<({String? artist, int? durationMs})> _lookupVideoMetadata(
    String videoId,
  ) async {
    final cached = _videoMetadataCache[videoId];
    if (cached != null) {
      return cached;
    }
    try {
      final fetcher = _videoMetadataFetcher;
      final ({String? artist, int? durationMs}) raw;
      if (fetcher != null) {
        raw = await fetcher(videoId).timeout(const Duration(seconds: 5));
      } else {
        final video = await _explode.videos
            .get(videoId)
            .timeout(const Duration(seconds: 5));
        raw = (
          artist: video.author,
          durationMs: video.duration?.inMilliseconds,
        );
      }
      final normalizedArtist = Track.normalizeArtistName(raw.artist ?? '');
      final durationMs = raw.durationMs;
      final result = (
        artist: normalizedArtist.isNotEmpty ? normalizedArtist : null,
        durationMs: (durationMs != null && durationMs > 0) ? durationMs : null,
      );
      if (result.artist != null || result.durationMs != null) {
        if (_videoMetadataCache.length >= _maxVideoMetadataCacheEntries) {
          _videoMetadataCache.remove(_videoMetadataCache.keys.first);
        }
        _videoMetadataCache[videoId] = result;
      }
      _logger?.debug(
        'YtStreamResolver',
        'Manifest metadata lookup for $videoId: '
            'hasAuthor=${result.artist != null} '
            'durationMs=${result.durationMs ?? 0}',
      );
      return result;
    } catch (error, stack) {
      _logger?.warning(
        'YtStreamResolver',
        'Manifest metadata lookup failed for $videoId: $error '
            '(topFrame=${_compactStackFrame(stack)})',
        error: error,
      );
      return (artist: null, durationMs: null);
    }
  }

  List<YtAudioCandidate> _candidatesFromManifest(
    StreamManifest manifest, {
    required Map<String, String> clientHeaders,
    String? artist,
    int? durationMs,
  }) {
    final candidates = <YtAudioCandidate>[];
    for (final AudioOnlyStreamInfo info in manifest.audioOnly) {
      final bitrateKbps = (info.bitrate.bitsPerSecond / 1000).round();
      final codec = _detectAudioCodec(
        containerName: info.container.name,
        audioCodec: info.audioCodec,
        uri: info.url,
      );
      final totalBytes = info.size.totalBytes;
      candidates.add(
        YtAudioCandidate(
          uri: info.url,
          codec: codec,
          bitrateKbps: bitrateKbps,
          isHls: false,
          headers: clientHeaders,
          contentLength: totalBytes > 0 ? totalBytes : null,
          mimeType: _mimeTypeForCodec(codec, info.container.name),
          itag: info.tag,
          artist: artist,
          durationMs: durationMs,
        ),
      );
    }

    if (candidates.isEmpty) {
      for (final hls in manifest.hls) {
        final bitrateKbps = (hls.bitrate.bitsPerSecond / 1000).round();
        candidates.add(
          YtAudioCandidate(
            uri: hls.url,
            codec: AudioCodec.hls,
            bitrateKbps: bitrateKbps,
            isHls: true,
            headers: clientHeaders,
            itag: hls.tag,
            artist: artist,
            durationMs: durationMs,
          ),
        );
      }
    }

    if (candidates.isEmpty) {
      for (final muxed in manifest.muxed) {
        final bitrateKbps = (muxed.bitrate.bitsPerSecond / 1000).round();
        final codec = _detectAudioCodec(
          containerName: muxed.container.name,
          audioCodec: muxed.audioCodec,
          uri: muxed.url,
        );
        final totalBytes = muxed.size.totalBytes;
        candidates.add(
          YtAudioCandidate(
            uri: muxed.url,
            codec: codec,
            bitrateKbps: bitrateKbps,
            isHls: false,
            headers: clientHeaders,
            contentLength: totalBytes > 0 ? totalBytes : null,
            mimeType: _mimeTypeForCodec(codec, muxed.container.name),
            itag: muxed.tag,
            artist: artist,
            durationMs: durationMs,
          ),
        );
      }
    }

    return candidates;
  }

  static bool _hasNonZeroParam(Uri uri, String key) {
    final value = uri.queryParameters[key]?.trim();
    return value != null && value.isNotEmpty && value != '0';
  }

  static bool _isTokenlessClient(String? clientName) {
    if (clientName == null) return false;
    return _tokenlessClientNames.contains(clientName.trim().toUpperCase());
  }

  static String? _extractClientName(YoutubeApiClient client) {
    final ctx = client.payload['context'];
    if (ctx is Map) {
      final innerClient = ctx['client'];
      if (innerClient is Map) {
        return innerClient['clientName']?.toString();
      }
    }
    return null;
  }

  Future<String?> _ensureVisitorData(
    OrbituneYoutubeHttpClient httpClient, {
    required bool allowBridgeFallback,
  }) async {
    if (_cachedVisitorData != null && _cachedVisitorData!.isNotEmpty) {
      _logger?.debug('YtStreamResolver', 'visitorData hit from memory cache.');
      return _cachedVisitorData;
    }

    // 1. Prefer lightweight sw.js_data for all clients (including tokenless).
    final swCooldownUntil = _swJsDataCooldownUntil;
    if (swCooldownUntil != null && _clock().isBefore(swCooldownUntil)) {
      _logger?.debug(
        'YtStreamResolver',
        'sw.js_data lookup skipped (cooldown until '
            '${swCooldownUntil.toUtc().toIso8601String()}).',
      );
    } else {
      final fromSw = await _dedupSwJsDataLookup(httpClient);
      if (fromSw != null && fromSw.isNotEmpty) {
        return fromSw;
      }
    }

    if (!allowBridgeFallback) {
      return null;
    }

    // 2. Fall back lazily to Android WebView session context for non-tokenless clients.
    final bridgeCooldownUntil = _visitorDataCooldownUntil;
    if (bridgeCooldownUntil != null && _clock().isBefore(bridgeCooldownUntil)) {
      _logger?.debug(
        'YtStreamResolver',
        'visitorData bridge lookup skipped (cooldown until '
            '${bridgeCooldownUntil.toUtc().toIso8601String()}).',
      );
      return null;
    }

    return _dedupBridgeVisitorDataLookup();
  }

  Future<String?> _dedupSwJsDataLookup(
    OrbituneYoutubeHttpClient httpClient,
  ) async {
    final existing = _inFlightSwJsData;
    if (existing != null) {
      return existing;
    }
    final future = _fetchVisitorDataFromSwJs(httpClient);
    _inFlightSwJsData = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightSwJsData, future)) {
        _inFlightSwJsData = null;
      }
    }
  }

  Future<String?> _dedupBridgeVisitorDataLookup() async {
    final existing = _inFlightBridgeVisitorData;
    if (existing != null) {
      return existing;
    }
    final future = _fetchVisitorDataFromBridge();
    _inFlightBridgeVisitorData = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightBridgeVisitorData, future)) {
        _inFlightBridgeVisitorData = null;
      }
    }
  }

  Future<String?> _fetchVisitorDataFromSwJs(
    OrbituneYoutubeHttpClient httpClient,
  ) async {
    try {
      var raw = await httpClient
          .getString(
            'https://www.youtube.com/sw.js_data',
            headers: const <String, String>{
              'User-Agent':
                  'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 5));
      if (raw.startsWith(")]}'")) {
        raw = raw.substring(4);
      }
      final decoded = jsonDecode(raw);
      if (decoded is List && decoded.isNotEmpty) {
        final value = decoded[0]?[2]?[0]?[0]?[13]?.toString().trim();
        if (value != null && value.isNotEmpty) {
          _cachedVisitorData = value;
          _swJsDataCooldownUntil = null;
          _visitorDataCooldownUntil = null;
          _logger?.debug(
            'YtStreamResolver',
            'visitorData acquired from sw.js_data (len=${value.length}).',
          );
          return value;
        }
      }
      _logger?.debug(
        'YtStreamResolver',
        'sw.js_data parsed without visitorData value.',
      );
    } catch (error, stack) {
      if (YtStreamResolver.isOfflineOrDnsError(error)) {
        rethrow;
      }
      _logger?.warning(
        'YtStreamResolver',
        'Failed to fetch visitorData from sw.js_data: $error '
            '(topFrame=${_compactStackFrame(stack)})',
        error: error,
      );
    }

    _swJsDataCooldownUntil = _clock().add(visitorDataCooldown);
    _logger?.debug(
      'YtStreamResolver',
      'sw.js_data unavailable; entering cooldown for '
          '${visitorDataCooldown.inSeconds}s.',
    );
    return null;
  }

  Future<String?> _fetchVisitorDataFromBridge() async {
    final bridge = _sessionBridge;
    if (bridge != null) {
      final session = await bridge.getSessionContext();
      final fromBridge = session?.visitorData?.trim();
      if (fromBridge != null && fromBridge.isNotEmpty) {
        _cachedVisitorData = fromBridge;
        _swJsDataCooldownUntil = null;
        _visitorDataCooldownUntil = null;
        _logger?.debug(
          'YtStreamResolver',
          'visitorData acquired from WebView bridge (len=${fromBridge.length}).',
        );
        return fromBridge;
      }
    }

    final until = _clock().add(visitorDataCooldown);
    _visitorDataCooldownUntil = until;
    _logger?.warning(
      'YtStreamResolver',
      'visitorData unavailable; entering negative cache cooldown for '
          '${visitorDataCooldown.inSeconds}s.',
    );
    return null;
  }

  /// Direct InnerTube `/player` extraction parsing un-ciphered audio streams
  /// (filtering non-zero `ump`/`sabr` payloads) and optionally verifying
  /// playability via bounded `Range: bytes=0-1023` probes.
  Future<_DirectInnerTubeResult> _fetchDirectInnerTubeStreams(
    String videoId, {
    required YoutubeApiClient client,
    required Map<String, String> clientHeaders,
    bool Function()? isCancelled,
  }) async {
    final httpClient = _directHttpClient;
    if (httpClient == null) {
      return (candidates: const <YtAudioCandidate>[], terminalFailure: null);
    }

    final stopwatch = Stopwatch()..start();
    final baseClientName = _extractClientName(client);
    final baseClientId = YtStreamResolver.innerTubeClientIdFor(baseClientName);
    try {
      final tokenless = _isTokenlessClient(baseClientName);
      final visitorData = await _ensureVisitorData(
        httpClient,
        allowBridgeFallback: !tokenless,
      );
      if (isCancelled?.call() == true) {
        return (candidates: const <YtAudioCandidate>[], terminalFailure: null);
      }
      final unrestricted = YtStreamResolver.unrestrictedClient(
        client,
        visitorData: visitorData,
      );
      final body = <String, dynamic>{
        ...unrestricted.payload,
        'videoId': videoId,
      };
      final ctx = unrestricted.payload['context'];
      String? clientName = baseClientName;
      String? clientVersion;
      if (ctx is Map) {
        final innerClient = ctx['client'];
        if (innerClient is Map) {
          clientName = innerClient['clientName']?.toString();
          clientVersion = innerClient['clientVersion']?.toString();
        }
      }

      final clientId = YtStreamResolver.innerTubeClientIdFor(clientName);
      final requestHeaders = YtStreamResolver.buildInnerTubeRequestHeaders(
        client: unrestricted,
        visitorData: visitorData,
      );

      _logger?.debug(
        'YtStreamResolver',
        'Direct InnerTube POST videoId=$videoId client=$clientName '
            'clientId=${clientId ?? "<omitted>"} '
            'version=$clientVersion tokenless=$tokenless '
            'hasVisitorData=${visitorData != null && visitorData.isNotEmpty}',
      );

      final responseText = await httpClient
          .postString(unrestricted.apiUrl, body: body, headers: requestHeaders)
          .timeout(AppConstants.streamRequestTimeout);

      final decoded = jsonDecode(responseText);
      if (decoded is! Map) {
        _logger?.warning(
          'YtStreamResolver',
          'Direct InnerTube returned non-Map JSON for $videoId '
              'client=$clientName clientId=${clientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds}.',
        );
        return (candidates: const <YtAudioCandidate>[], terminalFailure: null);
      }

      final playability = decoded['playabilityStatus'];
      if (playability is Map) {
        final status = playability['status']?.toString() ?? 'unknown';
        final upperStatus = status.trim().toUpperCase();
        final reason = playability['reason']?.toString();
        if (upperStatus != 'OK') {
          _logger?.warning(
            'YtStreamResolver',
            'InnerTube playabilityStatus=$status for $videoId '
                'client=$clientName clientId=${clientId ?? "<omitted>"} '
                'elapsedMs=${stopwatch.elapsedMilliseconds} '
                'reason=${reason ?? "<none>"}',
          );
          final terminalFailure = switch (upperStatus) {
            'ERROR' => const StreamUnavailableFailure(
              'This video or track is unavailable on this client.',
              reason: StreamFailureReason.deleted,
            ),
            'LOGIN_REQUIRED' => const StreamUnavailableFailure(
              'No playable audio stream was returned for this client.',
              reason: StreamFailureReason.forbiddenOrSabr,
            ),
            'UNPLAYABLE' ||
            'CONTENT_CHECK_REQUIRED' ||
            'LIVE_STREAM_OFFLINE' => const StreamUnavailableFailure(
              'No playable audio stream was returned for this client.',
              reason: StreamFailureReason.noAudioStream,
            ),
            _ => null,
          };
          if (terminalFailure != null) {
            return (
              candidates: const <YtAudioCandidate>[],
              terminalFailure: terminalFailure,
            );
          }
        } else {
          _logger?.debug(
            'YtStreamResolver',
            'InnerTube playabilityStatus=OK for $videoId '
                'client=$clientName clientId=${clientId ?? "<omitted>"} '
                'elapsedMs=${stopwatch.elapsedMilliseconds}.',
          );
        }
      }

      String? videoArtist;
      int? videoDurationMs;
      final videoDetails = decoded['videoDetails'];
      if (videoDetails is Map) {
        final author = Track.normalizeArtistName(
          videoDetails['author']?.toString() ?? '',
        );
        if (author.isNotEmpty) {
          videoArtist = author;
        }
        final lengthSec = int.tryParse(
          videoDetails['lengthSeconds']?.toString() ?? '',
        );
        if (lengthSec != null && lengthSec > 0) {
          videoDurationMs = lengthSec * 1000;
        }
      }
      _logger?.debug(
        'YtStreamResolver',
        'InnerTube videoDetails for $videoId client=$clientName '
            'clientId=${clientId ?? "<omitted>"} '
            'hasAuthor=${videoArtist != null} '
            'author="${videoArtist ?? ""}" '
            'durationMs=${videoDurationMs ?? 0}',
      );

      final streamingData = decoded['streamingData'];
      if (streamingData is! Map) {
        _logger?.warning(
          'YtStreamResolver',
          'Direct InnerTube missing streamingData for $videoId '
              'client=$clientName clientId=${clientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds}.',
        );
        return (candidates: const <YtAudioCandidate>[], terminalFailure: null);
      }

      var adaptiveTotal = 0;
      var adaptiveAudio = 0;
      var missingUrl = 0;
      var cipherCount = 0;
      var umpSkipped = 0;
      var sabrSkipped = 0;
      final hlsUrl = streamingData['hlsManifestUrl']?.toString();
      final hasHls = hlsUrl != null && hlsUrl.isNotEmpty;
      final dashUrl = streamingData['dashManifestUrl']?.toString();
      final hasDash = dashUrl != null && dashUrl.isNotEmpty;
      final formats = streamingData['formats'];
      final muxedTotal = formats is List
          ? formats.whereType<Map<dynamic, dynamic>>().length
          : 0;

      final candidates = <YtAudioCandidate>[];
      final adaptive = streamingData['adaptiveFormats'];
      if (adaptive is List) {
        for (final item in adaptive) {
          if (item is! Map) continue;
          adaptiveTotal++;
          final mimeType = item['mimeType']?.toString() ?? '';
          if (!mimeType.toLowerCase().startsWith('audio/')) continue;
          adaptiveAudio++;
          final rawUrl = item['url']?.toString();
          if (rawUrl == null || rawUrl.isEmpty) {
            missingUrl++;
            final sigCipher = item['signatureCipher']?.toString();
            final cipher = item['cipher']?.toString();
            if ((sigCipher != null && sigCipher.isNotEmpty) ||
                (cipher != null && cipher.isNotEmpty)) {
              cipherCount++;
            }
            continue;
          }
          final uri = Uri.tryParse(rawUrl);
          if (uri == null ||
              !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
            continue;
          }
          final itag =
              (item['itag'] as num?)?.toInt() ??
              int.tryParse(uri.queryParameters['itag'] ?? '');
          final contentLength =
              int.tryParse(item['contentLength']?.toString() ?? '') ??
              int.tryParse(uri.queryParameters['clen'] ?? '');
          final cleanMime = mimeType.split(';').first.trim().toLowerCase();
          final hasPot = _hasNonZeroParam(uri, 'pot');
          final hasUmp = _hasNonZeroParam(uri, 'ump');
          final hasSabr = _hasNonZeroParam(uri, 'sabr');
          if (hasUmp || hasSabr) {
            if (hasUmp) umpSkipped++;
            if (hasSabr) sabrSkipped++;
            _logger?.warning(
              'YtStreamResolver',
              'Skipping InnerTube adaptive URL for $videoId '
                  'client=$clientName clientId=${clientId ?? "<omitted>"} '
                  'itag=${itag ?? -1} mime=$cleanMime '
                  'clen=${contentLength ?? -1} hasPot=$hasPot '
                  'hasUmp=$hasUmp hasSabr=$hasSabr '
                  'elapsedMs=${stopwatch.elapsedMilliseconds} '
                  'url=${AppLogger.sanitizeUrlForLog(uri)}',
            );
            continue;
          }
          final bitrateBps = (item['bitrate'] as num?)?.toInt() ?? 128000;
          final codec = StreamingFormatDetector.detectFromUri(
            uri,
            mimeType: mimeType,
          );
          _logger?.debug(
            'YtStreamResolver',
            'Accepted InnerTube adaptive candidate videoId=$videoId '
                'client=$clientName clientId=${clientId ?? "<omitted>"} '
                'itag=${itag ?? -1} mime=$cleanMime '
                'clen=${contentLength ?? -1} hasPot=$hasPot '
                'elapsedMs=${stopwatch.elapsedMilliseconds}',
          );
          candidates.add(
            YtAudioCandidate(
              uri: uri,
              codec: codec,
              bitrateKbps: (bitrateBps / 1000).round(),
              isHls: false,
              headers: clientHeaders,
              contentLength: contentLength,
              mimeType: cleanMime.isNotEmpty ? cleanMime : null,
              itag: itag,
              artist: videoArtist,
              durationMs: videoDurationMs,
            ),
          );
        }
      }

      if (candidates.isNotEmpty) {
        _logger?.debug(
          'YtStreamResolver',
          'InnerTube adaptive audio candidates=${candidates.length} '
              'for $videoId client=$clientName '
              'clientId=${clientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds} '
              'verifyReachability=$verifyReachability',
        );
        if (!verifyReachability) {
          return (candidates: candidates, terminalFailure: null);
        }
        if (isCancelled?.call() == true) {
          return (
            candidates: const <YtAudioCandidate>[],
            terminalFailure: null,
          );
        }
        final verified = await _filterRangeReachable(
          httpClient,
          candidates,
          clientHeaders,
        );
        _logger?.debug(
          'YtStreamResolver',
          'InnerTube adaptive reachability verified=${verified.length}/'
              '${candidates.length} for $videoId client=$clientName '
              'clientId=${clientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds}',
        );
        return (candidates: verified, terminalFailure: null);
      }

      if (hasHls) {
        final uri = Uri.tryParse(hlsUrl);
        if (uri != null &&
            StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
          final hasPot = _hasNonZeroParam(uri, 'pot');
          _logger?.debug(
            'YtStreamResolver',
            'InnerTube returned hlsManifestUrl for $videoId '
                'client=$clientName clientId=${clientId ?? "<omitted>"} '
                'hasPot=$hasPot elapsedMs=${stopwatch.elapsedMilliseconds} '
                'url=${AppLogger.sanitizeUrlForLog(uri)}',
          );
          return (
            candidates: <YtAudioCandidate>[
              YtAudioCandidate(
                uri: uri,
                codec: AudioCodec.hls,
                bitrateKbps: 128,
                isHls: true,
                headers: clientHeaders,
                mimeType: 'application/vnd.apple.mpegurl',
                artist: videoArtist,
                durationMs: videoDurationMs,
              ),
            ],
            terminalFailure: null,
          );
        }
      }

      if (formats is List) {
        for (final item in formats) {
          if (item is! Map) continue;
          final rawUrl = item['url']?.toString();
          if (rawUrl == null || rawUrl.isEmpty) continue;
          final uri = Uri.tryParse(rawUrl);
          if (uri == null ||
              !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
            continue;
          }
          final mimeType = item['mimeType']?.toString() ?? '';
          final itag =
              (item['itag'] as num?)?.toInt() ??
              int.tryParse(uri.queryParameters['itag'] ?? '');
          final contentLength =
              int.tryParse(item['contentLength']?.toString() ?? '') ??
              int.tryParse(uri.queryParameters['clen'] ?? '');
          final cleanMime = mimeType.split(';').first.trim().toLowerCase();
          final hasPot = _hasNonZeroParam(uri, 'pot');
          final hasUmp = _hasNonZeroParam(uri, 'ump');
          final hasSabr = _hasNonZeroParam(uri, 'sabr');
          if (hasUmp || hasSabr) {
            _logger?.warning(
              'YtStreamResolver',
              'Skipping InnerTube muxed URL for $videoId '
                  'client=$clientName clientId=${clientId ?? "<omitted>"} '
                  'itag=${itag ?? -1} mime=$cleanMime '
                  'clen=${contentLength ?? -1} hasPot=$hasPot '
                  'hasUmp=$hasUmp hasSabr=$hasSabr '
                  'elapsedMs=${stopwatch.elapsedMilliseconds} '
                  'url=${AppLogger.sanitizeUrlForLog(uri)}',
            );
            continue;
          }
          final bitrateBps = (item['bitrate'] as num?)?.toInt() ?? 128000;
          _logger?.debug(
            'YtStreamResolver',
            'Accepted InnerTube muxed candidate videoId=$videoId '
                'client=$clientName clientId=${clientId ?? "<omitted>"} '
                'itag=${itag ?? -1} mime=$cleanMime '
                'clen=${contentLength ?? -1} hasPot=$hasPot '
                'elapsedMs=${stopwatch.elapsedMilliseconds}',
          );
          candidates.add(
            YtAudioCandidate(
              uri: uri,
              codec: StreamingFormatDetector.detectFromUri(
                uri,
                mimeType: mimeType,
              ),
              bitrateKbps: (bitrateBps / 1000).round(),
              isHls: false,
              headers: clientHeaders,
              contentLength: contentLength,
              mimeType: cleanMime.isNotEmpty ? cleanMime : null,
              itag: itag,
              artist: videoArtist,
              durationMs: videoDurationMs,
            ),
          );
        }
      }

      if (candidates.isNotEmpty) {
        _logger?.debug(
          'YtStreamResolver',
          'InnerTube muxed format candidates=${candidates.length} for '
              '$videoId client=$clientName clientId=${clientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds} '
              'verifyReachability=$verifyReachability',
        );
        if (!verifyReachability) {
          return (candidates: candidates, terminalFailure: null);
        }
        if (isCancelled?.call() == true) {
          return (
            candidates: const <YtAudioCandidate>[],
            terminalFailure: null,
          );
        }
        final verified = await _filterRangeReachable(
          httpClient,
          candidates,
          clientHeaders,
        );
        _logger?.debug(
          'YtStreamResolver',
          'InnerTube muxed reachability verified=${verified.length}/'
              '${candidates.length} for $videoId client=$clientName '
              'clientId=${clientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds}',
        );
        return (candidates: verified, terminalFailure: null);
      }

      _logger?.debug(
        'YtStreamResolver',
        'Direct InnerTube returned 0 playable URLs for $videoId '
            'client=$clientName clientId=${clientId ?? "<omitted>"} '
            'elapsedMs=${stopwatch.elapsedMilliseconds} '
            'adaptiveTotal=$adaptiveTotal adaptiveAudio=$adaptiveAudio '
            'missingUrl=$missingUrl cipherCount=$cipherCount '
            'umpSkipped=$umpSkipped sabrSkipped=$sabrSkipped '
            'hasHls=$hasHls hasDash=$hasDash muxedTotal=$muxedTotal',
      );
      if (adaptiveAudio > 0 &&
          missingUrl == adaptiveAudio &&
          cipherCount == 0 &&
          !hasHls &&
          !hasDash &&
          muxedTotal == 0) {
        _logger?.debug(
          'YtStreamResolver',
          'Direct InnerTube returned only empty audio formats for $videoId '
              'client=$clientName clientId=${clientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds} '
              'adaptiveTotal=$adaptiveTotal adaptiveAudio=$adaptiveAudio '
              'missingUrl=$missingUrl',
        );
        return (
          candidates: const <YtAudioCandidate>[],
          terminalFailure: const StreamUnavailableFailure(
            'Client returned audio formats without playable URLs or ciphers.',
            reason: StreamFailureReason.noAudioStream,
          ),
        );
      }
      return (candidates: const <YtAudioCandidate>[], terminalFailure: null);
    } catch (error, stack) {
      if (YtStreamResolver.isOfflineOrDnsError(error)) {
        _logger?.warning(
          'YtStreamResolver',
          'Direct InnerTube offline/DNS failure for $videoId '
              'client=$baseClientName clientId=${baseClientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds}: $error',
        );
        rethrow;
      }
      if (YtStreamResolver.isConnectTimeoutError(error)) {
        _logger?.warning(
          'YtStreamResolver',
          'Direct InnerTube connect timeout for $videoId '
              'client=$baseClientName clientId=${baseClientId ?? "<omitted>"} '
              'elapsedMs=${stopwatch.elapsedMilliseconds}: $error',
        );
        rethrow;
      }
      _logger?.warning(
        'YtStreamResolver',
        'Direct InnerTube extraction failed for $videoId '
            'client=$baseClientName clientId=${baseClientId ?? "<omitted>"} '
            'elapsedMs=${stopwatch.elapsedMilliseconds}: $error '
            '(topFrame=${_compactStackFrame(stack)})',
        error: error,
      );
      if (error is FatalFailureException) {
        return (
          candidates: const <YtAudioCandidate>[],
          terminalFailure: YtStreamResolver.mapExtractionError(error),
        );
      }
      return (candidates: const <YtAudioCandidate>[], terminalFailure: null);
    }
  }

  /// Verifies reachability of the candidate set using a bounded `Range` probe
  /// (`bytes=0-1023`), which `googlevideo.com` accepts (`206`) unlike `HEAD`.
  Future<List<YtAudioCandidate>> _filterRangeReachable(
    OrbituneYoutubeHttpClient httpClient,
    List<YtAudioCandidate> candidates,
    Map<String, String> headers,
  ) async {
    final sorted = List<YtAudioCandidate>.of(candidates)
      ..sort(
        (YtAudioCandidate a, YtAudioCandidate b) =>
            b.bitrateKbps.compareTo(a.bitrateKbps),
      );
    final probeTarget = sorted.first;
    final stopwatch = Stopwatch()..start();
    try {
      final request = http.Request('GET', probeTarget.uri)
        ..headers.addAll(headers)
        ..headers[HttpHeaders.rangeHeader] = 'bytes=0-1023'
        ..headers[HttpHeaders.acceptEncodingHeader] = 'identity';
      final response = await httpClient
          .send(request)
          .timeout(const Duration(seconds: 5));
      await response.stream.drain<void>();
      stopwatch.stop();
      final contentRange = response.headers[HttpHeaders.contentRangeHeader];
      _logger?.debug(
        'YtStreamResolver',
        'Range probe status=${response.statusCode} '
            'contentRange=${contentRange ?? "<none>"} '
            'elapsedMs=${stopwatch.elapsedMilliseconds} '
            'url=${AppLogger.sanitizeUrlForLog(probeTarget.uri)}',
      );
      if (response.statusCode == HttpStatus.ok ||
          response.statusCode == HttpStatus.partialContent) {
        return candidates;
      }
      return const <YtAudioCandidate>[];
    } catch (error, stack) {
      stopwatch.stop();
      _logger?.warning(
        'YtStreamResolver',
        'Range probe failed after ${stopwatch.elapsedMilliseconds}ms for '
            '${AppLogger.sanitizeUrlForLog(probeTarget.uri)}: $error '
            '(topFrame=${_compactStackFrame(stack)})',
        error: error,
      );
      return const <YtAudioCandidate>[];
    }
  }

  @override
  Future<String?> fetchVideoDescription(String videoId) async {
    final video = await _explode.videos
        .get(videoId)
        .timeout(AppConstants.streamConnectTimeout);
    final trimmed = video.description.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  void close() {
    _explode.close();
  }

  String _mimeTypeForCodec(AudioCodec codec, String containerName) {
    final lower = containerName.trim().toLowerCase();
    if (lower == 'webm') return 'audio/webm';
    if (lower == 'mp4' || lower == 'm4a') return 'audio/mp4';
    return switch (codec) {
      AudioCodec.aac => 'audio/mp4',
      AudioCodec.ogg => 'audio/webm',
      AudioCodec.mp3 => 'audio/mpeg',
      AudioCodec.flac => 'audio/flac',
      AudioCodec.wav => 'audio/wav',
      AudioCodec.hls || AudioCodec.m3u8 => 'application/vnd.apple.mpegurl',
      AudioCodec.unknown => 'audio/mp4',
    };
  }

  AudioCodec _detectAudioCodec({
    required String containerName,
    required String audioCodec,
    required Uri uri,
  }) {
    final lowerContainer = containerName.toLowerCase();
    final lowerCodec = audioCodec.toLowerCase();
    if (lowerCodec.contains('mp4a') ||
        lowerContainer == 'mp4' ||
        lowerContainer == 'm4a') {
      return AudioCodec.aac;
    }
    if (lowerCodec.contains('opus') ||
        lowerCodec.contains('vorbis') ||
        lowerContainer == 'webm' ||
        lowerContainer == 'ogg') {
      return AudioCodec.ogg;
    }
    if (lowerContainer == 'flac') {
      return AudioCodec.flac;
    }
    if (lowerContainer == 'mp3') {
      return AudioCodec.mp3;
    }
    return StreamingFormatDetector.detectFromUri(uri);
  }
}

/// Ordered fallback client profile entry.
typedef YtClientProfile = ({String name, YoutubeApiClient client});

/// Lazily resolves playable audio streams at play/queue time using
/// unrestricted multi-client fallbacks (`visionOs -> android -> tv ->
/// webEmbedded -> ios` + Android WebView fallback), failed-client/codec
/// rotation across retries, exponential backoff, request deduplication, URL
/// expiry caching, and exhaustive error mapping.
final class YtStreamResolver {
  /// Creates a [YtStreamResolver].
  YtStreamResolver({
    required this._client,
    required this._logger,
    this._sessionBridge,
    DateTime Function()? clock,
    Future<void> Function(Duration)? delay,
    List<YtClientProfile>? clientProfiles,
    this.embedBridgeCooldown = const Duration(minutes: 2),
  }) : _clock = clock ?? DateTime.now,
       _delay = delay ?? Future<void>.delayed,
       _profiles =
           clientProfiles ??
           <YtClientProfile>[
             (
               name: 'visionOs',
               client: unrestrictedClient(YoutubeApiClient.visionOs),
             ),
             (
               name: 'android',
               client: unrestrictedClient(YoutubeApiClient.android),
             ),
             (name: 'tv', client: unrestrictedClient(YoutubeApiClient.tv)),
             (
               name: 'webEmbedded',
               client: unrestrictedClient(YoutubeApiClient.webEmbedded),
             ),
             (name: 'ios', client: unrestrictedClient(YoutubeApiClient.ios)),
           ];

  /// Numeric InnerTube `X-Youtube-Client-Name` header IDs.
  static const Map<String, String> innerTubeClientIds = <String, String>{
    'WEB': '1',
    'MWEB': '2',
    'ANDROID': '3',
    'IOS': '5',
    'TVHTML5': '7',
    'WEB_EMBEDDED_PLAYER': '56',
    'MEDIA_CONNECT_FRONTEND': '86',
    'VISIONOS': '101',
  };

  /// Minimum number of distinct failed InnerTube profiles before preferring
  /// the headless WebView session bridge ahead of remaining clients on
  /// `forceRefresh`.
  static const int _bridgeShortcutMinFailedClients = 2;

  /// Returns the numeric InnerTube client ID for [clientName], or `null` when
  /// unknown so callers omit invalid string headers.
  static String? innerTubeClientIdFor(String? clientName) {
    if (clientName == null) return null;
    return innerTubeClientIds[clientName.trim().toUpperCase()];
  }

  /// Builds HTTP headers for a direct InnerTube `/player` POST request.
  ///
  /// Maps `context.client.clientName` to its numeric `X-Youtube-Client-Name`
  /// ID via [innerTubeClientIdFor] (omitting unknown IDs) and omits
  /// `User-Agent` when [client] does not declare one.
  static Map<String, String> buildInnerTubeRequestHeaders({
    required YoutubeApiClient client,
    String? visitorData,
  }) {
    final ctx = client.payload['context'];
    String? clientName;
    String? clientVersion;
    String? userAgent;
    if (ctx is Map) {
      final innerClient = ctx['client'];
      if (innerClient is Map) {
        clientName = innerClient['clientName']?.toString();
        clientVersion = innerClient['clientVersion']?.toString();
        userAgent = innerClient['userAgent']?.toString();
      }
    }
    final clientId = innerTubeClientIdFor(clientName);
    return <String, String>{
      if (userAgent != null && userAgent.trim().isNotEmpty)
        'User-Agent': userAgent.trim(),
      'X-Youtube-Client-Name': ?clientId,
      'X-Youtube-Client-Version': ?clientVersion,
      if (visitorData != null && visitorData.isNotEmpty)
        'X-Goog-Visitor-Id': visitorData,
      'Origin': 'https://www.youtube.com',
      'Content-Type': 'application/json',
      for (final entry in client.headers.entries)
        entry.key: entry.value.toString(),
    };
  }

  /// Builds HTTP headers that must accompany requests to a stream URL minted
  /// by [client].
  ///
  /// Omits `User-Agent` when [client] does not declare one so requests never
  /// fall back to a mismatched desktop Chrome user agent.
  static Map<String, String> headersForClient(YoutubeApiClient client) {
    final ctx = client.payload['context'];
    String? ua;
    if (ctx is Map) {
      final innerClient = ctx['client'];
      if (innerClient is Map) {
        final rawUa = innerClient['userAgent'];
        if (rawUa is String && rawUa.trim().isNotEmpty) {
          ua = rawUa.trim();
        }
      }
    }
    return <String, String>{
      'User-Agent': ?ua,
      for (final entry in client.headers.entries)
        entry.key: entry.value.toString(),
    };
  }

  /// Ordered names of configured InnerTube client profiles.
  List<String> get clientProfileNames => _profiles
      .map((YtClientProfile profile) => profile.name)
      .toList(growable: false);

  /// Clones [base] with `contentCheckOk: true`, `racyCheckOk: true`,
  /// `context.user.lockedSafetyMode: false`, and optional [visitorData] /
  /// [poToken] session attestation parameters.
  static YoutubeApiClient unrestrictedClient(
    YoutubeApiClient base, {
    String? visitorData,
    String? poToken,
  }) {
    final payload = Map<String, dynamic>.from(base.payload);
    final rawContext = payload['context'];
    final context = rawContext is Map
        ? Map<String, dynamic>.from(rawContext)
        : <String, dynamic>{};
    final rawClient = context['client'];
    if (visitorData != null && visitorData.isNotEmpty && rawClient is Map) {
      final client = Map<String, dynamic>.from(rawClient);
      client['visitorData'] ??= visitorData;
      context['client'] = client;
    }
    final rawUser = context['user'];
    final user = rawUser is Map
        ? Map<String, dynamic>.from(rawUser)
        : <String, dynamic>{};
    user['lockedSafetyMode'] = false;
    context['user'] = user;
    payload['context'] = context;
    if (poToken != null && poToken.isNotEmpty) {
      payload['serviceIntegrityDimensions'] = <String, dynamic>{
        'poToken': poToken,
      };
    }
    payload['contentCheckOk'] = true;
    payload['racyCheckOk'] = true;
    return YoutubeApiClient(payload, base.apiUrl, headers: base.headers);
  }

  final YtStreamManifestClient _client;
  final AppLogger _logger;
  final YouTubeSessionBridge? _sessionBridge;
  final DateTime Function() _clock;
  final Future<void> Function(Duration) _delay;
  final List<YtClientProfile> _profiles;

  /// Negative-cache window applied when `resolveEmbedStream` returns `null`
  /// or throws.
  final Duration embedBridgeCooldown;

  DateTime? _embedBridgeCooldownUntil;
  final Map<String, Future<YtmPlayableStream?>> _inFlightEmbedBridge =
      <String, Future<YtmPlayableStream?>>{};

  final Map<String, YtmPlayableStream> _streamCache =
      <String, YtmPlayableStream>{};
  final Map<String, Future<Result<YtmPlayableStream>>> _inFlight =
      <String, Future<Result<YtmPlayableStream>>>{};
  final Map<String, Set<String>> _failedClientsByVideo =
      <String, Set<String>>{};
  final Map<String, Set<AudioCodec>> _failedCodecsByVideo =
      <String, Set<AudioCodec>>{};

  static const List<Duration> _retryBackoff = <Duration>[
    Duration(milliseconds: 350),
  ];

  /// Records that [clientName] / [codec] failed during ExoPlayer playback for
  /// [videoId] and invalidates cached URLs so the next attempt rotates away.
  void reportFailure(String videoId, {String? clientName, AudioCodec? codec}) {
    final trimmedId = videoId.trim();
    if (trimmedId.isEmpty) return;
    if (clientName != null && clientName.isNotEmpty) {
      _failedClientsByVideo
          .putIfAbsent(trimmedId, () => <String>{})
          .add(clientName);
    }
    if (codec != null && codec != AudioCodec.unknown) {
      _failedCodecsByVideo
          .putIfAbsent(trimmedId, () => <AudioCodec>{})
          .add(codec);
    }
    _logger.debug(
      'YtStreamResolver',
      'Recorded stream failure videoId=$trimmedId '
          'client=${clientName ?? "<none>"} codec=${codec?.name ?? "<none>"}',
    );
    invalidate(trimmedId);
  }

  /// Resolves a playable audio stream for [videoId] honoring [quality].
  ///
  /// Set [forceRefresh] to bypass any cached stream URL (e.g., after HTTP 403).
  /// Set [preserveCodec] with [preferredMimeType] and/or [preferredCodec] for
  /// safe mid-stream refreshes so incompatible containers are never spliced.
  /// Set [excludeFailedClients] to avoid returning clients previously recorded
  /// as failed for [videoId]. Pass [isCancelled] to abort fallback loops
  /// immediately once the caller cancels or times out.
  Future<Result<YtmPlayableStream>> resolvePlayableStream(
    String videoId, {
    required AudioQualityPreference quality,
    bool forceRefresh = false,
    String? preferredMimeType,
    AudioCodec? preferredCodec,
    bool preserveCodec = false,
    bool excludeFailedClients = false,
    bool Function()? isCancelled,
  }) async {
    final trimmedId = videoId.trim();
    if (trimmedId.isEmpty) {
      return const Result.failure(
        ValidationFailure('Missing stream track identifier.'),
      );
    }
    if (isCancelled?.call() == true) {
      return _cancelledFailure(trimmedId);
    }

    final normalizedPreferredMime = _normalizeMimeType(preferredMimeType);
    final effectivePreferredCodec = preferredCodec == AudioCodec.unknown
        ? null
        : preferredCodec;
    final enforceFormat =
        preserveCodec &&
        (normalizedPreferredMime != null || effectivePreferredCodec != null);
    final cacheKey = enforceFormat
        ? '${trimmedId}_${quality.name}_preserve_'
              '${normalizedPreferredMime ?? effectivePreferredCodec!.name}'
        : '${trimmedId}_${quality.name}';
    final failedClients = _failedClientsByVideo[trimmedId] ?? const <String>{};
    if (forceRefresh) {
      _streamCache.remove(cacheKey);
    } else {
      final nowMs = _clock().millisecondsSinceEpoch;
      final cached = _streamCache[cacheKey];
      if (cached != null &&
          !cached.isExpiredAt(
            nowMs,
            safetyMargin: AppConstants.streamUrlSafetyMargin,
          ) &&
          (!excludeFailedClients ||
              !failedClients.contains(cached.clientName)) &&
          (!enforceFormat ||
              _matchesPreservedFormat(
                mimeType: cached.mimeType,
                codec: cached.codec,
                preferredMime: normalizedPreferredMime,
                preferredCodec: effectivePreferredCodec,
              ))) {
        return Result.success(cached);
      }
    }

    final inFlightKey = excludeFailedClients ? '${cacheKey}_excl' : cacheKey;
    final existing = _inFlight[inFlightKey];
    if (existing != null) {
      return existing;
    }

    final future = _resolveAcrossProfiles(
      trimmedId,
      cacheKey: cacheKey,
      quality: quality,
      preferBridge: forceRefresh,
      enforceFormat: enforceFormat,
      preferredMime: normalizedPreferredMime,
      preferredCodec: effectivePreferredCodec,
      excludeFailedClients: excludeFailedClients,
      isCancelled: isCancelled,
    );
    _inFlight[inFlightKey] = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlight[inFlightKey], future)) {
        _inFlight.remove(inFlightKey);
      }
    }
  }

  Result<YtmPlayableStream> _cancelledFailure(String videoId) {
    _logger.debug(
      'YtStreamResolver',
      'Aborting stream resolution for $videoId because caller cancelled.',
    );
    return const Result.failure(NetworkFailure('Stream resolution cancelled.'));
  }

  /// Invalidates cached stream URLs for [videoId] across all quality tiers.
  void invalidate(String videoId) {
    final trimmedId = videoId.trim();
    if (trimmedId.isEmpty) return;
    _streamCache.removeWhere(
      (String key, _) => key.startsWith('${trimmedId}_'),
    );
  }

  Future<Result<YtmPlayableStream>> _resolveAcrossProfiles(
    String trimmedId, {
    required String cacheKey,
    required AudioQualityPreference quality,
    required bool preferBridge,
    required bool enforceFormat,
    required String? preferredMime,
    required AudioCodec? preferredCodec,
    required bool excludeFailedClients,
    bool Function()? isCancelled,
  }) async {
    AppFailure? lastFailure;
    final failedClients = _failedClientsByVideo[trimmedId] ?? const <String>{};
    final failedCodecs =
        _failedCodecsByVideo[trimmedId] ?? const <AudioCodec>{};
    final failedInnerTubeCount = _profiles
        .where(
          (YtClientProfile profile) => failedClients.contains(profile.name),
        )
        .length;

    _logger.info(
      'YtStreamResolver',
      'Resolving videoId=$trimmedId quality=${quality.name} '
          'preferBridge=$preferBridge '
          'preserveCodec=$enforceFormat '
          'excludeFailedClients=$excludeFailedClients '
          'preferredMime=${preferredMime ?? "<none>"} '
          'preferredCodec=${preferredCodec?.name ?? "<none>"} '
          'failedInnerTubeCount=$failedInnerTubeCount '
          'failedClients=${failedClients.toList()} '
          'failedCodecs=${failedCodecs.map((AudioCodec c) => c.name).toList()}',
    );

    if (isCancelled?.call() == true) {
      return _cancelledFailure(trimmedId);
    }

    // On mid-stream 403 / reconnect after multiple InnerTube failures, try
    // WebView BotGuard session capture ahead of remaining clients.
    if (preferBridge &&
        failedInnerTubeCount >= _bridgeShortcutMinFailedClients &&
        !failedClients.contains('webViewEmbed')) {
      _logger.debug(
        'YtStreamResolver',
        'Trying webViewEmbed shortcut for $trimmedId after '
            '$failedInnerTubeCount failed InnerTube clients=$failedClients',
      );
      final bridgeStream = await _tryResolveViaBridge(trimmedId);
      if (isCancelled?.call() == true) {
        return _cancelledFailure(trimmedId);
      }
      if (bridgeStream != null) {
        if (!enforceFormat ||
            _matchesPreservedFormat(
              mimeType: bridgeStream.mimeType,
              codec: bridgeStream.codec,
              preferredMime: preferredMime,
              preferredCodec: preferredCodec,
            )) {
          _streamCache[cacheKey] = bridgeStream;
          _logger.info(
            'YtStreamResolver',
            'Resolved $trimmedId via webViewEmbed shortcut '
                'codec=${bridgeStream.codec.name} '
                'mime=${bridgeStream.mimeType ?? "<none>"} '
                'clen=${bridgeStream.contentLength ?? 0} '
                'url=${AppLogger.sanitizeUrlForLog(bridgeStream.uri)}',
          );
          return Result.success(bridgeStream);
        }
        _logger.warning(
          'YtStreamResolver',
          'Skipping incompatible webViewEmbed shortcut for $trimmedId: '
              'got mime=${bridgeStream.mimeType ?? "<none>"} '
              'codec=${bridgeStream.codec.name}, '
              'expected mime=${preferredMime ?? "<any>"} '
              'codec=${preferredCodec?.name ?? "<any>"}',
        );
      }
    }

    final orderedProfiles = <YtClientProfile>[
      for (final profile in _profiles)
        if (!failedClients.contains(profile.name)) profile,
      if (!excludeFailedClients)
        for (final profile in _profiles)
          if (failedClients.contains(profile.name)) profile,
    ];

    for (final profile in orderedProfiles) {
      if (isCancelled?.call() == true) {
        return _cancelledFailure(trimmedId);
      }
      final requireWatchPage = profile.name == 'tv';
      final profileClientName = YoutubeExplodeStreamClient._extractClientName(
        profile.client,
      );
      final profileClientId = innerTubeClientIdFor(profileClientName);
      final attemptStopwatch = Stopwatch()..start();
      final attemptResult = await _resolveWithRetries(
        trimmedId,
        profile: profile,
        requireWatchPage: requireWatchPage,
        quality: quality,
        avoidCodecs: failedCodecs,
        enforceFormat: enforceFormat,
        preferredMime: preferredMime,
        preferredCodec: preferredCodec,
        isCancelled: isCancelled,
      );
      attemptStopwatch.stop();

      if (isCancelled?.call() == true) {
        return _cancelledFailure(trimmedId);
      }

      switch (attemptResult) {
        case Success<YtmPlayableStream>(:final value):
          _streamCache[cacheKey] = value;
          final hasPot = YoutubeExplodeStreamClient._hasNonZeroParam(
            value.uri,
            'pot',
          );
          final itag = value.uri.queryParameters['itag'] ?? '-1';
          _logger.info(
            'YtStreamResolver',
            'Resolved $trimmedId client=${value.clientName} '
                'clientId=${profileClientId ?? "<omitted>"} '
                'itag=$itag hasPot=$hasPot '
                'codec=${value.codec.name} '
                'bitrateKbps=${value.bitrateKbps} '
                'mime=${value.mimeType ?? "<none>"} '
                'clen=${value.contentLength ?? 0} '
                'isHls=${value.isHls} '
                'elapsedMs=${attemptStopwatch.elapsedMilliseconds} '
                'hasArtist=${value.artist != null && value.artist!.isNotEmpty} '
                'durationMs=${value.durationMs ?? 0} '
                'url=${AppLogger.sanitizeUrlForLog(value.uri)}',
          );
          return Result.success(value);
        case FailureResult<YtmPlayableStream>(:final failure):
          lastFailure = failure;
          if (failure is NetworkFailure &&
              (failure.isOffline ||
                  (failure.cause != null &&
                      isConnectTimeoutError(failure.cause!)))) {
            _logger.warning(
              'YtStreamResolver',
              '${failure.isOffline ? "Offline/DNS" : "Connect timeout"} '
                  'failure on client=${profile.name} for $trimmedId; '
                  'fast-failing without cycling remaining clients or WebView '
                  'bridge.',
            );
            return Result.failure(failure);
          }
          _logger.warning(
            'YtStreamResolver',
            'Client ${profile.name} failed for $trimmedId '
                'clientId=${profileClientId ?? "<omitted>"} '
                'elapsedMs=${attemptStopwatch.elapsedMilliseconds}: '
                '${failure.message}',
          );
      }
    }

    if (isCancelled?.call() == true) {
      return _cancelledFailure(trimmedId);
    }

    if (!excludeFailedClients || !failedClients.contains('webViewEmbed')) {
      final fallbackBridge = await _tryResolveViaBridge(trimmedId);
      if (isCancelled?.call() == true) {
        return _cancelledFailure(trimmedId);
      }
      if (fallbackBridge != null) {
        if (!enforceFormat ||
            _matchesPreservedFormat(
              mimeType: fallbackBridge.mimeType,
              codec: fallbackBridge.codec,
              preferredMime: preferredMime,
              preferredCodec: preferredCodec,
            )) {
          _streamCache[cacheKey] = fallbackBridge;
          _logger.info(
            'YtStreamResolver',
            'Resolved $trimmedId via fallback webViewEmbed '
                'codec=${fallbackBridge.codec.name} '
                'mime=${fallbackBridge.mimeType ?? "<none>"} '
                'clen=${fallbackBridge.contentLength ?? 0} '
                'url=${AppLogger.sanitizeUrlForLog(fallbackBridge.uri)}',
          );
          return Result.success(fallbackBridge);
        }
        _logger.warning(
          'YtStreamResolver',
          'Skipping incompatible fallback webViewEmbed for $trimmedId: '
              'got mime=${fallbackBridge.mimeType ?? "<none>"} '
              'codec=${fallbackBridge.codec.name}, '
              'expected mime=${preferredMime ?? "<any>"} '
              'codec=${preferredCodec?.name ?? "<any>"}',
        );
      }
    }

    _logger.warning(
      'YtStreamResolver',
      'All stream clients failed for $trimmedId: '
          '${lastFailure?.message ?? "no audio stream"}',
    );
    return Result.failure(
      lastFailure ??
          const StreamUnavailableFailure(
            'No playable audio stream was found for this track.',
            reason: StreamFailureReason.noAudioStream,
          ),
    );
  }

  Future<YtmPlayableStream?> _tryResolveViaBridge(String videoId) async {
    final bridge = _sessionBridge;
    if (bridge == null) return null;
    final existing = _inFlightEmbedBridge[videoId];
    if (existing != null) {
      _logger.debug(
        'YtStreamResolver',
        'Joining in-flight WebView session bridge call for $videoId.',
      );
      return existing;
    }
    final cooldownUntil = _embedBridgeCooldownUntil;
    if (cooldownUntil != null && _clock().isBefore(cooldownUntil)) {
      _logger.debug(
        'YtStreamResolver',
        'WebView session bridge skipped for $videoId (cooldown until '
            '${cooldownUntil.toUtc().toIso8601String()}).',
      );
      return null;
    }
    final future = _invokeResolveViaBridge(bridge, videoId);
    _inFlightEmbedBridge[videoId] = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightEmbedBridge[videoId], future)) {
        _inFlightEmbedBridge.remove(videoId);
      }
    }
  }

  Future<YtmPlayableStream?> _invokeResolveViaBridge(
    YouTubeSessionBridge bridge,
    String videoId,
  ) async {
    try {
      _logger.debug(
        'YtStreamResolver',
        'Invoking WebView session bridge for $videoId.',
      );
      final resolved = await bridge.resolveEmbedStream(videoId);
      if (resolved == null) {
        _embedBridgeCooldownUntil = _clock().add(embedBridgeCooldown);
        _logger.debug(
          'YtStreamResolver',
          'WebView session bridge returned null for $videoId; entering '
              'cooldown for ${embedBridgeCooldown.inSeconds}s.',
        );
        return null;
      }
      _embedBridgeCooldownUntil = null;
      final expiresAtMs = _parseExpiresAtEpochMs(resolved.uri);
      return YtmPlayableStream(
        uri: resolved.uri,
        codec: resolved.codec,
        bitrateKbps: 128,
        clientName: 'webViewEmbed',
        expiresAtEpochMs: expiresAtMs,
        headers: <String, String>{
          if (resolved.userAgent != null && resolved.userAgent!.isNotEmpty)
            'User-Agent': resolved.userAgent!,
          'Origin': 'https://www.youtube.com',
          'Referer': 'https://www.youtube.com/',
        },
        isHls: false,
        contentLength: resolved.contentLength,
        mimeType: resolved.mimeType,
      );
    } catch (error, stack) {
      _embedBridgeCooldownUntil = _clock().add(embedBridgeCooldown);
      _logger.warning(
        'YtStreamResolver',
        'WebView session bridge threw for $videoId (entering cooldown for '
            '${embedBridgeCooldown.inSeconds}s): $error',
        error: error,
        stackTrace: stack,
      );
      return null;
    }
  }

  /// Fetches video description metadata without triggering stream resolution.
  Future<String?> fetchDescription(String videoId) async {
    try {
      return await _client.fetchVideoDescription(videoId);
    } catch (error, stack) {
      _logger.warning(
        'YtStreamResolver',
        'Failed to fetch description for $videoId: $error '
            '(topFrame=${_compactStackFrame(stack)})',
        error: error,
      );
      return null;
    }
  }

  /// Clears all cached short-lived stream URLs and failure tracking.
  void clearCache() {
    _streamCache.clear();
    _failedClientsByVideo.clear();
    _failedCodecsByVideo.clear();
    _embedBridgeCooldownUntil = null;
  }

  /// Disposes the underlying stream manifest client.
  void dispose() {
    clearCache();
    _client.close();
  }

  Future<Result<YtmPlayableStream>> _resolveWithRetries(
    String videoId, {
    required YtClientProfile profile,
    required bool requireWatchPage,
    required AudioQualityPreference quality,
    required Set<AudioCodec> avoidCodecs,
    required bool enforceFormat,
    required String? preferredMime,
    required AudioCodec? preferredCodec,
    bool Function()? isCancelled,
  }) async {
    final maxAttempts = _retryBackoff.length + 1;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (isCancelled?.call() == true) {
        return _cancelledFailure(videoId);
      }
      try {
        final candidates = await _client.fetchAudioStreams(
          videoId,
          client: profile.client,
          requireWatchPage: requireWatchPage,
          isCancelled: isCancelled,
        );
        if (candidates.isEmpty) {
          return const Result.failure(
            StreamUnavailableFailure(
              'No audio-only streams were returned for this track.',
              reason: StreamFailureReason.noAudioStream,
            ),
          );
        }

        final selected = _selectCandidate(
          candidates,
          quality: quality,
          avoidCodecs: avoidCodecs,
          enforceFormat: enforceFormat,
          preferredMime: preferredMime,
          preferredCodec: preferredCodec,
        );
        if (selected == null) {
          return const Result.failure(
            StreamUnavailableFailure(
              'No matching audio stream container/codec was returned for this track.',
              reason: StreamFailureReason.noAudioStream,
            ),
          );
        }
        final expiresAtMs = _parseExpiresAtEpochMs(selected.uri);
        return Result.success(
          YtmPlayableStream(
            uri: selected.uri,
            codec: selected.codec,
            bitrateKbps: selected.bitrateKbps,
            clientName: profile.name,
            expiresAtEpochMs: expiresAtMs,
            headers: selected.headers,
            isHls: selected.isHls,
            contentLength: selected.contentLength,
            mimeType: selected.mimeType,
            artist: selected.artist,
            durationMs: selected.durationMs,
          ),
        );
      } catch (error, stack) {
        final isOffline = isOfflineOrDnsError(error);
        final isConnectTimeout = isConnectTimeoutError(error);
        final mapped = isOffline
            ? NetworkFailure(
                'Network is unreachable while resolving audio stream.',
                isOffline: true,
                cause: error,
              )
            : mapExtractionError(error);
        final isTransient =
            !isOffline &&
            !isConnectTimeout &&
            (mapped is NetworkFailure ||
                error is TransientFailureException ||
                error is RequestLimitExceededException);

        final reasonText = mapped is StreamUnavailableFailure
            ? ' reason=${mapped.reason.name}'
            : '';
        final isFinalNonOfflineFailure =
            !isOffline && (!isTransient || attempt >= _retryBackoff.length);
        _logger.warning(
          'YtStreamResolver',
          'Attempt ${attempt + 1}/$maxAttempts failed for $videoId '
              'client=${profile.name} mapped=${mapped.runtimeType}$reasonText '
              'transient=$isTransient offline=$isOffline: $error'
              '${isFinalNonOfflineFailure ? '' : ' (topFrame=${_compactStackFrame(stack)})'}',
          error: error,
          stackTrace: isFinalNonOfflineFailure ? stack : null,
        );

        if (!isTransient || attempt >= _retryBackoff.length) {
          return Result.failure(mapped);
        }
        if (isCancelled?.call() == true) {
          return _cancelledFailure(videoId);
        }
        final delay = _retryBackoff[attempt];
        _logger.debug(
          'YtStreamResolver',
          'Retrying $videoId (${profile.name}) in ${delay.inMilliseconds}ms.',
        );
        await _delay(delay);
      }
    }

    return const Result.failure(
      StreamUnavailableFailure(
        'Could not resolve audio stream.',
        reason: StreamFailureReason.noAudioStream,
      ),
    );
  }

  YtAudioCandidate? _selectCandidate(
    List<YtAudioCandidate> candidates, {
    required AudioQualityPreference quality,
    Set<AudioCodec> avoidCodecs = const <AudioCodec>{},
    bool enforceFormat = false,
    String? preferredMime,
    AudioCodec? preferredCodec,
  }) {
    final List<YtAudioCandidate> pool;
    if (enforceFormat) {
      final matching = candidates
          .where(
            (YtAudioCandidate c) => _matchesPreservedFormat(
              mimeType: c.mimeType,
              codec: c.codec,
              preferredMime: preferredMime,
              preferredCodec: preferredCodec,
            ),
          )
          .toList(growable: false);
      if (matching.isEmpty) {
        return null;
      }
      pool = matching;
    } else {
      final preferred = candidates
          .where((YtAudioCandidate c) => !avoidCodecs.contains(c.codec))
          .toList(growable: false);
      pool = preferred.isNotEmpty ? preferred : candidates;
    }
    final sorted = List<YtAudioCandidate>.of(pool)
      ..sort((YtAudioCandidate a, YtAudioCandidate b) {
        return a.bitrateKbps.compareTo(b.bitrateKbps);
      });

    switch (quality) {
      case AudioQualityPreference.low:
        return sorted.first;
      case AudioQualityPreference.medium:
        final underCap = sorted
            .where((YtAudioCandidate c) => c.bitrateKbps <= 140)
            .toList(growable: false);
        if (underCap.isNotEmpty) {
          return underCap.last;
        }
        return sorted[sorted.length ~/ 2];
      case AudioQualityPreference.high:
      case AudioQualityPreference.lossless:
        return sorted.last;
    }
  }

  static String? _normalizeMimeType(String? rawMime) {
    if (rawMime == null) return null;
    final clean = rawMime.split(';').first.trim().toLowerCase();
    return clean.isEmpty ? null : clean;
  }

  static bool _matchesPreservedFormat({
    required String? mimeType,
    required AudioCodec codec,
    required String? preferredMime,
    required AudioCodec? preferredCodec,
  }) {
    final normalizedCandidateMime = _normalizeMimeType(mimeType);
    if (preferredMime != null) {
      if (normalizedCandidateMime != null) {
        return normalizedCandidateMime == preferredMime;
      }
      if (preferredCodec != null) {
        return codec == preferredCodec;
      }
      return false;
    }
    if (preferredCodec != null) {
      return codec == preferredCodec;
    }
    return true;
  }

  int? _parseExpiresAtEpochMs(Uri uri) {
    final raw = uri.queryParameters['expire'];
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final seconds = int.tryParse(raw);
    if (seconds == null || seconds <= 0) {
      return null;
    }
    return seconds * 1000;
  }

  /// Returns `true` when [error] represents a DNS resolution failure or
  /// unreachable network (`errno = 7`, `errno = 101`, `Failed host lookup`,
  /// or `Network is unreachable`).
  static bool isOfflineOrDnsError(Object error) {
    if (error is SocketException) {
      final code = error.osError?.errorCode;
      if (code == 7 || code == 101) {
        return true;
      }
    }
    final text = error.toString().toLowerCase();
    return text.contains('failed host lookup') ||
        text.contains('network is unreachable') ||
        text.contains('no address associated with hostname') ||
        text.contains('errno = 7') ||
        text.contains('errno = 101');
  }

  /// Returns `true` when [error] represents a TCP connect or request timeout
  /// contacting the streaming host.
  static bool isConnectTimeoutError(Object error) {
    if (error is TimeoutException) {
      return true;
    }
    if (error is SocketException || error is http.ClientException) {
      final text = error.toString().toLowerCase();
      return text.contains('connection timed out') ||
          text.contains('timed out');
    }
    return false;
  }

  /// Maps raw extraction, HTTP, and parser exceptions into Orbitune's sealed
  /// [AppFailure] hierarchy.
  static AppFailure mapExtractionError(Object error) {
    if (isOfflineOrDnsError(error)) {
      return NetworkFailure(
        'Network is unreachable while resolving audio stream.',
        isOffline: true,
        cause: error,
      );
    }

    final text = error.toString().toLowerCase();

    if (error is SocketException ||
        error is TimeoutException ||
        error is http.ClientException) {
      return NetworkFailure(
        'Network error while resolving audio stream.',
        cause: error,
      );
    }

    if (error is VideoUnavailableException) {
      return StreamUnavailableFailure(
        'This video or track is unavailable or was deleted.',
        reason: StreamFailureReason.deleted,
        cause: error,
      );
    }

    if (error is VideoRequiresPurchaseException ||
        error is VideoUnplayableException) {
      return StreamUnavailableFailure(
        'No playable audio stream was found for this track.',
        reason: StreamFailureReason.noAudioStream,
        cause: error,
      );
    }

    if (error is RequestLimitExceededException ||
        text.contains('403') ||
        text.contains('sabr') ||
        text.contains('forbidden')) {
      return StreamUnavailableFailure(
        'Audio stream blocked by server (HTTP 403 / SABR).',
        reason: StreamFailureReason.forbiddenOrSabr,
        cause: error,
      );
    }

    if (error is TransientFailureException) {
      return NetworkFailure(
        'Temporary error contacting streaming servers.',
        cause: error,
      );
    }

    if (error is FatalFailureException ||
        error is FormatException ||
        error is TypeError ||
        error is RangeError ||
        error is SearchItemSectionException) {
      return StreamUnavailableFailure(
        'Streaming source metadata changed while reading stream.',
        reason: StreamFailureReason.interfaceChanged,
        cause: error,
      );
    }

    if (text.contains('deleted') || text.contains('removed')) {
      return StreamUnavailableFailure(
        'This track has been deleted.',
        reason: StreamFailureReason.deleted,
        cause: error,
      );
    }
    if (error is YoutubeExplodeException) {
      return StreamUnavailableFailure(
        'Stream extraction failed.',
        reason: StreamFailureReason.noAudioStream,
        cause: error,
      );
    }

    return StreamUnavailableFailure(
      'Audio stream is currently unavailable.',
      reason: StreamFailureReason.noAudioStream,
      cause: error,
    );
  }
}

String _compactStackFrame(StackTrace stack) {
  final text = stack.toString();
  for (final rawLine in text.split('\n')) {
    final line = rawLine.trim();
    if (line.isNotEmpty) {
      return line;
    }
  }
  return '<empty>';
}
