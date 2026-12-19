import 'package:just_audio/just_audio.dart';
import 'package:orbitune/features/player/data/bounded_range_audio_source.dart';
import 'package:orbitune/features/player/data/streaming_cache_manager.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';

/// Builds `just_audio` [AudioSource] and [AudioLoadConfiguration] instances
/// from Orbitune streaming preferences and [ResolvedTrackSource]s.
final class StreamingSourceBuilder {
  /// Creates a [StreamingSourceBuilder].
  const StreamingSourceBuilder({required this._cacheManager});

  final StreamingCacheManager _cacheManager;

  /// Maps [BufferProfile] to an ExoPlayer / AVPlayer [AudioLoadConfiguration].
  static AudioLoadConfiguration buildLoadConfiguration(BufferProfile profile) {
    return switch (profile) {
      BufferProfile.lowLatency => const AudioLoadConfiguration(
        androidLoadControl: AndroidLoadControl(
          minBufferDuration: Duration(seconds: 15),
          maxBufferDuration: Duration(seconds: 30),
          bufferForPlaybackDuration: Duration(milliseconds: 1000),
          bufferForPlaybackAfterRebufferDuration: Duration(milliseconds: 2000),
        ),
        darwinLoadControl: DarwinLoadControl(
          preferredForwardBufferDuration: Duration(seconds: 15),
        ),
      ),
      BufferProfile.balanced => const AudioLoadConfiguration(
        androidLoadControl: AndroidLoadControl(
          minBufferDuration: Duration(seconds: 30),
          maxBufferDuration: Duration(seconds: 50),
          bufferForPlaybackDuration: Duration(milliseconds: 2500),
          bufferForPlaybackAfterRebufferDuration: Duration(seconds: 5),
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
  Future<AudioSource> buildAudioSource({
    required Track track,
    required ResolvedTrackSource resolved,
    required int maxCacheSizeMb,
  }) async {
    final mediaItem = track.toMediaItem();

    if (resolved.requiresBoundedRanges &&
        (resolved.uri.scheme == 'http' || resolved.uri.scheme == 'https')) {
      return BoundedRangeAudioSource(
        uri: resolved.uri,
        headers: resolved.headers,
        contentLength: resolved.contentLength,
        mimeType: resolved.mimeType,
        clientName: resolved.clientName,
        onRefreshStream: resolved.onRefreshStream,
        tag: mediaItem,
      );
    }

    if (resolved.isCacheable &&
        maxCacheSizeMb > 0 &&
        (resolved.uri.scheme == 'http' || resolved.uri.scheme == 'https')) {
      try {
        await _cacheManager.enforceLimit(maxCacheSizeMb);
        final cacheFile = await _cacheManager.cacheFileFor(
          track.id,
          resolved.uri,
        );
        // ignore: experimental_member_use
        return LockCachingAudioSource(
          resolved.uri,
          headers: resolved.headers,
          cacheFile: cacheFile,
          tag: mediaItem,
        );
      } catch (_) {
        // Fall back to direct streaming if cache file resolution fails.
      }
    }

    return AudioSource.uri(
      resolved.uri,
      headers: resolved.headers,
      tag: mediaItem,
    );
  }
}
