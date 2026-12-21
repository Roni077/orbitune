import 'package:just_audio/just_audio.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/features/player/data/bounded_range_audio_source.dart';
import 'package:orbitune/features/player/data/streaming_cache_manager.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

/// Builds `just_audio` [AudioSource] and [AudioLoadConfiguration] instances
/// from Orbitune streaming preferences and [ResolvedTrackSource]s.
final class StreamingSourceBuilder {
  /// Creates a [StreamingSourceBuilder].
  const StreamingSourceBuilder({required this._cacheManager, this._logger});

  final StreamingCacheManager _cacheManager;
  final AppLogger? _logger;

  /// Maps [BufferProfile] to an ExoPlayer / AVPlayer [AudioLoadConfiguration].
  static AudioLoadConfiguration buildLoadConfiguration(BufferProfile profile) {
    return switch (profile) {
      BufferProfile.lowLatency => const AudioLoadConfiguration(
        androidLoadControl: AndroidLoadControl(
          minBufferDuration: Duration(seconds: 15),
          maxBufferDuration: Duration(seconds: 30),
          bufferForPlaybackDuration: Duration(milliseconds: 500),
          bufferForPlaybackAfterRebufferDuration: Duration(milliseconds: 1500),
        ),
        darwinLoadControl: DarwinLoadControl(
          preferredForwardBufferDuration: Duration(seconds: 15),
        ),
      ),
      BufferProfile.balanced => const AudioLoadConfiguration(
        androidLoadControl: AndroidLoadControl(
          minBufferDuration: Duration(seconds: 30),
          maxBufferDuration: Duration(seconds: 60),
          bufferForPlaybackDuration: Duration(milliseconds: 1000),
          bufferForPlaybackAfterRebufferDuration: Duration(seconds: 3),
        ),
        darwinLoadControl: DarwinLoadControl(
          preferredForwardBufferDuration: Duration(seconds: 30),
        ),
      ),
      BufferProfile.highStability => const AudioLoadConfiguration(
        androidLoadControl: AndroidLoadControl(
          minBufferDuration: Duration(seconds: 50),
          maxBufferDuration: Duration(seconds: 90),
          bufferForPlaybackDuration: Duration(seconds: 5),
          bufferForPlaybackAfterRebufferDuration: Duration(seconds: 10),
        ),
        darwinLoadControl: DarwinLoadControl(
          preferredForwardBufferDuration: Duration(seconds: 60),
        ),
      ),
    };
  }

  /// Invalidates any partial/corrupt progressive cache file for [trackId].
  Future<void> invalidateCache(String trackId) =>
      _cacheManager.invalidateTrack(trackId);

  /// Creates an [AudioSource] for [track] and its [resolved] URI, enabling
  /// bounded progressive caching when supported and configured.
  ///
  /// Set [forceBoundedRanges] to override [ResolvedTrackSource.requiresBoundedRanges]
  /// when a direct `AudioSource.uri` stream failed with HTTP `403`, `416`, or
  /// a range error.
  Future<AudioSource> buildAudioSource({
    required Track track,
    required ResolvedTrackSource resolved,
    required int maxCacheSizeMb,
    bool forceBoundedRanges = false,
  }) async {
    final mediaItem = track.toMediaItem();
    final isHttp =
        resolved.uri.scheme == 'http' || resolved.uri.scheme == 'https';
    final useBoundedRanges =
        !resolved.isLiveStream &&
        isHttp &&
        (resolved.requiresBoundedRanges || forceBoundedRanges);

    if (useBoundedRanges) {
      _logger?.info(
        'StreamingSource',
        'Selected transport=boundedRange trackId=${track.id} '
            'forced=$forceBoundedRanges '
            'client=${resolved.clientName ?? "<none>"} '
            'mime=${resolved.mimeType ?? "<none>"} '
            'url=${AppLogger.sanitizeUrlForLog(resolved.uri)}',
      );
      return BoundedRangeAudioSource(
        uri: resolved.uri,
        headers: resolved.headers,
        contentLength: resolved.contentLength,
        mimeType: resolved.mimeType,
        clientName: resolved.clientName,
        onRefreshStream: resolved.onRefreshStream,
        logger: _logger,
        tag: mediaItem,
      );
    }

    if (resolved.isCacheable && maxCacheSizeMb > 0 && isHttp) {
      try {
        await _cacheManager.enforceLimit(maxCacheSizeMb);
        final cacheFile = await _cacheManager.cacheFileFor(
          track.id,
          resolved.uri,
        );
        _logger?.info(
          'StreamingSource',
          'Selected transport=lockCache trackId=${track.id} '
              'client=${resolved.clientName ?? "<none>"} '
              'mime=${resolved.mimeType ?? "<none>"} '
              'url=${AppLogger.sanitizeUrlForLog(resolved.uri)}',
        );
        // ignore: experimental_member_use
        return LockCachingAudioSource(
          resolved.uri,
          headers: resolved.headers,
          cacheFile: cacheFile,
          tag: mediaItem,
        );
      } catch (error, stack) {
        _logger?.warning(
          'StreamingSource',
          'Cache file setup failed for ${track.id}; falling back to direct URI.',
          error: error,
          stackTrace: stack,
        );
      }
    }

    _logger?.info(
      'StreamingSource',
      'Selected transport=directUri trackId=${track.id} '
          'isLive=${resolved.isLiveStream} '
          'client=${resolved.clientName ?? "<none>"} '
          'mime=${resolved.mimeType ?? "<none>"} '
          'url=${AppLogger.sanitizeUrlForLog(resolved.uri)}',
    );
    return AudioSource.uri(
      resolved.uri,
      headers: resolved.headers,
      tag: mediaItem,
    );
  }
}
