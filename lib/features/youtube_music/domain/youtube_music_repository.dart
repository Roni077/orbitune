import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';

/// Dedicated YouTube Music repository strictly separating metadata retrieval
/// (`dart_ytmusic_api` + `hive_ce` TTL cache) from lazy play-time stream
/// resolution (`youtube_explode_dart`).
abstract interface class YouTubeMusicRepository {
  /// Fetches personalized/discovery Home sections with TTL caching and offline
  /// stale fallback.
  Future<Result<CachedResponse<List<YtmHomeSection>>>> getHomeSections({
    bool forceRefresh = false,
  });

  /// Fetches Explore data (charts, new releases, genres, and moods).
  Future<Result<CachedResponse<YtmExploreData>>> getExploreData({
    bool forceRefresh = false,
  });

  /// Fetches YouTube Music charts.
  Future<Result<CachedResponse<YtmChartsData>>> getCharts({
    bool forceRefresh = false,
  });

  /// Fetches playlists and collections inside a selected genre or mood
  /// [category].
  Future<Result<List<YtmDiscoveryItem>>> getCategoryPlaylists(
    YtmCategoryTile category,
  );

  /// Retrieves live search query suggestions for [query].
  Future<Result<List<String>>> getSearchSuggestions(String query);

  /// Searches YouTube Music using [query] and optional [filter] / [scope].
  Future<Result<YtmSearchResults>> search(
    String query, {
    YtmSearchFilter filter = YtmSearchFilter.all,
    YtmSearchScope scope = YtmSearchScope.keyword,
  });

  /// Retrieves song metadata, description, and related tracks for [videoId].
  Future<Result<YtmSongDetails>> getSong(String videoId);

  /// Retrieves artist profile, description, and discography for [artistId].
  Future<Result<YtmArtistDetails>> getArtist(String artistId);

  /// Retrieves album metadata and tracks for [albumId].
  Future<Result<YtmAlbumDetails>> getAlbum(String albumId);

  /// Retrieves playlist metadata and tracks for [playlistId].
  Future<Result<YtmPlaylistDetails>> getPlaylist(String playlistId);

  /// Retrieves related and suggested tracks for [videoId].
  Future<Result<List<YtmDiscoveryItem>>> getRelatedSongs(String videoId);

  /// Retrieves plain text lyrics for [videoId], if available.
  Future<Result<String?>> getLyricsText(String videoId);

  /// Validates and maps a user-provided YouTube / YouTube Music [url] into an
  /// internal Orbitune detail target without performing stream extraction.
  Result<YtmUrlTarget> resolveUrl(Uri url);

  /// Lazily resolves a playable audio stream for [videoId] at play/queue time.
  ///
  /// Never assume metadata availability guarantees playable audio; returns
  /// [StreamUnavailableFailure] or [NetworkFailure] when unavailable.
  ///
  /// Set [preserveCodec] with [preferredMimeType] and/or [preferredCodec] for
  /// safe mid-stream refreshes so incompatible containers are never spliced.
  ///
  /// Set [excludeFailedClients] to avoid returning clients previously marked
  /// failed for [videoId] (for example, mid-stream HTTP 403 refreshes).
  /// Pass [isCancelled] to abort client fallback loops immediately when the
  /// caller times out, skips, or disposes.
  Future<Result<YtmPlayableStream>> resolvePlayableStream(
    String videoId, {
    required AudioQualityPreference quality,
    bool forceRefresh = false,
    String? preferredMimeType,
    AudioCodec? preferredCodec,
    bool preserveCodec = false,
    bool excludeFailedClients = false,
    bool Function()? isCancelled,
  });

  /// Clears cached YouTube Music metadata and short-lived stream entries.
  Future<Result<void>> clearMetadataCache();
}
