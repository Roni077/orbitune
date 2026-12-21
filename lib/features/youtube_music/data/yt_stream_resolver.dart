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
    this.contentLength,
    this.mimeType,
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
  });

  /// Fetches optional plain-text video description metadata for [videoId].
  Future<String?> fetchVideoDescription(String videoId);

  /// Releases underlying HTTP resources.
  void close();
}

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
  }) {
    final resolvedHttpClient =
        httpClient ?? (explode == null ? OrbituneYoutubeHttpClient() : null);
    _directHttpClient = resolvedHttpClient;
    _explode = explode ?? YoutubeExplode(httpClient: resolvedHttpClient);
  }

  late final YoutubeExplode _explode;
  late final OrbituneYoutubeHttpClient? _directHttpClient;
  final YouTubeSessionBridge? _sessionBridge;

  /// Whether to run a blocking pre-flight `Range: bytes=0-1023` reachability
  /// probe on direct InnerTube candidates before returning them.
  ///
  /// Defaults to `false` so playback starts immediately and
  /// `BoundedRangeAudioSource` handles any HTTP `403`/`410` transparently.
  final bool verifyReachability;
  String? _cachedVisitorData;

  @override
  Future<List<YtAudioCandidate>> fetchAudioStreams(
    String videoId, {
    required YoutubeApiClient client,
    required bool requireWatchPage,
  }) async {
    final clientHeaders = _headersForClient(client);
    Object? manifestError;
    StackTrace? manifestStack;

    if (_directHttpClient != null) {
      final directCandidates = await _fetchDirectInnerTubeStreams(
        videoId,
        client: client,
        clientHeaders: clientHeaders,
      );
      if (directCandidates.isNotEmpty) {
        return directCandidates;
      }
    }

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
          ),
        );
      }
    }

    return candidates;
  }

  Future<String?> _ensureVisitorData(
    OrbituneYoutubeHttpClient httpClient,
  ) async {
    if (_cachedVisitorData != null && _cachedVisitorData!.isNotEmpty) {
      return _cachedVisitorData;
    }

    final bridge = _sessionBridge;
    if (bridge != null) {
      final session = await bridge.getSessionContext();
      final fromBridge = session?.visitorData?.trim();
      if (fromBridge != null && fromBridge.isNotEmpty) {
        _cachedVisitorData = fromBridge;
        return fromBridge;
      }
    }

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
          return value;
        }
      }
    } catch (_) {
      // Ignore visitorData fetch failures and continue without it.
    }
    return null;
  }

  /// Direct InnerTube `/player` extraction parsing un-ciphered audio streams
  /// and verifying playability via bounded `Range: bytes=0-1023` probes
  /// (avoiding `HEAD`, which `googlevideo.com` rejects with HTTP `403`).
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
      final visitorData = await _ensureVisitorData(httpClient);
      final unrestricted = YtStreamResolver.unrestrictedClient(
        client,
        visitorData: visitorData,
      );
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
        if (visitorData != null && visitorData.isNotEmpty)
          'X-Goog-Visitor-Id': visitorData,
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

      String? videoArtist;
      int? videoDurationMs;
      final videoDetails = decoded['videoDetails'];
      if (videoDetails is Map) {
        final author = videoDetails['author']?.toString().trim();
        if (author != null && author.isNotEmpty) {
          videoArtist = author;
        }
        final lengthSec = int.tryParse(
          videoDetails['lengthSeconds']?.toString() ?? '',
        );
        if (lengthSec != null && lengthSec > 0) {
          videoDurationMs = lengthSec * 1000;
        }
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
          final contentLength =
              int.tryParse(item['contentLength']?.toString() ?? '') ??
              int.tryParse(uri.queryParameters['clen'] ?? '');
          final cleanMime = mimeType.split(';').first.trim().toLowerCase();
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
              contentLength: contentLength,
              mimeType: cleanMime.isNotEmpty ? cleanMime : null,
              artist: videoArtist,
              durationMs: videoDurationMs,
            ),
          );
        }
      }

      if (candidates.isNotEmpty) {
        if (!verifyReachability) {
          return candidates;
        }
        final verified = await _filterRangeReachable(
          httpClient,
          candidates,
          clientHeaders,
        );
        if (verified.isNotEmpty) {
          return verified;
        }
        return const <YtAudioCandidate>[];
      }

      final hlsUrl = streamingData['hlsManifestUrl']?.toString();
      if (hlsUrl != null && hlsUrl.isNotEmpty) {
        final uri = Uri.tryParse(hlsUrl);
        if (uri != null &&
            StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
          return <YtAudioCandidate>[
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
          ];
        }
      }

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
          final contentLength =
              int.tryParse(item['contentLength']?.toString() ?? '') ??
              int.tryParse(uri.queryParameters['clen'] ?? '');
          final cleanMime = mimeType.split(';').first.trim().toLowerCase();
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
              artist: videoArtist,
              durationMs: videoDurationMs,
            ),
          );
        }
      }

      if (candidates.isNotEmpty) {
        if (!verifyReachability) {
          return candidates;
        }
        return _filterRangeReachable(httpClient, candidates, clientHeaders);
      }

      return const <YtAudioCandidate>[];
    } catch (_) {
      return const <YtAudioCandidate>[];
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
    try {
      final request = http.Request('GET', probeTarget.uri)
        ..headers.addAll(headers)
        ..headers[HttpHeaders.rangeHeader] = 'bytes=0-1023'
        ..headers[HttpHeaders.acceptEncodingHeader] = 'identity';
      final response = await httpClient
          .send(request)
          .timeout(const Duration(seconds: 5));
      await response.stream.drain<void>();
      if (response.statusCode == HttpStatus.ok ||
          response.statusCode == HttpStatus.partialContent) {
        return candidates;
      }
      return const <YtAudioCandidate>[];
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
      for (final entry in client.headers.entries)
        entry.key: entry.value.toString(),
    };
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
/// unrestricted multi-client fallbacks (`visionOs -> android -> tv -> ios ->
/// mweb -> mediaConnect -> androidVr -> androidSdkless` + Android WebView
/// fallback), failed-client/codec rotation across retries, exponential backoff,
/// request deduplication, URL expiry caching, and exhaustive error mapping.
final class YtStreamResolver {
  /// Creates a [YtStreamResolver].
  YtStreamResolver({
    required this._client,
    required this._logger,
    this._sessionBridge,
    DateTime Function()? clock,
    Future<void> Function(Duration)? delay,
    List<YtClientProfile>? clientProfiles,
  }) : _clock = clock ?? DateTime.now,
       _delay = delay ?? Future<void>.delayed,
       _profiles =
           clientProfiles ??
           <YtClientProfile>[
             (name: 'visionOs', client: unrestrictedClient(_visionOsClient)),
             (name: 'android', client: unrestrictedClient(_androidClient)),
             (name: 'tv', client: unrestrictedClient(YoutubeApiClient.tv)),
             (name: 'ios', client: unrestrictedClient(YoutubeApiClient.ios)),
             (name: 'mweb', client: unrestrictedClient(YoutubeApiClient.mweb)),
             (
               name: 'mediaConnect',
               client: unrestrictedClient(YoutubeApiClient.mediaConnect),
             ),
             (name: 'androidVr', client: unrestrictedClient(_androidVrClient)),
             (
               name: 'androidSdkless',
               client: unrestrictedClient(YoutubeApiClient.androidSdkless),
             ),
           ];

  /// 2026 primary tokenless `VISIONOS` 1.02 profile (`RealityDevice17,1`).
  static const YoutubeApiClient _visionOsClient = YoutubeApiClient(
    <String, dynamic>{
      'context': <String, dynamic>{
        'client': <String, dynamic>{
          'clientName': 'VISIONOS',
          'clientVersion': '1.02',
          'deviceMake': 'Apple',
          'deviceModel': 'RealityDevice17,1',
          'userAgent':
              'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) '
              'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 '
              'Safari/605.1.15',
          'osName': 'visionOS',
          'osVersion': '26.5.23O471',
          'hl': 'en',
          'timeZone': 'UTC',
          'utcOffsetMinutes': 0,
        },
      },
    },
    'https://www.youtube.com/youtubei/v1/player?prettyPrint=false',
  );

  /// Updated 2026 `ANDROID` 21.26.364 profile.
  static const YoutubeApiClient
  _androidClient = YoutubeApiClient(<String, dynamic>{
    'context': <String, dynamic>{
      'client': <String, dynamic>{
        'clientName': 'ANDROID',
        'clientVersion': '21.26.364',
        'androidSdkVersion': 30,
        'userAgent':
            'com.google.android.youtube/21.26.364 (Linux; U; Android 11) gzip',
        'hl': 'en',
        'timeZone': 'UTC',
        'utcOffsetMinutes': 0,
      },
    },
  }, 'https://www.youtube.com/youtubei/v1/player?prettyPrint=false');

  /// Legacy `ANDROID_VR` 1.66.20 profile retained as fallback.
  static const YoutubeApiClient
  _androidVrClient = YoutubeApiClient(<String, dynamic>{
    'context': <String, dynamic>{
      'client': <String, dynamic>{
        'clientName': 'ANDROID_VR',
        'clientVersion': '1.66.20',
        'deviceMake': 'Oculus',
        'deviceModel': 'Quest 3',
        'osVersion': '12L',
        'osName': 'Android',
        'androidSdkVersion': 32,
        'userAgent':
            'com.google.android.apps.youtube.vr.oculus/1.66.20 '
            '(Linux; U; Android 12L; eureka-user Build/SQ3A.220605.009.A1) gzip',
        'hl': 'en',
        'timeZone': 'UTC',
        'utcOffsetMinutes': 0,
      },
    },
  }, 'https://www.youtube.com/youtubei/v1/player?prettyPrint=false');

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
    invalidate(trimmedId);
  }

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
      preferBridge: forceRefresh,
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
    required bool preferBridge,
  }) async {
    AppFailure? lastFailure;
    final failedClients = _failedClientsByVideo[trimmedId] ?? const <String>{};
    final failedCodecs =
        _failedCodecsByVideo[trimmedId] ?? const <AudioCodec>{};

    // On mid-stream 403 / reconnect after InnerTube failures, try WebView
    // BotGuard session capture first if available.
    if (preferBridge &&
        failedClients.isNotEmpty &&
        !failedClients.contains('webViewEmbed')) {
      final bridgeStream = await _tryResolveViaBridge(trimmedId);
      if (bridgeStream != null) {
        _streamCache[cacheKey] = bridgeStream;
        return Result.success(bridgeStream);
      }
    }

    final orderedProfiles = <YtClientProfile>[
      for (final profile in _profiles)
        if (!failedClients.contains(profile.name)) profile,
      for (final profile in _profiles)
        if (failedClients.contains(profile.name)) profile,
    ];

    for (final profile in orderedProfiles) {
      final requireWatchPage = profile.name == 'tv' || profile.name == 'safari';
      final attemptResult = await _resolveWithRetries(
        trimmedId,
        profile: profile,
        requireWatchPage: requireWatchPage,
        quality: quality,
        avoidCodecs: failedCodecs,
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

    final fallbackBridge = await _tryResolveViaBridge(trimmedId);
    if (fallbackBridge != null) {
      _streamCache[cacheKey] = fallbackBridge;
      return Result.success(fallbackBridge);
    }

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
    try {
      final resolved = await bridge.resolveEmbedStream(videoId);
      if (resolved == null) return null;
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
    } catch (_) {
      return null;
    }
  }

  /// Fetches video description metadata without triggering stream resolution.
  Future<String?> fetchDescription(String videoId) async {
    try {
      return await _client.fetchVideoDescription(videoId);
    } catch (_) {
      return null;
    }
  }

  /// Clears all cached short-lived stream URLs and failure tracking.
  void clearCache() {
    _streamCache.clear();
    _failedClientsByVideo.clear();
    _failedCodecsByVideo.clear();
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

        final selected = _selectCandidate(
          candidates,
          quality: quality,
          avoidCodecs: avoidCodecs,
        );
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
    Set<AudioCodec> avoidCodecs = const <AudioCodec>{},
  }) {
    final preferred = candidates
        .where((YtAudioCandidate c) => !avoidCodecs.contains(c.codec))
        .toList(growable: false);
    final pool = preferred.isNotEmpty ? preferred : candidates;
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
