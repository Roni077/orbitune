import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:orbitune/core/constants/app_constants.dart';

/// Mockable metadata client adapter isolating `dart_ytmusic_api` [YTMusic]
/// calls from repository business logic and Hive caching.
abstract interface class YtMusicClientAdapter {
  /// Ensures the underlying YouTube Music session config is initialized.
  Future<void> ensureInitialized();

  /// Fetches raw home discovery sections from `dart_ytmusic_api`.
  Future<List<HomeSection>> getHomeSections();

  /// Fetches raw `FEmusic_charts` browse JSON response.
  Future<Map<String, Object?>> getChartsRaw();

  /// Fetches raw `FEmusic_moods_and_genres` browse JSON response.
  Future<Map<String, Object?>> getMoodsAndGenresRaw();

  /// Fetches raw `FEmusic_new_releases` browse JSON response.
  Future<Map<String, Object?>> getNewReleasesRaw();

  /// Browses a category/genre/mood endpoint with optional [params].
  Future<Map<String, Object?>> browseRaw(String browseId, {String? params});

  /// Retrieves search query autocomplete suggestions.
  Future<List<String>> getSearchSuggestions(String query);

  /// Searches all entity types.
  Future<List<SearchResult>> searchAll(String query);

  /// Searches songs.
  Future<List<SongDetailed>> searchSongs(String query);

  /// Searches artists.
  Future<List<ArtistDetailed>> searchArtists(String query);

  /// Searches albums.
  Future<List<AlbumDetailed>> searchAlbums(String query);

  /// Searches playlists.
  Future<List<PlaylistDetailed>> searchPlaylists(String query);

  /// Searches music videos.
  Future<List<VideoDetailed>> searchVideos(String query);

  /// Fetches detailed song info.
  Future<SongFull> getSong(String videoId);

  /// Fetches video metadata (including description/tags if needed).
  Future<VideoFull> getVideo(String videoId);

  /// Fetches up-next / related songs for [videoId].
  Future<List<UpNextsDetails>> getUpNexts(String videoId);

  /// Fetches artist profile and shelves.
  Future<ArtistFull> getArtist(String artistId);

  /// Fetches artist songs.
  Future<List<SongDetailed>> getArtistSongs(String artistId);

  /// Fetches artist albums.
  Future<List<AlbumDetailed>> getArtistAlbums(String artistId);

  /// Fetches artist singles.
  Future<List<AlbumDetailed>> getArtistSingles(String artistId);

  /// Fetches album details and tracks.
  Future<AlbumFull> getAlbum(String albumId);

  /// Fetches playlist header metadata.
  Future<PlaylistFull> getPlaylist(String playlistId);

  /// Fetches playlist tracks/videos.
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId);

  /// Fetches plain lyrics text for [videoId].
  Future<String?> getLyrics(String videoId);
}

/// Production implementation backed by `dart_ytmusic_api`'s [YTMusic].
final class DartYtMusicClientAdapter implements YtMusicClientAdapter {
  /// Creates a [DartYtMusicClientAdapter].
  DartYtMusicClientAdapter({YTMusic? ytMusic})
    : _ytMusic = ytMusic ?? YTMusic();

  final YTMusic _ytMusic;
  Future<void>? _initFuture;

  @override
  Future<void> ensureInitialized() {
    if (_ytMusic.hasInitialized) {
      return Future<void>.value();
    }
    return _initFuture ??= _runInit();
  }

  Future<void> _runInit() async {
    try {
      await _ytMusic.initialize().timeout(AppConstants.streamConnectTimeout);
    } catch (_) {
      _initFuture = null;
      rethrow;
    }
  }

  Future<Map<String, Object?>> _browse(
    String browseId, {
    String? params,
  }) async {
    await ensureInitialized();
    final body = <String, dynamic>{'browseId': browseId};
    if (params != null && params.isNotEmpty) {
      body['params'] = params;
    }
    final raw = await _ytMusic
        .constructRequest('browse', body: body)
        .timeout(AppConstants.streamConnectTimeout);
    if (raw is Map<String, Object?>) {
      return raw;
    }
    if (raw is Map) {
      return raw.map((Object? k, Object? v) => MapEntry(k.toString(), v));
    }
    throw const FormatException('Unexpected browse response format');
  }

  @override
  Future<List<HomeSection>> getHomeSections() async {
    await ensureInitialized();
    return _ytMusic.getHomeSections().timeout(
      AppConstants.streamConnectTimeout,
    );
  }

  @override
  Future<Map<String, Object?>> getChartsRaw() => _browse('FEmusic_charts');

  @override
  Future<Map<String, Object?>> getMoodsAndGenresRaw() =>
      _browse('FEmusic_moods_and_genres');

  @override
  Future<Map<String, Object?>> getNewReleasesRaw() =>
      _browse('FEmusic_new_releases');

  @override
  Future<Map<String, Object?>> browseRaw(String browseId, {String? params}) =>
      _browse(browseId, params: params);

  @override
  Future<List<String>> getSearchSuggestions(String query) async {
    await ensureInitialized();
    return _ytMusic
        .getSearchSuggestions(query)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<SearchResult>> searchAll(String query) async {
    await ensureInitialized();
    return _ytMusic.search(query).timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<SongDetailed>> searchSongs(String query) async {
    await ensureInitialized();
    return _ytMusic
        .searchSongs(query)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<ArtistDetailed>> searchArtists(String query) async {
    await ensureInitialized();
    return _ytMusic
        .searchArtists(query)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<AlbumDetailed>> searchAlbums(String query) async {
    await ensureInitialized();
    return _ytMusic
        .searchAlbums(query)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<PlaylistDetailed>> searchPlaylists(String query) async {
    await ensureInitialized();
    return _ytMusic
        .searchPlaylists(query)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<VideoDetailed>> searchVideos(String query) async {
    await ensureInitialized();
    return _ytMusic
        .searchVideos(query)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<SongFull> getSong(String videoId) async {
    await ensureInitialized();
    return _ytMusic.getSong(videoId).timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<VideoFull> getVideo(String videoId) async {
    await ensureInitialized();
    return _ytMusic
        .getVideo(videoId)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<UpNextsDetails>> getUpNexts(String videoId) async {
    await ensureInitialized();
    return _ytMusic
        .getUpNexts(videoId)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<ArtistFull> getArtist(String artistId) async {
    await ensureInitialized();
    return _ytMusic
        .getArtist(artistId)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<SongDetailed>> getArtistSongs(String artistId) async {
    await ensureInitialized();
    return _ytMusic
        .getArtistSongs(artistId)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<AlbumDetailed>> getArtistAlbums(String artistId) async {
    await ensureInitialized();
    return _ytMusic
        .getArtistAlbums(artistId)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<AlbumDetailed>> getArtistSingles(String artistId) async {
    await ensureInitialized();
    return _ytMusic
        .getArtistSingles(artistId)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<AlbumFull> getAlbum(String albumId) async {
    await ensureInitialized();
    return _ytMusic
        .getAlbum(albumId)
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<PlaylistFull> getPlaylist(String playlistId) async {
    await ensureInitialized();
    return _ytMusic
        .getPlaylist(_normalizePlaylistId(playlistId))
        .timeout(AppConstants.streamConnectTimeout);
  }

  @override
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId) async {
    await ensureInitialized();
    return _ytMusic
        .getPlaylistVideos(_normalizePlaylistId(playlistId))
        .timeout(AppConstants.streamConnectTimeout);
  }

  /// Ensures non-empty playlist IDs carry the `VL` prefix required by
  /// YouTube Music's `browse` endpoint (`dart_ytmusic_api 1.3.7` only
  /// prefixes `PL...` IDs).
  static String _normalizePlaylistId(String playlistId) {
    final trimmed = playlistId.trim();
    if (trimmed.isEmpty || trimmed.startsWith('VL')) {
      return trimmed;
    }
    return 'VL$trimmed';
  }

  @override
  Future<String?> getLyrics(String videoId) async {
    await ensureInitialized();
    return _ytMusic
        .getLyrics(videoId)
        .timeout(AppConstants.streamConnectTimeout);
  }
}
