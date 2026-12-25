import 'dart:io';

import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/utils/path_utils.dart';
import 'package:orbitune/features/player/data/bounded_range_audio_source.dart';
import 'package:orbitune/features/player/data/streaming_format_detector.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

/// Playable URI and stream metadata resolved for a [Track].
final class ResolvedTrackSource {
  /// Creates a [ResolvedTrackSource].
  const ResolvedTrackSource({
    required this.uri,
    required this.codec,
    this.headers,
    this.isLiveStream = false,
    this.isCacheable = false,
    this.requiresBoundedRanges = false,
    this.contentLength,
    this.mimeType,
    this.clientName,
    this.artist,
    this.durationMs,
    this.onRefreshStream,
  });

  /// Final playable URI (`file://`, `content://`, `http://`, or `https://`).
  final Uri uri;

  /// Detected or declared audio codec/container format.
  final AudioCodec codec;

  /// Optional HTTP headers required by the audio source.
  final Map<String, String>? headers;

  /// Whether the stream represents a continuous live broadcast.
  final bool isLiveStream;

  /// Whether progressive disk caching may safely be used for this stream.
  final bool isCacheable;

  /// Whether upstream CDN requires bounded `Range: bytes=start-end` requests.
  final bool requiresBoundedRanges;

  /// Total byte length (`clen`), when known.
  final int? contentLength;

  /// Upstream MIME type (e.g., `audio/mp4`, `audio/webm`), when known.
  final String? mimeType;

  /// Client profile identifier that resolved this stream, if applicable.
  final String? clientName;

  /// Optional resolved artist/author label for metadata backfill.
  final String? artist;

  /// Optional resolved duration in milliseconds for metadata backfill.
  final int? durationMs;

  /// Optional mid-stream refresh callback when a chunk encounters `403`/`410`.
  final StreamRefreshCallback? onRefreshStream;
}

/// Optional delegate resolved in Phase 3 for lazy stream lookup.
typedef YouTubeStreamResolverDelegate =
    Future<Result<ResolvedTrackSource>> Function(
      Track track,
      AudioQualityPreference quality, {
      bool forceRefresh,
      bool Function()? isCancelled,
    });

/// Resolves a domain [Track] into a concrete playable [ResolvedTrackSource]
/// while enforcing network policies and source separation.
abstract interface class TrackStreamResolver {
  /// Resolves [track] for playback under [quality] and [networkMode].
  Future<Result<ResolvedTrackSource>> resolve(
    Track track, {
    required AudioQualityPreference quality,
    required StreamingNetworkMode networkMode,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  });

  /// Invalidates any cached stream URL for [trackId] so the next resolution
  /// fetches a fresh URL.
  void invalidate(String trackId) {}

  /// Records that a previously resolved [clientName] / [codec] failed during
  /// playback so the next resolution rotates to another client or codec.
  void reportStreamFailure(
    String trackId, {
    String? clientName,
    AudioCodec? codec,
  }) {}
}

/// Default Phase 2 [TrackStreamResolver] supporting local files, downloaded
/// tracks, direct HTTP/HTTPS/HLS/M3U8 URLs, internet radio streams, and an
/// injectable delegate for Phase 3 YouTube Music resolution.
final class DefaultTrackStreamResolver implements TrackStreamResolver {
  /// Creates a [DefaultTrackStreamResolver].
  const DefaultTrackStreamResolver({
    required this._connectivityService,
    this._youTubeDelegate,
    this._onInvalidateTrack,
    this._onReportFailure,
  });

  final NetworkConnectivityService _connectivityService;
  final YouTubeStreamResolverDelegate? _youTubeDelegate;
  final void Function(String trackId)? _onInvalidateTrack;
  final void Function(String trackId, {String? clientName, AudioCodec? codec})?
  _onReportFailure;

  @override
  void invalidate(String trackId) {
    _onInvalidateTrack?.call(trackId);
  }

  @override
  void reportStreamFailure(
    String trackId, {
    String? clientName,
    AudioCodec? codec,
  }) {
    _onReportFailure?.call(trackId, clientName: clientName, codec: codec);
  }

  @override
  Future<Result<ResolvedTrackSource>> resolve(
    Track track, {
    required AudioQualityPreference quality,
    required StreamingNetworkMode networkMode,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    switch (track.sourceType) {
      case TrackSourceType.local:
      case TrackSourceType.download:
        return _resolveLocalOrDownload(track);
      case TrackSourceType.directUrl:
      case TrackSourceType.radio:
        return _resolveDirectRemote(track, networkMode: networkMode);
      case TrackSourceType.youtubeMusic:
        return _resolveYouTubeMusic(
          track,
          quality: quality,
          networkMode: networkMode,
          forceRefresh: forceRefresh,
          isCancelled: isCancelled,
        );
    }
  }

  Future<Result<ResolvedTrackSource>> _resolveLocalOrDownload(
    Track track,
  ) async {
    final rawPath = track.localPath;
    if (rawPath == null || rawPath.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure('Local audio path is missing for this track.'),
      );
    }

    final parsed = Uri.tryParse(rawPath);
    if (parsed != null && parsed.scheme == 'content') {
      final codec = StreamingFormatDetector.detectFromPath(
        rawPath,
        fallback: track.codec,
      );
      return Result.success(
        ResolvedTrackSource(uri: parsed, codec: codec, isLiveStream: false),
      );
    }

    final filePath = parsed != null && parsed.scheme == 'file'
        ? PathUtils.fromUri(parsed)
        : PathUtils.canonicalize(rawPath);
    final file = File(filePath);
    if (!await file.exists()) {
      return const Result.failure(
        ValidationFailure('Local audio file could not be found on disk.'),
      );
    }

    final codec = StreamingFormatDetector.detectFromPath(
      filePath,
      fallback: track.codec,
    );
    return Result.success(
      ResolvedTrackSource(
        uri: PathUtils.toUri(filePath),
        codec: codec,
        isLiveStream: false,
      ),
    );
  }

  Future<Result<ResolvedTrackSource>> _resolveDirectRemote(
    Track track, {
    required StreamingNetworkMode networkMode,
  }) async {
    final policyCheck = await _connectivityService.checkStreamingAllowed(
      networkMode,
      isRemote: true,
    );
    if (policyCheck case FailureResult<void>(:final failure)) {
      return Result.failure(failure);
    }

    final rawUri = track.streamUri;
    if (rawUri == null || rawUri.trim().isEmpty) {
      return const Result.failure(
        ValidationFailure('Stream URL is missing for this track.'),
      );
    }

    final uri = Uri.tryParse(rawUri.trim());
    if (uri == null ||
        !StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme)) {
      return const Result.failure(
        ValidationFailure(
          'Unsupported stream URL. Use an HTTP or HTTPS audio stream.',
        ),
      );
    }

    final codec = StreamingFormatDetector.detectFromUri(
      uri,
      fallback: track.codec,
    );
    final isLive =
        track.isLiveStream || track.sourceType == TrackSourceType.radio;
    final isAdaptive = codec == AudioCodec.hls || codec == AudioCodec.m3u8;

    return Result.success(
      ResolvedTrackSource(
        uri: uri,
        headers: track.headers,
        codec: codec,
        isLiveStream: isLive,
        isCacheable: !isLive && !isAdaptive,
      ),
    );
  }

  Future<Result<ResolvedTrackSource>> _resolveYouTubeMusic(
    Track track, {
    required AudioQualityPreference quality,
    required StreamingNetworkMode networkMode,
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    final policyCheck = await _connectivityService.checkStreamingAllowed(
      networkMode,
      isRemote: true,
    );
    if (policyCheck case FailureResult<void>(:final failure)) {
      return Result.failure(failure);
    }

    final effectiveQuality = networkMode == StreamingNetworkMode.dataSaver
        ? AudioQualityPreference.low
        : quality;

    final existingUri = track.streamUri;
    if (!forceRefresh && existingUri != null && existingUri.isNotEmpty) {
      final uri = Uri.tryParse(existingUri);
      if (uri != null &&
          StreamingFormatDetector.isSupportedRemoteScheme(uri.scheme) &&
          !_isUriExpired(uri)) {
        final codec = StreamingFormatDetector.detectFromUri(
          uri,
          fallback: track.codec,
        );
        final isAdaptive = codec == AudioCodec.hls || codec == AudioCodec.m3u8;
        return Result.success(
          ResolvedTrackSource(
            uri: uri,
            headers: track.headers,
            codec: codec,
            isLiveStream: track.isLiveStream,
            isCacheable: !track.isLiveStream && !isAdaptive,
          ),
        );
      }
    }

    final delegate = _youTubeDelegate;
    if (delegate != null) {
      if (forceRefresh) {
        invalidate(track.id);
        if (track.externalId != null && track.externalId!.isNotEmpty) {
          invalidate(track.externalId!);
        }
      }
      return delegate(
        track,
        effectiveQuality,
        forceRefresh: forceRefresh,
        isCancelled: isCancelled,
      );
    }

    return const Result.failure(
      StreamUnavailableFailure(
        'Online stream resolver is not available.',
        reason: StreamFailureReason.noAudioStream,
      ),
    );
  }

  bool _isUriExpired(Uri uri) {
    final raw = uri.queryParameters['expire'];
    if (raw == null || raw.isEmpty) return false;
    final seconds = int.tryParse(raw);
    if (seconds == null || seconds <= 0) return false;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return nowMs >= (seconds * 1000) - 60000;
  }
}
