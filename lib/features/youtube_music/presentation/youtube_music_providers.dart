import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:orbitune/core/di/core_providers.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/player/domain/track_stream_resolver.dart';
import 'package:orbitune/features/player/presentation/player_providers.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/data/hive_metadata_cache.dart';
import 'package:orbitune/features/youtube_music/data/youtube_music_repository_impl.dart';
import 'package:orbitune/features/youtube_music/data/yt_session_bridge.dart';
import 'package:orbitune/features/youtube_music/data/yt_stream_resolver.dart';
import 'package:orbitune/features/youtube_music/data/ytm_client_adapter.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';

/// Optional `hive_ce` cache box overridden at app startup in `main.dart`.
///
/// Defaults to `null` so unit and widget tests run cleanly using the
/// in-memory fallback inside [HiveMetadataCache].
final hiveCacheBoxProvider = Provider<Box<String>?>((Ref ref) => null);

/// Provides the TTL-aware [HiveMetadataCache] for YouTube Music metadata.
final hiveMetadataCacheProvider = Provider<HiveMetadataCache>(
  (Ref ref) => HiveMetadataCache(
    logger: ref.watch(appLoggerProvider),
    box: ref.watch(hiveCacheBoxProvider),
  ),
);

/// Provides the [YtMusicClientAdapter] wrapping `dart_ytmusic_api`.
final ytmClientAdapterProvider = Provider<YtMusicClientAdapter>(
  (Ref ref) => DartYtMusicClientAdapter(),
);

/// Provides the platform headless WebView session bridge.
final youTubeSessionBridgeProvider = Provider<YouTubeSessionBridge>(
  (Ref ref) =>
      MethodChannelYouTubeSessionBridge(logger: ref.watch(appLoggerProvider)),
);

/// Provides the lazy [YtStreamResolver] backed by `youtube_explode_dart`.
final ytStreamResolverProvider = Provider<YtStreamResolver>((Ref ref) {
  final bridge = ref.watch(youTubeSessionBridgeProvider);
  final logger = ref.watch(appLoggerProvider);
  final resolver = YtStreamResolver(
    client: YoutubeExplodeStreamClient(sessionBridge: bridge, logger: logger),
    logger: logger,
    sessionBridge: bridge,
  );
  ref.onDispose(resolver.dispose);
  return resolver;
});

/// Provides the [YouTubeMusicRepository] singleton.
final youtubeMusicRepositoryProvider = Provider<YouTubeMusicRepository>(
  (Ref ref) => YouTubeMusicRepositoryImpl(
    client: ref.watch(ytmClientAdapterProvider),
    cache: ref.watch(hiveMetadataCacheProvider),
    streamResolver: ref.watch(ytStreamResolverProvider),
    connectivityService: ref.watch(networkConnectivityServiceProvider),
    logger: ref.watch(appLoggerProvider),
  ),
);

/// Builds a [YouTubeStreamResolverDelegate] bridging [YouTubeMusicRepository]
/// lazy play-time resolution into [DefaultTrackStreamResolver].
YouTubeStreamResolverDelegate createYouTubeStreamDelegate(
  YouTubeMusicRepository repository, {
  void Function(String trackId, {String? clientName, AudioCodec? codec})?
  onReportFailure,
}) {
  final inFlightRefreshes = <(String, String), Future<ResolvedTrackSource?>>{};
  return (
    Track track,
    AudioQualityPreference quality, {
    bool forceRefresh = false,
    bool Function()? isCancelled,
  }) async {
    final videoId = (track.externalId != null && track.externalId!.isNotEmpty)
        ? track.externalId!
        : track.id;
    final res = await repository.resolvePlayableStream(
      videoId,
      quality: quality,
      forceRefresh: forceRefresh,
      isCancelled: isCancelled,
    );
    return res.fold(
      onSuccess: (YtmPlayableStream stream) => Result.success(
        ResolvedTrackSource(
          uri: stream.uri,
          codec: stream.codec,
          headers: stream.headers,
          isLiveStream: stream.isHls,
          isCacheable: false,
          requiresBoundedRanges: false,
          contentLength: stream.contentLength,
          mimeType: stream.mimeType,
          clientName: stream.clientName,
          artist: stream.artist,
          durationMs: stream.durationMs,
          onRefreshStream: ({String? failedClientName}) async {
            final effectiveFailedClient = failedClientName ?? stream.clientName;
            final refreshKey = (videoId, effectiveFailedClient);
            final existing = inFlightRefreshes[refreshKey];
            if (existing != null) {
              return existing;
            }
            final future = () async {
              // Rotate clients without blacklisting the active codec so a
              // mid-stream refresh never splices a different container.
              onReportFailure?.call(videoId, clientName: effectiveFailedClient);
              final refreshed = await repository.resolvePlayableStream(
                videoId,
                quality: quality,
                forceRefresh: true,
                preferredMimeType: stream.mimeType,
                preferredCodec: stream.codec,
                preserveCodec: true,
                excludeFailedClients: true,
              );
              return refreshed.fold(
                onSuccess: (YtmPlayableStream next) => ResolvedTrackSource(
                  uri: next.uri,
                  codec: next.codec,
                  headers: next.headers,
                  isLiveStream: next.isHls,
                  isCacheable: false,
                  requiresBoundedRanges: !next.isHls,
                  contentLength: next.contentLength,
                  mimeType: next.mimeType,
                  clientName: next.clientName,
                  artist: next.artist,
                  durationMs: next.durationMs,
                ),
                onFailure: (_) => null,
              );
            }();
            inFlightRefreshes[refreshKey] = future;
            try {
              return await future;
            } finally {
              if (identical(inFlightRefreshes[refreshKey], future)) {
                inFlightRefreshes.remove(refreshKey);
              }
            }
          },
        ),
      ),
      onFailure: Result.failure,
    );
  };
}

/// Provides the [YouTubeStreamResolverDelegate] wired into [audioHandlerProvider].
final youTubeStreamDelegateProvider = Provider<YouTubeStreamResolverDelegate>(
  (Ref ref) => createYouTubeStreamDelegate(
    ref.watch(youtubeMusicRepositoryProvider),
    onReportFailure: ref.watch(youTubeStreamReportFailureProvider),
  ),
);

/// Callback invalidating cached stream URLs for a given track ID.
final youTubeStreamInvalidateProvider = Provider<void Function(String)>(
  (Ref ref) => ref.watch(ytStreamResolverProvider).invalidate,
);

/// Callback recording failed stream client/codec pairs for retry rotation.
final youTubeStreamReportFailureProvider =
    Provider<void Function(String, {String? clientName, AudioCodec? codec})>(
      (Ref ref) => ref.watch(ytStreamResolverProvider).reportFailure,
    );
