import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:orbitune/features/player/domain/track.dart';

part 'ytm_models.freezed.dart';
part 'ytm_models.g.dart';

/// Filter category applied to YouTube Music search queries.
enum YtmSearchFilter {
  /// Combined results across songs, artists, albums, playlists, and videos.
  all,

  /// Songs only.
  songs,

  /// Artists only.
  artists,

  /// Albums only.
  albums,

  /// Playlists only.
  playlists,

  /// Music videos only.
  videos,
}

/// Targeted search scoping applied by the Search UI.
enum YtmSearchScope {
  /// Standard free-text keyword search.
  keyword,

  /// Genre-biased search query.
  genre,

  /// Artist-focused search query.
  artist,

  /// Album-focused search query.
  album,
}

/// Client-side sorting modes for search result lists.
enum YtmSortOrder {
  /// Preserve server relevance order.
  relevance,

  /// Sort alphabetically by item title.
  titleAsc,

  /// Sort alphabetically by artist/subtitle name.
  artistAsc,

  /// Sort shortest duration first.
  durationAsc,

  /// Sort longest duration first.
  durationDesc,
}

/// Entity classification for YouTube Music discovery and search items.
enum YtmItemKind {
  /// Audio song track.
  song,

  /// Music video track.
  video,

  /// Album or EP release.
  album,

  /// Artist profile.
  artist,

  /// Curated or community playlist.
  playlist,
}

/// Parsed destination extracted from a YouTube or YouTube Music URL.
enum YtmUrlTargetKind {
  /// Watch / track video ID (`watch?v=...` or `youtu.be/...`).
  song,

  /// Channel or artist browse ID (`channel/...` or `browse/UC...`).
  artist,

  /// Album browse ID (`browse/MPREb...` or `browse/OLAK...`).
  album,

  /// Playlist ID (`playlist?list=...`).
  playlist,
}

/// Resolved navigation target for a user-provided YouTube / YouTube Music URL.
@freezed
sealed class YtmUrlTarget with _$YtmUrlTarget {
  const YtmUrlTarget._();

  /// Creates a [YtmUrlTarget].
  const factory YtmUrlTarget({
    required YtmUrlTargetKind kind,
    required String id,
    required String routePath,
  }) = _YtmUrlTarget;
}

/// Unified YouTube Music discovery item used across Home, Explore, Search, and
/// Detail shelves.
@freezed
sealed class YtmDiscoveryItem with _$YtmDiscoveryItem {
  const YtmDiscoveryItem._();

  /// Creates a [YtmDiscoveryItem].
  const factory YtmDiscoveryItem({
    required String id,
    required YtmItemKind kind,
    required String title,
    required String subtitle,
    String? artworkUrl,
    @Default(0) int durationMs,
    String? artistId,
    String? albumName,
    String? albumId,
    String? playlistId,
    int? year,
  }) = _YtmDiscoveryItem;

  /// Deserializes a [YtmDiscoveryItem] from JSON.
  factory YtmDiscoveryItem.fromJson(Map<String, Object?> json) =>
      _$YtmDiscoveryItemFromJson(json);

  /// Whether this item represents a directly playable song or music video.
  bool get isPlayable => kind == YtmItemKind.song || kind == YtmItemKind.video;

  /// Converts a playable song or video into a streaming-only [Track].
  ///
  /// Strictly enforces `TrackSourceType.youtubeMusic`, `isDownloadable: false`,
  /// and leaves `streamUri` null so streams are resolved lazily at play time.
  Track toTrack() {
    final normalizedArtist = Track.normalizeArtistName(subtitle);
    return Track(
      id: id,
      sourceType: TrackSourceType.youtubeMusic,
      externalId: id,
      title: title,
      artist: normalizedArtist.isEmpty ? 'Unknown Artist' : normalizedArtist,
      album: albumName,
      albumId: albumId,
      artistId: artistId,
      durationMs: durationMs,
      artworkUrl: artworkUrl,
      isDownloadable: false,
      streamUri: null,
    );
  }
}

/// Normalized Home shelf returned by YouTube Music discovery.
@freezed
sealed class YtmHomeSection with _$YtmHomeSection {
  /// Creates a [YtmHomeSection].
  const factory YtmHomeSection({
    required String id,
    required String title,
    @Default('suggested') String categoryTag,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> items,
  }) = _YtmHomeSection;

  /// Deserializes a [YtmHomeSection] from JSON.
  factory YtmHomeSection.fromJson(Map<String, Object?> json) =>
      _$YtmHomeSectionFromJson(json);
}

/// Mood or genre browsing tile exposed on Home and Explore.
@freezed
sealed class YtmCategoryTile with _$YtmCategoryTile {
  /// Creates a [YtmCategoryTile].
  const factory YtmCategoryTile({
    required String id,
    required String title,
    required String browseId,
    String? params,
    @Default(false) bool isMood,
    int? accentColorValue,
  }) = _YtmCategoryTile;

  /// Deserializes a [YtmCategoryTile] from JSON.
  factory YtmCategoryTile.fromJson(Map<String, Object?> json) =>
      _$YtmCategoryTileFromJson(json);
}

/// Parsed YouTube Music charts payload.
@freezed
sealed class YtmChartsData with _$YtmChartsData {
  /// Creates a [YtmChartsData].
  const factory YtmChartsData({
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> trendingSongs,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> topVideos,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> topArtists,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> chartPlaylists,
  }) = _YtmChartsData;

  /// Deserializes a [YtmChartsData] from JSON.
  factory YtmChartsData.fromJson(Map<String, Object?> json) =>
      _$YtmChartsDataFromJson(json);
}

/// Aggregated payload powering the Explore (`#4`) screen.
@freezed
sealed class YtmExploreData with _$YtmExploreData {
  /// Creates a [YtmExploreData].
  const factory YtmExploreData({
    required YtmChartsData charts,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> newReleases,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> popularAlbums,
    @Default(<YtmCategoryTile>[]) List<YtmCategoryTile> genres,
    @Default(<YtmCategoryTile>[]) List<YtmCategoryTile> moods,
  }) = _YtmExploreData;

  /// Deserializes a [YtmExploreData] from JSON.
  factory YtmExploreData.fromJson(Map<String, Object?> json) =>
      _$YtmExploreDataFromJson(json);
}

/// Grouped search response across YouTube Music entity types.
@freezed
sealed class YtmSearchResults with _$YtmSearchResults {
  /// Creates a [YtmSearchResults].
  const factory YtmSearchResults({
    required String query,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> allItems,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> songs,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> artists,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> albums,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> playlists,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> videos,
  }) = _YtmSearchResults;

  /// Deserializes a [YtmSearchResults] from JSON.
  factory YtmSearchResults.fromJson(Map<String, Object?> json) =>
      _$YtmSearchResultsFromJson(json);
}

/// Detailed song metadata, description, and related/suggested tracks (`#7`).
@freezed
sealed class YtmSongDetails with _$YtmSongDetails {
  /// Creates a [YtmSongDetails].
  const factory YtmSongDetails({
    required Track track,
    String? description,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> relatedSongs,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> suggestedTracks,
  }) = _YtmSongDetails;

  /// Deserializes a [YtmSongDetails] from JSON.
  factory YtmSongDetails.fromJson(Map<String, Object?> json) =>
      _$YtmSongDetailsFromJson(json);
}

/// Detailed artist profile and discography (`#8`).
@freezed
sealed class YtmArtistDetails with _$YtmArtistDetails {
  /// Creates a [YtmArtistDetails].
  const factory YtmArtistDetails({
    required String id,
    required String name,
    String? description,
    String? artworkUrl,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> topSongs,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> albums,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> singles,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> videos,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> featuredPlaylists,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> similarArtists,
  }) = _YtmArtistDetails;

  /// Deserializes a [YtmArtistDetails] from JSON.
  factory YtmArtistDetails.fromJson(Map<String, Object?> json) =>
      _$YtmArtistDetailsFromJson(json);
}

/// Detailed album info and ordered tracklist (`#9`).
@freezed
sealed class YtmAlbumDetails with _$YtmAlbumDetails {
  /// Creates a [YtmAlbumDetails].
  const factory YtmAlbumDetails({
    required String id,
    required String playlistId,
    required String title,
    required String artistName,
    String? artistId,
    int? year,
    String? description,
    String? artworkUrl,
    @Default(<YtmDiscoveryItem>[]) List<YtmDiscoveryItem> tracks,
  }) = _YtmAlbumDetails;

  /// Deserializes a [YtmAlbumDetails] from JSON.
  factory YtmAlbumDetails.fromJson(Map<String, Object?> json) =>
      _$YtmAlbumDetailsFromJson(json);
}

/// Detailed playlist info and tracks for both remote and local playlists (`#10`).
@freezed
sealed class YtmPlaylistDetails with _$YtmPlaylistDetails {
  /// Creates a [YtmPlaylistDetails].
  const factory YtmPlaylistDetails({
    required String id,
    required String title,
    required String authorName,
    String? authorId,
    String? description,
    String? artworkUrl,
    @Default(0) int trackCount,
    @Default(false) bool isLocal,
    @Default(<Track>[]) List<Track> tracks,
  }) = _YtmPlaylistDetails;

  /// Deserializes a [YtmPlaylistDetails] from JSON.
  factory YtmPlaylistDetails.fromJson(Map<String, Object?> json) =>
      _$YtmPlaylistDetailsFromJson(json);
}

/// Metadata payload wrapper indicating whether cached discovery data is stale.
final class CachedResponse<T> {
  /// Creates a [CachedResponse].
  const CachedResponse({required this.data, this.isStale = false});

  /// Decoded domain payload.
  final T data;

  /// Whether the payload was served from an expired cache entry while offline.
  final bool isStale;
}

/// Resolved audio stream URL and expiry window extracted lazily at play time.
final class YtmPlayableStream {
  /// Creates a [YtmPlayableStream].
  const YtmPlayableStream({
    required this.uri,
    required this.codec,
    required this.bitrateKbps,
    required this.clientName,
    this.expiresAtEpochMs,
    this.headers,
    this.isHls = false,
    this.contentLength,
    this.mimeType,
    this.artist,
    this.durationMs,
  });

  /// Direct audio or HLS stream URI.
  final Uri uri;

  /// Detected audio codec.
  final AudioCodec codec;

  /// Approximate stream bitrate in kbps.
  final int bitrateKbps;

  /// Client profile identifier that succeeded (e.g., `androidVr`, `ios`).
  final String clientName;

  /// Epoch timestamp in milliseconds when the URL expires, if known.
  final int? expiresAtEpochMs;

  /// Optional HTTP headers needed by ExoPlayer.
  final Map<String, String>? headers;

  /// Whether the stream is an HLS manifest.
  final bool isHls;

  /// Total byte length (`clen`) of the stream, when known.
  final int? contentLength;

  /// Upstream MIME type (e.g., `audio/mp4`, `audio/webm`), when known.
  final String? mimeType;

  /// Optional author/artist metadata extracted from InnerTube `videoDetails`.
  final String? artist;

  /// Optional track duration in milliseconds extracted from `videoDetails`.
  final int? durationMs;

  /// Returns `true` if the stream URL has expired or is within [safetyMargin]
  /// of expiration.
  bool isExpiredAt(
    int nowEpochMs, {
    Duration safetyMargin = const Duration(seconds: 60),
  }) {
    final expires = expiresAtEpochMs;
    if (expires == null) {
      return false;
    }
    return nowEpochMs >= (expires - safetyMargin.inMilliseconds);
  }
}
