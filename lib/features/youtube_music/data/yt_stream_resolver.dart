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
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Custom [YoutubeHttpClient] configuring explicit TCP connect timeouts,
/// per-request read timeouts, automatic decompression, and redirect limits.
final class OrbituneYoutubeHttpClient extends YoutubeHttpClient {
  /// Creates an [OrbituneYoutubeHttpClient].
  OrbituneYoutubeHttpClient({
    Duration connectTimeout = const Duration(seconds: 6),
    this.requestTimeout = AppConstants.streamRequestTimeout,
  }) : super(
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
}

/// Mockable stream extraction client decoupling `youtube_explode_dart` from
/// retry/fallback/error-mapping logic.
abstract interface class YtStreamManifestClient {
  /// Extracts audio candidates for [videoId] using the specified [client].
  Future<List<YtAudioCandidate>> fetchAudioStreams(
    String videoId, {
    required YoutubeApiClient client,
    required bool requireWatchPage,
  });

  /// Fetches optional plain-text video description metadata for [videoId].
  Future<String?> fetchVideoDescription(String videoId);

  /// Releases underlying HTTP resources.
  void close();
}

/// Production implementation backed by `youtube_explode_dart`'s [YoutubeExplode]
/// with bounded socket/read timeouts, unrestricted client payload flags, and
/// direct InnerTube `/player` fallback extraction.
final class YoutubeExplodeStreamClient implements YtStreamManifestClient {
  /// Creates a [YoutubeExplodeStreamClient].
  YoutubeExplodeStreamClient({
    YoutubeExplode? explode,
    OrbituneYoutubeHttpClient? httpClient,
  }) {
    final resolvedHttpClient =
        httpClient ?? (explode == null ? OrbituneYoutubeHttpClient() : null);
    _directHttpClient = resolvedHttpClient;
    _explode = explode ?? YoutubeExplode(httpClient: resolvedHttpClient);
  }

  late final YoutubeExplode _explode;
  late final OrbituneYoutubeHttpClient? _directHttpClient;

  @override
  Future<List<YtAudioCandidate>> fetchAudioStreams(
    String videoId, {
    required YoutubeApiClient client,
    required bool requireWatchPage,
  }) async {
    final clientHeaders = _headersForClient(client);
    Object? manifestError;
    StackTrace? manifestStack;

    try {
      final manifest = await _explode.videos.streamsClient
          .getManifest(
            videoId,
            ytClients: <YoutubeApiClient>[client],
            requireWatchPage: requireWatchPage,
          )
          .timeout(AppConstants.streamRequestTimeout);

      final candidates = _candidatesFromManifest(
        manifest,
        clientHeaders: clientHeaders,
      );
      if (candidates.isNotEmpty) {
        return candidates;
      }
    } catch (error, stack) {
      manifestError = error;
      manifestStack = stack;
    }

    if (_directHttpClient != null) {
      final fallbackCandidates = await _fetchDirectInnerTubeStreams(
        videoId,
        client: client,
        clientHeaders: clientHeaders,
      );
      if (fallbackCandidates.isNotEmpty) {
        return fallbackCandidates;
      }
    }

    if (manifestError != null && manifestStack != null) {
      Error.throwWithStackTrace(manifestError, manifestStack);
    }
    return const <YtAudioCandidate>[];
  }

  List<YtAudioCandidate> _candidatesFromManifest(
    StreamManifest manifest, {
    required Map<String, String> clientHeaders,
  }) {
    final candidates = <YtAudioCandidate>[];
    for (final AudioOnlyStreamInfo info in manifest.audioOnly) {
      final bitrateKbps = (info.bitrate.bitsPerSecond / 1000).round();
      final codec = _detectAudioCodec(
        containerName: info.container.name,
        audioCodec: info.audioCodec,
        uri: info.url,
      );
      candidates.add(
        YtAudioCandidate(
          uri: info.url,
          codec: codec,
          bitrateKbps: bitrateKbps,
          isHls: false,
          headers: clientHeaders,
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
        candidates.add(
          YtAudioCandidate(
            uri: muxed.url,
            codec: codec,
            bitrateKbps: bitrateKbps,
            isHls: false,
            headers: clientHeaders,
          ),
        );
      }
    }

    return candidates;
  }

  /// Direct InnerTube `/player` fallback extracting un-ciphered stream URLs
  /// when `youtube_explode_dart` rejects playability metadata or `HEAD` probes.
  Future<List<YtAudioCandidate>> _fetchDirectInnerTubeStreams(
    String videoId, {
    required YoutubeApiClient client,
    required Map<String, String> clientHeaders,
  }) async {
    final httpClient = _directHttpClient;
    if (httpClient == null) {
      return const <YtAudioCandidate>[];
    }

    try {
      final unrestricted = YtStreamResolver.unrestrictedClient(client);
      final body = <String, dynamic>{
        ...unrestricted.payload,
        'videoId': videoId,
      };
      final ctx = unrestricted.payload['context'];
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

      final requestHeaders = <String, String>{
        if (userAgent != null && userAgent.trim().isNotEmpty)
          'User-Agent': userAgent.trim(),
        'X-Youtube-Client-Name': ?clientName,
        'X-Youtube-Client-Version': ?clientVersion,
        'Origin': 'https://www.youtube.com',
        'Content-Type': 'application/json',
        for (final entry in unrestricted.headers.entries)
          entry.key: entry.value.toString(),
      };

      final responseText = await httpClient
          .postString(unrestricted.apiUrl, body: body, headers: requestHeaders)
          .timeout(AppConstants.streamRequestTimeout);

      final decoded = jsonDecode(responseText);
      if (decoded is! Map) {
        return const <YtAudioCandidate>[];
      }
      final streamingData = decoded['streamingData'];
      if (streamingData is! Map) {
        return const <YtAudioCandidate>[];
      }

      final candidates = <YtAudioCandidate>[];
      final adaptive = streamingData['adaptiveFormats'];
      if (adaptive is List) {
        for (final item in adaptive) {
          if (item is! Map) continue;
          final mimeType = item['mimeType']?.toString() ?? '';
          if (!mimeType.toLowerCase().startsWith('audio/')) continue;
          final rawUrl = item['url']?.toString();
          if (rawUrl == null || rawUrl.isEmpty) continue;
          final uri = Uri.tryParse(rawUrl);
          if (uri == null ||
              !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
            continue;
          }
          final bitrateBps = (item['bitrate'] as num?)?.toInt() ?? 128000;
          final codec = StreamingFormatDetector.detectFromUri(
            uri,
            mimeType: mimeType,
          );
          candidates.add(
            YtAudioCandidate(
              uri: uri,
              codec: codec,
              bitrateKbps: (bitrateBps / 1000).round(),
              isHls: false,
              headers: clientHeaders,
            ),
          );
        }
      }

      if (candidates.isEmpty) {
        final hlsUrl = streamingData['hlsManifestUrl']?.toString();
        if (hlsUrl != null && hlsUrl.isNotEmpty) {
          final uri = Uri.tryParse(hlsUrl);
          if (uri != null &&
              StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
            candidates.add(
              YtAudioCandidate(
                uri: uri,
                codec: AudioCodec.hls,
                bitrateKbps: 128,
                isHls: true,
                headers: clientHeaders,
              ),
            );
          }
        }
      }

      if (candidates.isEmpty) {
        final formats = streamingData['formats'];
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
            final bitrateBps = (item['bitrate'] as num?)?.toInt() ?? 128000;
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
              ),
            );
          }
        }
      }

      return candidates;
    } catch (_) {
      return const <YtAudioCandidate>[];
    }
  }

  Map<String, String> _headersForClient(YoutubeApiClient client) {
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
    final headers = <String, String>{
      'User-Agent':
          ua ??
          YoutubeHttpClient.defaultHeaders['user-agent'] ??
          'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36',
    };
    final origin = client.headers['Origin']?.toString();
    if (origin != null && origin.isNotEmpty) {
      headers['Origin'] = origin;
    }
    final referer = client.headers['Referer']?.toString();
    if (referer != null && referer.isNotEmpty) {
      headers['Referer'] = referer;
    }
    return headers;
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
/// unrestricted multi-client fallbacks (`androidVr -> tv -> androidSdkless ->
/// ios -> mweb -> androidMusic -> mediaConnect`), exponential backoff retry,
/// request deduplication, URL expiry caching, and exhaustive error mapping.
final class YtStreamResolver {
  /// Creates a [YtStreamResolver].
  YtStreamResolver({
    required this._client,
    required this._logger,
    DateTime Function()? clock,
    Future<void> Function(Duration)? delay,
    List<YtClientProfile>? clientProfiles,
  }) : _clock = clock ?? DateTime.now,
       _delay = delay ?? Future<void>.delayed,
       _profiles =
           clientProfiles ??
           <YtClientProfile>[
             (
               name: 'androidVr',
               client: unrestrictedClient(YoutubeApiClient.androidVr),
             ),
             (name: 'tv', client: unrestrictedClient(YoutubeApiClient.tv)),
             (
               name: 'androidSdkless',
               client: unrestrictedClient(YoutubeApiClient.androidSdkless),
             ),
             (name: 'ios', client: unrestrictedClient(YoutubeApiClient.ios)),
             (name: 'mweb', client: unrestrictedClient(YoutubeApiClient.mweb)),
             (
               name: 'androidMusic',
               client: unrestrictedClient(YoutubeApiClient.androidMusic),
             ),
             (
               name: 'mediaConnect',
               client: unrestrictedClient(YoutubeApiClient.mediaConnect),
             ),
           ];

  /// Clones [base] with `contentCheckOk: true`, `racyCheckOk: true`, and
  /// `context.user.lockedSafetyMode: false` so age/content gates are bypassed
  /// wherever supported by the upstream client.
  static YoutubeApiClient unrestrictedClient(YoutubeApiClient base) {
    final payload = Map<String, dynamic>.from(base.payload);
    final rawContext = payload['context'];
    final context = rawContext is Map
        ? Map<String, dynamic>.from(rawContext)
        : <String, dynamic>{};
    final rawUser = context['user'];
    final user = rawUser is Map
        ? Map<String, dynamic>.from(rawUser)
        : <String, dynamic>{};
    user['lockedSafetyMode'] = false;
    context['user'] = user;
    payload['context'] = context;
    payload['contentCheckOk'] = true;
    payload['racyCheckOk'] = true;
    return YoutubeApiClient(payload, base.apiUrl, headers: base.headers);
  }

  final YtStreamManifestClient _client;
  final AppLogger _logger;
  final DateTime Function() _clock;
  final Future<void> Function(Duration) _delay;
  final List<YtClientProfile> _profiles;

  final Map<String, YtmPlayableStream> _streamCache =
      <String, YtmPlayableStream>{};
  final Map<String, Future<Result<YtmPlayableStream>>> _inFlight =
      <String, Future<Result<YtmPlayableStream>>>{};

  static const List<Duration> _retryBackoff = <Duration>[
    Duration(milliseconds: 350),
  ];

  /// Resolves a playable audio stream for [videoId] honoring [quality].
  ///
  /// Set [forceRefresh] to bypass any cached stream URL (e.g., after HTTP 403).
  Future<Result<YtmPlayableStream>> resolvePlayableStream(
    String videoId, {
    required AudioQualityPreference quality,
    bool forceRefresh = false,
  }) async {
    final trimmedId = videoId.trim();
    if (trimmedId.isEmpty) {
      return const Result.failure(
        ValidationFailure('Missing stream track identifier.'),
      );
    }

    final cacheKey = '${trimmedId}_${quality.name}';
    if (forceRefresh) {
      _streamCache.remove(cacheKey);
    } else {
      final nowMs = _clock().millisecondsSinceEpoch;
      final cached = _streamCache[cacheKey];
      if (cached != null &&
          !cached.isExpiredAt(
            nowMs,
            safetyMargin: AppConstants.streamUrlSafetyMargin,
          )) {
        return Result.success(cached);
      }
    }

    final existing = _inFlight[cacheKey];
    if (existing != null) {
      return existing;
    }

    final future = _resolveAcrossProfiles(
      trimmedId,
      cacheKey: cacheKey,
      quality: quality,
    );
    _inFlight[cacheKey] = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlight[cacheKey], future)) {
        _inFlight.remove(cacheKey);
      }
    }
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
  }) async {
    AppFailure? lastFailure;

    for (final profile in _profiles) {
      final requireWatchPage = profile.name == 'tv' || profile.name == 'safari';
      final attemptResult = await _resolveWithRetries(
        trimmedId,
        profile: profile,
        requireWatchPage: requireWatchPage,
        quality: quality,
      );

      switch (attemptResult) {
        case Success<YtmPlayableStream>(:final value):
          _streamCache[cacheKey] = value;
          return Result.success(value);
        case FailureResult<YtmPlayableStream>(:final failure):
          lastFailure = failure;
          _logger.warning(
            'YtStreamResolver',
            'Client ${profile.name} failed for $trimmedId: ${failure.message}',
          );
      }
    }

    return Result.failure(
      lastFailure ??
          const StreamUnavailableFailure(
            'No playable audio stream was found for this track.',
            reason: StreamFailureReason.noAudioStream,
          ),
    );
  }

  /// Fetches video description metadata without triggering stream resolution.
  Future<String?> fetchDescription(String videoId) async {
    try {
      return await _client.fetchVideoDescription(videoId);
    } catch (_) {
      return null;
    }
  }

  /// Clears all cached short-lived stream URLs.
  void clearCache() {
    _streamCache.clear();
  }

  /// Disposes the underlying stream manifest client.
  void dispose() {
    _streamCache.clear();
    _client.close();
  }

  Future<Result<YtmPlayableStream>> _resolveWithRetries(
    String videoId, {
    required YtClientProfile profile,
    required bool requireWatchPage,
    required AudioQualityPreference quality,
  }) async {
    final maxAttempts = _retryBackoff.length + 1;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      try {
        final candidates = await _client.fetchAudioStreams(
          videoId,
          client: profile.client,
          requireWatchPage: requireWatchPage,
        );
        if (candidates.isEmpty) {
          return const Result.failure(
            StreamUnavailableFailure(
              'No audio-only streams were returned for this track.',
              reason: StreamFailureReason.noAudioStream,
            ),
          );
        }

        final selected = _selectCandidate(candidates, quality: quality);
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
          ),
        );
      } catch (error) {
        final mapped = mapExtractionError(error);
        final isTransient =
            mapped is NetworkFailure ||
            error is TransientFailureException ||
            error is RequestLimitExceededException;

        if (!isTransient || attempt >= _retryBackoff.length) {
          return Result.failure(mapped);
        }
        await _delay(_retryBackoff[attempt]);
      }
    }

    return const Result.failure(
      StreamUnavailableFailure(
        'Could not resolve audio stream.',
        reason: StreamFailureReason.noAudioStream,
      ),
    );
  }

  YtAudioCandidate _selectCandidate(
    List<YtAudioCandidate> candidates, {
    required AudioQualityPreference quality,
  }) {
    final sorted = List<YtAudioCandidate>.of(candidates)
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

  /// Maps raw extraction, HTTP, and parser exceptions into Orbitune's sealed
  /// [AppFailure] hierarchy.
  static AppFailure mapExtractionError(Object error) {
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
