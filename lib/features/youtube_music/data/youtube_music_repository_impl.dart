import 'dart:async';
import 'dart:io';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:http/http.dart' as http;
import 'package:orbitune/core/constants/app_constants.dart';
import 'package:orbitune/core/error/app_failure.dart';
import 'package:orbitune/core/logging/app_logger.dart';
import 'package:orbitune/core/network/network_connectivity_service.dart';
import 'package:orbitune/core/routing/app_routes.dart';
import 'package:orbitune/features/player/domain/track.dart';
import 'package:orbitune/features/settings/domain/app_settings.dart';
import 'package:orbitune/features/youtube_music/data/hive_metadata_cache.dart';
import 'package:orbitune/features/youtube_music/data/yt_stream_resolver.dart';
import 'package:orbitune/features/youtube_music/data/ytm_client_adapter.dart';
import 'package:orbitune/features/youtube_music/domain/youtube_music_repository.dart';
import 'package:orbitune/features/youtube_music/domain/ytm_models.dart';

/// Production [YouTubeMusicRepository] strictly isolating metadata retrieval
/// (`dart_ytmusic_api` + `hive_ce` TTL cache) from lazy play-time stream
/// resolution (`youtube_explode_dart`).
final class YouTubeMusicRepositoryImpl implements YouTubeMusicRepository {
  /// Creates a [YouTubeMusicRepositoryImpl].
  YouTubeMusicRepositoryImpl({
    required this._client,
    required this._cache,
    required this._streamResolver,
    required this._connectivityService,
    required this._logger,
    Future<void> Function(Duration)? delay,
  }) : _delay = delay ?? Future<void>.delayed;

  final YtMusicClientAdapter _client;
  final HiveMetadataCache _cache;
  final YtStreamResolver _streamResolver;
  final NetworkConnectivityService _connectivityService;
  final AppLogger _logger;
  final Future<void> Function(Duration) _delay;

  static const String _homeCacheKey = 'ytm.home_sections.v1';
  static const String _chartsCacheKey = 'ytm.charts.v2';
  static const String _exploreCacheKey = 'ytm.explore.v2';
  static const int _maxLoggedMissingArtistKeys = 256;

  final Set<String> _loggedMissingArtistKeys = <String>{};

  @override
  Future<Result<CachedResponse<List<YtmHomeSection>>>> getHomeSections({
    bool forceRefresh = false,
  }) {
    return _fetchCachedJson<List<YtmHomeSection>>(
      cacheKey: _homeCacheKey,
      ttl: AppConstants.homeCacheTtl,
      forceRefresh: forceRefresh,
      decode: (Map<String, Object?> json) {
        final rawList = json['sections'] as List<Object?>? ?? const <Object?>[];
        return rawList
            .whereType<Map<Object?, Object?>>()
            .map(
              (Map<Object?, Object?> item) => YtmHomeSection.fromJson(
                item.map((Object? k, Object? v) => MapEntry(k.toString(), v)),
              ),
            )
            .toList(growable: false);
      },
      encode: (List<YtmHomeSection> sections) => <String, Object?>{
        'sections': sections
            .map((YtmHomeSection s) => s.toJson())
            .toList(growable: false),
      },
      fetchRemote: () async {
        final rawSections = await _client.getHomeSections();
        return rawSections
            .map(_mapHomeSection)
            .where((YtmHomeSection s) => s.items.isNotEmpty)
            .toList(growable: false);
      },
    );
  }

  @override
  Future<Result<CachedResponse<YtmChartsData>>> getCharts({
    bool forceRefresh = false,
  }) {
    return _fetchCachedJson<YtmChartsData>(
      cacheKey: _chartsCacheKey,
      ttl: AppConstants.homeCacheTtl,
      forceRefresh: forceRefresh,
      decode: YtmChartsData.fromJson,
      encode: (YtmChartsData data) => data.toJson(),
      fetchRemote: () async {
        final raw = await _client.getChartsRaw();
        return _parseChartsRaw(raw);
      },
    );
  }

  @override
  Future<Result<CachedResponse<YtmExploreData>>> getExploreData({
    bool forceRefresh = false,
  }) {
    return _fetchCachedJson<YtmExploreData>(
      cacheKey: _exploreCacheKey,
      ttl: AppConstants.homeCacheTtl,
      forceRefresh: forceRefresh,
      decode: YtmExploreData.fromJson,
      encode: (YtmExploreData data) => data.toJson(),
      fetchRemote: () async {
        final chartsRes = await getCharts(forceRefresh: forceRefresh);
        final charts = switch (chartsRes) {
          Success<CachedResponse<YtmChartsData>>(:final value) => value.data,
          FailureResult<CachedResponse<YtmChartsData>>(:final failure) =>
            throw failure,
        };

        final moodsRaw = await _client.getMoodsAndGenresRaw();
        final newReleasesRaw = await _client.getNewReleasesRaw();
        final (:genres, :moods) = _parseMoodsAndGenres(moodsRaw);
        final (:releases, :albums) = _parseNewReleases(newReleasesRaw);

        return YtmExploreData(
          charts: charts,
          newReleases: releases,
          popularAlbums: albums,
          genres: genres,
          moods: moods,
        );
      },
    );
  }

  @override
  Future<Result<List<YtmDiscoveryItem>>> getCategoryPlaylists(
    YtmCategoryTile category,
  ) {
    final cacheKey = 'ytm.cat.${category.browseId}.${category.params ?? ""}';
    return _fetchCachedJson<List<YtmDiscoveryItem>>(
      cacheKey: cacheKey,
      ttl: AppConstants.catalogCacheTtl,
      forceRefresh: false,
      decode: (Map<String, Object?> json) {
        final rawList = json['items'] as List<Object?>? ?? const <Object?>[];
        return rawList
            .whereType<Map<Object?, Object?>>()
            .map(
              (Map<Object?, Object?> item) => YtmDiscoveryItem.fromJson(
                item.map((Object? k, Object? v) => MapEntry(k.toString(), v)),
              ),
            )
            .toList(growable: false);
      },
      encode: (List<YtmDiscoveryItem> items) => <String, Object?>{
        'items': items
            .map((YtmDiscoveryItem item) => item.toJson())
            .toList(growable: false),
      },
      fetchRemote: () async {
        final raw = await _client.browseRaw(
          category.browseId,
          params: category.params,
        );
        final twoRowItems = _collectRenderers(raw, 'musicTwoRowItemRenderer');
        final parsed = twoRowItems
            .map(_parseTwoRowRenderer)
            .whereType<YtmDiscoveryItem>()
            .toList(growable: false);
        if (parsed.isNotEmpty) {
          return parsed;
        }
        final fallback = await _client.searchPlaylists(category.title);
        return fallback.map(_mapPlaylistDetailed).toList(growable: false);
      },
    ).then((Result<CachedResponse<List<YtmDiscoveryItem>>> res) {
      return res.fold(
        onSuccess: (CachedResponse<List<YtmDiscoveryItem>> value) =>
            Result.success(value.data),
        onFailure: Result.failure,
      );
    });
  }

  @override
  Future<Result<List<String>>> getSearchSuggestions(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const Result.success(<String>[]);
    }
    final isConnected = await _connectivityService.isConnected();
    if (!isConnected) {
      return const Result.success(<String>[]);
    }
    return _runRemoteWithRetry(() => _client.getSearchSuggestions(trimmed));
  }

  @override
  Future<Result<YtmSearchResults>> search(
    String query, {
    YtmSearchFilter filter = YtmSearchFilter.all,
    YtmSearchScope scope = YtmSearchScope.keyword,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const Result.failure(
        ValidationFailure('Search query cannot be empty.'),
      );
    }

    final scopedQuery = switch (scope) {
      YtmSearchScope.keyword => trimmed,
      YtmSearchScope.genre => '$trimmed genre music',
      YtmSearchScope.artist => '$trimmed artist',
      YtmSearchScope.album => '$trimmed album',
    };

    final effectiveFilter = switch (scope) {
      YtmSearchScope.artist when filter == YtmSearchFilter.all =>
        YtmSearchFilter.artists,
      YtmSearchScope.album when filter == YtmSearchFilter.all =>
        YtmSearchFilter.albums,
      _ => filter,
    };

    final isConnected = await _connectivityService.isConnected();
    if (!isConnected) {
      return const Result.failure(
        NetworkFailure(
          'You are offline. Connect to search Orbitune.',
          isOffline: true,
        ),
      );
    }

    return _runRemoteWithRetry(() async {
      switch (effectiveFilter) {
        case YtmSearchFilter.all:
          final raw = await _client.searchAll(scopedQuery);
          return _groupSearchResults(trimmed, raw);
        case YtmSearchFilter.songs:
          final songs = (await _client.searchSongs(
            scopedQuery,
          )).map(_mapSongDetailed).toList(growable: false);
          return YtmSearchResults(
            query: trimmed,
            allItems: songs,
            songs: songs,
          );
        case YtmSearchFilter.artists:
          final artists = (await _client.searchArtists(
            scopedQuery,
          )).map(_mapArtistDetailed).toList(growable: false);
          return YtmSearchResults(
            query: trimmed,
            allItems: artists,
            artists: artists,
          );
        case YtmSearchFilter.albums:
          final albums = (await _client.searchAlbums(
            scopedQuery,
          )).map(_mapAlbumDetailed).toList(growable: false);
          return YtmSearchResults(
            query: trimmed,
            allItems: albums,
            albums: albums,
          );
        case YtmSearchFilter.playlists:
          final playlists = (await _client.searchPlaylists(
            scopedQuery,
          )).map(_mapPlaylistDetailed).toList(growable: false);
          return YtmSearchResults(
            query: trimmed,
            allItems: playlists,
            playlists: playlists,
          );
        case YtmSearchFilter.videos:
          final videos = (await _client.searchVideos(
            scopedQuery,
          )).map(_mapVideoDetailed).toList(growable: false);
          return YtmSearchResults(
            query: trimmed,
            allItems: videos,
            videos: videos,
          );
      }
    });
  }

  @override
  Future<Result<YtmSongDetails>> getSong(String videoId) {
    final trimmed = videoId.trim();
    if (trimmed.isEmpty) {
      return Future<Result<YtmSongDetails>>.value(
        const Result.failure(ValidationFailure('Song identifier is missing.')),
      );
    }
    final cacheKey = 'ytm.song.$trimmed';
    return _fetchCachedJson<YtmSongDetails>(
      cacheKey: cacheKey,
      ttl: AppConstants.catalogCacheTtl,
      forceRefresh: false,
      decode: YtmSongDetails.fromJson,
      encode: (YtmSongDetails details) => details.toJson(),
      fetchRemote: () async {
        final song = await _client.getSong(trimmed);
        final description = await _streamResolver.fetchDescription(trimmed);
        final upNexts = await _safeGetUpNexts(trimmed);
        final cleanedArtist = _sanitizeArtistLabel(song.artist.name);
        final songArtist = cleanedArtist.isEmpty
            ? 'Unknown Artist'
            : cleanedArtist;
        if (songArtist == 'Unknown Artist') {
          _logMissingArtist(
            source: 'getSong',
            id: song.videoId,
            rawArtist: song.artist.name,
          );
        }
        final track = Track(
          id: song.videoId,
          sourceType: TrackSourceType.youtubeMusic,
          externalId: song.videoId,
          title: song.name,
          artist: songArtist,
          artistId: song.artist.artistId,
          durationMs: song.duration * 1000,
          artworkUrl: _bestThumbnail(song.thumbnails),
          isDownloadable: false,
          streamUri: null,
        );
        return YtmSongDetails(
          track: track,
          description: description,
          relatedSongs: upNexts,
          suggestedTracks: upNexts.reversed.toList(growable: false),
        );
      },
    ).then(
      (Result<CachedResponse<YtmSongDetails>> res) => res.fold(
        onSuccess: (CachedResponse<YtmSongDetails> cached) =>
            Result.success(cached.data),
        onFailure: Result.failure,
      ),
    );
  }

  @override
  Future<Result<List<YtmDiscoveryItem>>> getRelatedSongs(String videoId) async {
    final trimmed = videoId.trim();
    if (trimmed.isEmpty) {
      return const Result.success(<YtmDiscoveryItem>[]);
    }
    return _runRemoteWithRetry(() => _safeGetUpNexts(trimmed));
  }

  @override
  Future<Result<YtmArtistDetails>> getArtist(String artistId) {
    final trimmed = artistId.trim();
    if (trimmed.isEmpty) {
      return Future<Result<YtmArtistDetails>>.value(
        const Result.failure(
          ValidationFailure('Artist identifier is missing.'),
        ),
      );
    }
    final cacheKey = 'ytm.artist.$trimmed';
    return _fetchCachedJson<YtmArtistDetails>(
      cacheKey: cacheKey,
      ttl: AppConstants.catalogCacheTtl,
      forceRefresh: false,
      decode: YtmArtistDetails.fromJson,
      encode: (YtmArtistDetails details) => details.toJson(),
      fetchRemote: () async {
        final artist = await _client.getArtist(trimmed);
        final discographyAlbums = artist.topAlbums.isNotEmpty
            ? artist.topAlbums
            : await _safeGetArtistAlbums(trimmed);
        final discographySingles = artist.topSingles.isNotEmpty
            ? artist.topSingles
            : await _safeGetArtistSingles(trimmed);
        final topSongs = artist.topSongs.isNotEmpty
            ? artist.topSongs
            : await _safeGetArtistSongs(trimmed);

        return YtmArtistDetails(
          id: artist.artistId,
          name: Track.normalizeArtistName(artist.name),
          artworkUrl: _bestThumbnail(artist.thumbnails),
          topSongs: topSongs.map(_mapSongDetailed).toList(growable: false),
          albums: discographyAlbums
              .map(_mapAlbumDetailed)
              .toList(growable: false),
          singles: discographySingles
              .map(_mapAlbumDetailed)
              .toList(growable: false),
          videos: artist.topVideos
              .map(_mapVideoDetailed)
              .toList(growable: false),
          featuredPlaylists: artist.featuredOn
              .map(_mapPlaylistDetailed)
              .toList(growable: false),
          similarArtists: artist.similarArtists
              .map(_mapArtistDetailed)
              .toList(growable: false),
        );
      },
    ).then(
      (Result<CachedResponse<YtmArtistDetails>> res) => res.fold(
        onSuccess: (CachedResponse<YtmArtistDetails> cached) =>
            Result.success(cached.data),
        onFailure: Result.failure,
      ),
    );
  }

  @override
  Future<Result<YtmAlbumDetails>> getAlbum(String albumId) {
    final trimmed = albumId.trim();
    if (trimmed.isEmpty) {
      return Future<Result<YtmAlbumDetails>>.value(
        const Result.failure(ValidationFailure('Album identifier is missing.')),
      );
    }
    final cacheKey = 'ytm.album.$trimmed';
    return _fetchCachedJson<YtmAlbumDetails>(
      cacheKey: cacheKey,
      ttl: AppConstants.catalogCacheTtl,
      forceRefresh: false,
      decode: YtmAlbumDetails.fromJson,
      encode: (YtmAlbumDetails details) => details.toJson(),
      fetchRemote: () async {
        final album = await _client.getAlbum(trimmed);
        final art = _bestThumbnail(album.thumbnails);
        final albumArtist = _sanitizeArtistLabel(album.artist.name);
        return YtmAlbumDetails(
          id: album.albumId,
          playlistId: album.playlistId,
          title: album.name,
          artistName: albumArtist.isEmpty ? 'Various Artists' : albumArtist,
          artistId: album.artist.artistId,
          year: album.year,
          artworkUrl: art,
          tracks: album.songs
              .map(
                (SongDetailed song) => _mapSongDetailed(song, fallbackArt: art),
              )
              .toList(growable: false),
        );
      },
    ).then(
      (Result<CachedResponse<YtmAlbumDetails>> res) => res.fold(
        onSuccess: (CachedResponse<YtmAlbumDetails> cached) =>
            Result.success(cached.data),
        onFailure: Result.failure,
      ),
    );
  }

  @override
  Future<Result<YtmPlaylistDetails>> getPlaylist(String playlistId) {
    final trimmed = playlistId.trim();
    if (trimmed.isEmpty) {
      return Future<Result<YtmPlaylistDetails>>.value(
        const Result.failure(
          ValidationFailure('Playlist identifier is missing.'),
        ),
      );
    }
    final cacheKey = 'ytm.playlist.$trimmed';
    return _fetchCachedJson<YtmPlaylistDetails>(
      cacheKey: cacheKey,
      ttl: AppConstants.catalogCacheTtl,
      forceRefresh: false,
      decode: YtmPlaylistDetails.fromJson,
      encode: (YtmPlaylistDetails details) => details.toJson(),
      fetchRemote: () async {
        final playlist = await _client.getPlaylist(trimmed);
        final videos = await _client.getPlaylistVideos(trimmed);
        final tracks = videos
            .map(
              (VideoDetailed v) => Track(
                id: v.videoId,
                sourceType: TrackSourceType.youtubeMusic,
                externalId: v.videoId,
                title: v.name,
                artist: () {
                  final clean = _sanitizeArtistLabel(v.artist.name);
                  if (clean.isEmpty) {
                    _logMissingArtist(
                      source: 'getPlaylist',
                      id: v.videoId,
                      rawArtist: v.artist.name,
                    );
                    return 'Unknown Artist';
                  }
                  return clean;
                }(),
                artistId: v.artist.artistId,
                durationMs: (v.duration ?? 0) * 1000,
                artworkUrl: _bestThumbnail(v.thumbnails),
                isDownloadable: false,
                streamUri: null,
              ),
            )
            .toList(growable: false);
        final playlistAuthor = _sanitizeArtistLabel(playlist.artist.name);
        return YtmPlaylistDetails(
          id: playlist.playlistId,
          title: playlist.name,
          authorName: playlistAuthor.isEmpty ? 'Orbitune' : playlistAuthor,
          authorId: playlist.artist.artistId,
          artworkUrl: _bestThumbnail(playlist.thumbnails),
          trackCount: tracks.isNotEmpty ? tracks.length : playlist.videoCount,
          isLocal: false,
          tracks: tracks,
        );
      },
    ).then(
      (Result<CachedResponse<YtmPlaylistDetails>> res) => res.fold(
        onSuccess: (CachedResponse<YtmPlaylistDetails> cached) =>
            Result.success(cached.data),
        onFailure: Result.failure,
      ),
    );
  }

  @override
  Future<Result<String?>> getLyricsText(String videoId) {
    final trimmed = videoId.trim();
    if (trimmed.isEmpty) {
      return Future<Result<String?>>.value(const Result.success(null));
    }
    return _runRemoteWithRetry(() => _client.getLyrics(trimmed));
  }

  @override
  Result<YtmUrlTarget> resolveUrl(Uri url) {
    final routePath = AppRoutes.resolveDeepLink(url);
    if (routePath == null) {
      return const Result.failure(
        ValidationFailure(
          'Unsupported URL. Provide a valid Orbitune or supported streaming link.',
        ),
      );
    }

    final parsed = Uri.parse(routePath);
    return switch (parsed.pathSegments) {
      ['song', final id] => Result.success(
        YtmUrlTarget(
          kind: YtmUrlTargetKind.song,
          id: Uri.decodeComponent(id),
          routePath: routePath,
        ),
      ),
      ['artist', final id] => Result.success(
        YtmUrlTarget(
          kind: YtmUrlTargetKind.artist,
          id: Uri.decodeComponent(id),
          routePath: routePath,
        ),
      ),
      ['album', final id] => Result.success(
        YtmUrlTarget(
          kind: YtmUrlTargetKind.album,
          id: Uri.decodeComponent(id),
          routePath: routePath,
        ),
      ),
      ['playlist', final id] => Result.success(
        YtmUrlTarget(
          kind: YtmUrlTargetKind.playlist,
          id: Uri.decodeComponent(id),
          routePath: routePath,
        ),
      ),
      _ => const Result.failure(
        ValidationFailure(
          'URL does not point to a song, artist, album, or playlist.',
        ),
      ),
    };
  }

  @override
  Future<Result<YtmPlayableStream>> resolvePlayableStream(
    String videoId, {
    required AudioQualityPreference quality,
    bool forceRefresh = false,
    String? preferredMimeType,
    AudioCodec? preferredCodec,
    bool preserveCodec = false,
    bool excludeFailedClients = false,
    bool Function()? isCancelled,
  }) => _streamResolver.resolvePlayableStream(
    videoId,
    quality: quality,
    forceRefresh: forceRefresh,
    preferredMimeType: preferredMimeType,
    preferredCodec: preferredCodec,
    preserveCodec: preserveCodec,
    excludeFailedClients: excludeFailedClients,
    isCancelled: isCancelled,
  );

  @override
  Future<Result<void>> clearMetadataCache() async {
    await _cache.clear();
    _streamResolver.clearCache();
    return const Result.success(null);
  }

  Future<Result<CachedResponse<T>>> _fetchCachedJson<T>({
    required String cacheKey,
    required Duration ttl,
    required bool forceRefresh,
    required T Function(Map<String, Object?> json) decode,
    required Map<String, Object?> Function(T value) encode,
    required Future<T> Function() fetchRemote,
  }) async {
    if (!forceRefresh) {
      final fresh = _cache.read(cacheKey, allowStale: false);
      if (fresh != null) {
        try {
          return Result.success(
            CachedResponse<T>(data: decode(fresh.payload), isStale: false),
          );
        } catch (error, stack) {
          _logger.warning(
            'YouTubeMusicRepo',
            'Fresh cache decode failed for key=$cacheKey; refetching: $error',
            error: error,
            stackTrace: stack,
          );
        }
      }
    }

    final isConnected = await _connectivityService.isConnected();
    if (!isConnected) {
      final stale = _cache.read(cacheKey, allowStale: true);
      if (stale != null) {
        try {
          return Result.success(
            CachedResponse<T>(data: decode(stale.payload), isStale: true),
          );
        } catch (error, stack) {
          _logger.warning(
            'YouTubeMusicRepo',
            'Offline stale cache decode failed for key=$cacheKey: $error',
            error: error,
            stackTrace: stack,
          );
        }
      }
      return const Result.failure(
        NetworkFailure(
          'Offline mode active. Cached discovery data is unavailable.',
          isOffline: true,
        ),
      );
    }

    final remoteResult = await _runRemoteWithRetry(fetchRemote);
    switch (remoteResult) {
      case Success<T>(:final value):
        await _cache.write(cacheKey, encode(value), ttl: ttl);
        return Result.success(CachedResponse<T>(data: value, isStale: false));
      case FailureResult<T>(:final failure):
        final stale = _cache.read(cacheKey, allowStale: true);
        if (stale != null) {
          try {
            return Result.success(
              CachedResponse<T>(data: decode(stale.payload), isStale: true),
            );
          } catch (error, stack) {
            _logger.warning(
              'YouTubeMusicRepo',
              'Fallback stale cache decode failed for key=$cacheKey: $error',
              error: error,
              stackTrace: stack,
            );
          }
        }
        return Result.failure(failure);
    }
  }

  Future<Result<T>> _runRemoteWithRetry<T>(
    Future<T> Function() operation,
  ) async {
    const backoff = <Duration>[
      Duration(milliseconds: 300),
      Duration(milliseconds: 600),
    ];

    for (var attempt = 0; attempt <= backoff.length; attempt++) {
      try {
        final data = await operation();
        return Result.success(data);
      } catch (error, stack) {
        if (error is AppFailure) {
          return Result.failure(error);
        }
        final mapped = _mapMetadataError(error);
        final shouldRetry =
            mapped is NetworkFailure && attempt < backoff.length;
        if (shouldRetry) {
          await _delay(backoff[attempt]);
          continue;
        }
        _logger.warning(
          'YouTubeMusicRepo',
          'Metadata request failed: ${mapped.message}',
          error: error,
          stackTrace: stack,
        );
        return Result.failure(mapped);
      }
    }
    return const Result.failure(
      NetworkFailure('Could not contact Orbitune streaming catalog.'),
    );
  }

  AppFailure _mapMetadataError(Object error) {
    if (error is AppFailure) {
      return error;
    }
    if (error is SocketException ||
        error is TimeoutException ||
        error is http.ClientException) {
      return NetworkFailure(
        'Unable to reach streaming catalog. Check your connection.',
        cause: error,
      );
    }
    if (error is FormatException || error is TypeError || error is RangeError) {
      return StreamUnavailableFailure(
        'Streaming catalog returned an unrecognized layout.',
        reason: StreamFailureReason.interfaceChanged,
        cause: error,
      );
    }
    final text = error.toString().toLowerCase();
    if (text.contains('invalid videoid') ||
        text.contains('404') ||
        text.contains('not found')) {
      return StreamUnavailableFailure(
        'Requested catalog item could not be found.',
        reason: StreamFailureReason.deleted,
        cause: error,
      );
    }
    if (text.contains('403') || text.contains('429')) {
      return StreamUnavailableFailure(
        'Streaming catalog temporarily rate-limited or blocked the request.',
        reason: StreamFailureReason.forbiddenOrSabr,
        cause: error,
      );
    }
    if (text.contains('socket') ||
        text.contains('timed out') ||
        text.contains('failed host lookup') ||
        text.contains('clientexception')) {
      return NetworkFailure(
        'Network error while fetching catalog metadata.',
        cause: error,
      );
    }
    return StreamUnavailableFailure(
      'Could not load catalog metadata.',
      reason: StreamFailureReason.interfaceChanged,
      cause: error,
    );
  }

  Future<List<YtmDiscoveryItem>> _safeGetUpNexts(String videoId) async {
    try {
      final list = await _client.getUpNexts(videoId);
      return list
          .where((UpNextsDetails item) => item.videoId.isNotEmpty)
          .map(
            (UpNextsDetails item) => YtmDiscoveryItem(
              id: item.videoId,
              kind: YtmItemKind.song,
              title: item.title,
              subtitle: _sanitizeArtistLabel(item.artists.name),
              artistId: item.artists.artistId,
              albumName: item.album?.name,
              albumId: item.album?.albumId,
              durationMs: item.duration * 1000,
              artworkUrl: _bestThumbnail(item.thumbnails),
            ),
          )
          .toList(growable: false);
    } catch (error, stack) {
      _logger.warning(
        'YouTubeMusicRepo',
        '_safeGetUpNexts failed for videoId=$videoId: $error',
        error: error,
        stackTrace: stack,
      );
      return const <YtmDiscoveryItem>[];
    }
  }

  Future<List<SongDetailed>> _safeGetArtistSongs(String artistId) async {
    try {
      return await _client.getArtistSongs(artistId);
    } catch (error, stack) {
      _logger.warning(
        'YouTubeMusicRepo',
        '_safeGetArtistSongs failed for artistId=$artistId: $error',
        error: error,
        stackTrace: stack,
      );
      return const <SongDetailed>[];
    }
  }

  Future<List<AlbumDetailed>> _safeGetArtistAlbums(String artistId) async {
    try {
      return await _client.getArtistAlbums(artistId);
    } catch (error, stack) {
      _logger.warning(
        'YouTubeMusicRepo',
        '_safeGetArtistAlbums failed for artistId=$artistId: $error',
        error: error,
        stackTrace: stack,
      );
      return const <AlbumDetailed>[];
    }
  }

  Future<List<AlbumDetailed>> _safeGetArtistSingles(String artistId) async {
    try {
      return await _client.getArtistSingles(artistId);
    } catch (error, stack) {
      _logger.warning(
        'YouTubeMusicRepo',
        '_safeGetArtistSingles failed for artistId=$artistId: $error',
        error: error,
        stackTrace: stack,
      );
      return const <AlbumDetailed>[];
    }
  }

  YtmHomeSection _mapHomeSection(HomeSection section) {
    final items = <YtmDiscoveryItem>[];
    for (final Object? entry in section.contents) {
      if (entry is SongDetailed) {
        items.add(_mapSongDetailed(entry));
      } else if (entry is VideoDetailed) {
        items.add(_mapVideoDetailed(entry));
      } else if (entry is AlbumDetailed) {
        items.add(_mapAlbumDetailed(entry));
      } else if (entry is ArtistDetailed) {
        items.add(_mapArtistDetailed(entry));
      } else if (entry is PlaylistDetailed) {
        items.add(_mapPlaylistDetailed(entry));
      }
    }
    final slug = section.title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return YtmHomeSection(
      id: slug.isEmpty ? 'section_${section.title.hashCode}' : slug,
      title: section.title,
      categoryTag: _classifySectionTag(section.title),
      items: items,
    );
  }

  String _classifySectionTag(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('trend')) return 'trending';
    if (lower.contains('new') || lower.contains('release')) {
      return 'newReleases';
    }
    if (lower.contains('chart')) return 'charts';
    if (lower.contains('album')) return 'popularAlbums';
    if (lower.contains('artist')) return 'popularArtists';
    if (lower.contains('playlist') || lower.contains('mix')) {
      return 'recommendedPlaylists';
    }
    if (lower.contains('quick') ||
        lower.contains('pick') ||
        lower.contains('song')) {
      return 'popularSongs';
    }
    return 'suggestedMusic';
  }

  YtmSearchResults _groupSearchResults(String query, List<SearchResult> raw) {
    final all = <YtmDiscoveryItem>[];
    final songs = <YtmDiscoveryItem>[];
    final artists = <YtmDiscoveryItem>[];
    final albums = <YtmDiscoveryItem>[];
    final playlists = <YtmDiscoveryItem>[];
    final videos = <YtmDiscoveryItem>[];

    for (final result in raw) {
      switch (result) {
        case SongDetailed():
          final mapped = _mapSongDetailed(result);
          all.add(mapped);
          songs.add(mapped);
        case SongDetailedSearchResult(:final songDetailed):
          final mapped = _mapSongDetailed(songDetailed);
          all.add(mapped);
          songs.add(mapped);
        case VideoDetailed():
          final mapped = _mapVideoDetailed(result);
          all.add(mapped);
          videos.add(mapped);
        case VideoDetailedSearchResult(:final videoDetailed):
          final mapped = _mapVideoDetailed(videoDetailed);
          all.add(mapped);
          videos.add(mapped);
        case ArtistDetailed():
          final mapped = _mapArtistDetailed(result);
          all.add(mapped);
          artists.add(mapped);
        case ArtistDetailedSearchResult(:final artistDetailed):
          final mapped = _mapArtistDetailed(artistDetailed);
          all.add(mapped);
          artists.add(mapped);
        case ArtistFull():
          final mapped = YtmDiscoveryItem(
            id: result.artistId,
            kind: YtmItemKind.artist,
            title: result.name,
            subtitle: 'Artist',
            artistId: result.artistId,
            artworkUrl: _bestThumbnail(result.thumbnails),
          );
          all.add(mapped);
          artists.add(mapped);
        case AlbumDetailed():
          final mapped = _mapAlbumDetailed(result);
          all.add(mapped);
          albums.add(mapped);
        case AlbumDetailedSearchResult(:final albumDetailed):
          final mapped = _mapAlbumDetailed(albumDetailed);
          all.add(mapped);
          albums.add(mapped);
        case PlaylistDetailed():
          final mapped = _mapPlaylistDetailed(result);
          all.add(mapped);
          playlists.add(mapped);
        case PlaylistDetailedSearchResult(:final playlistDetailed):
          final mapped = _mapPlaylistDetailed(playlistDetailed);
          all.add(mapped);
          playlists.add(mapped);
      }
    }

    return YtmSearchResults(
      query: query,
      allItems: all,
      songs: songs,
      artists: artists,
      albums: albums,
      playlists: playlists,
      videos: videos,
    );
  }

  static final RegExp _durationLikePattern = RegExp(
    r'^\d{1,2}:\d{2}(:\d{2})?$',
  );
  static final RegExp _viewsOrPlaysPattern = RegExp(
    r'^[\d,.]+\s*[KMBkmb]?\s+(views?|plays?|subscribers?|monthly audience)$',
    caseSensitive: false,
  );
  static const Set<String> _nonArtistTokens = <String>{
    '•',
    '&',
    ',',
    'song',
    'video',
    'episode',
    'album',
    'single',
    'ep',
    'playlist',
    'artist',
    'profile',
    'podcast',
  };

  bool _isNonArtistToken(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return true;
    if (_nonArtistTokens.contains(trimmed.toLowerCase())) return true;
    if (_durationLikePattern.hasMatch(trimmed)) return true;
    if (_viewsOrPlaysPattern.hasMatch(trimmed)) return true;
    return false;
  }

  String _sanitizeArtistLabel(String raw, {String? fallback}) {
    final normalized = Track.normalizeArtistName(raw);
    if (_isNonArtistToken(normalized)) {
      final fb = Track.normalizeArtistName(fallback ?? '');
      return _isNonArtistToken(fb) ? '' : fb;
    }
    return normalized;
  }

  String _cleanTwoRowSubtitle(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final parts = trimmed
        .split('•')
        .map(Track.normalizeArtistName)
        .where((String s) => !_isNonArtistToken(s))
        .toList(growable: false);
    if (parts.isEmpty) {
      return '';
    }
    return parts.first;
  }

  bool _isKnownNonArtistToken(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    final lower = trimmed.toLowerCase();
    return lower == 'video' ||
        lower == 'song' ||
        _durationLikePattern.hasMatch(trimmed);
  }

  void _logMissingArtist({
    required String source,
    required String id,
    required String rawArtist,
  }) {
    final key = '$source:$id';
    if (_loggedMissingArtistKeys.contains(key)) {
      return;
    }
    if (_loggedMissingArtistKeys.length >= _maxLoggedMissingArtistKeys) {
      _loggedMissingArtistKeys.remove(_loggedMissingArtistKeys.first);
    }
    _loggedMissingArtistKeys.add(key);
    final message =
        'Missing/unknown artist in $source for id=$id (raw="$rawArtist")';
    if (_isKnownNonArtistToken(rawArtist)) {
      _logger.debug('YouTubeMusicRepo', message);
    } else {
      _logger.warning('YouTubeMusicRepo', message);
    }
  }

  YtmDiscoveryItem _mapSongDetailed(SongDetailed s, {String? fallbackArt}) {
    final artist = _sanitizeArtistLabel(s.artist.name);
    if (artist.isEmpty) {
      _logMissingArtist(
        source: '_mapSongDetailed',
        id: s.videoId,
        rawArtist: s.artist.name,
      );
    }
    return YtmDiscoveryItem(
      id: s.videoId,
      kind: YtmItemKind.song,
      title: s.name,
      subtitle: artist,
      artistId: s.artist.artistId,
      albumName: s.album?.name,
      albumId: s.album?.albumId,
      durationMs: (s.duration ?? 0) * 1000,
      artworkUrl: _bestThumbnail(s.thumbnails) ?? fallbackArt,
    );
  }

  YtmDiscoveryItem _mapVideoDetailed(VideoDetailed v) {
    final artist = _sanitizeArtistLabel(v.artist.name);
    if (artist.isEmpty) {
      _logMissingArtist(
        source: '_mapVideoDetailed',
        id: v.videoId,
        rawArtist: v.artist.name,
      );
    }
    return YtmDiscoveryItem(
      id: v.videoId,
      kind: YtmItemKind.video,
      title: v.name,
      subtitle: artist,
      artistId: v.artist.artistId,
      durationMs: (v.duration ?? 0) * 1000,
      artworkUrl: _bestThumbnail(v.thumbnails),
    );
  }

  YtmDiscoveryItem _mapAlbumDetailed(AlbumDetailed a) => YtmDiscoveryItem(
    id: a.albumId,
    kind: YtmItemKind.album,
    title: a.name,
    subtitle: _sanitizeArtistLabel(a.artist.name),
    artistId: a.artist.artistId,
    albumId: a.albumId,
    playlistId: a.playlistId,
    year: a.year,
    artworkUrl: _bestThumbnail(a.thumbnails),
  );

  YtmDiscoveryItem _mapArtistDetailed(ArtistDetailed a) => YtmDiscoveryItem(
    id: a.artistId,
    kind: YtmItemKind.artist,
    title: Track.normalizeArtistName(a.name),
    subtitle: 'Artist',
    artistId: a.artistId,
    artworkUrl: _bestThumbnail(a.thumbnails),
  );

  YtmDiscoveryItem _mapPlaylistDetailed(PlaylistDetailed p) {
    final author = _sanitizeArtistLabel(p.artist.name);
    return YtmDiscoveryItem(
      id: p.playlistId,
      kind: YtmItemKind.playlist,
      title: p.name,
      subtitle: author.isEmpty ? 'Playlist' : author,
      artistId: p.artist.artistId,
      playlistId: p.playlistId,
      artworkUrl: _bestThumbnail(p.thumbnails),
    );
  }

  YtmChartsData _parseChartsRaw(Map<String, Object?> raw) {
    final responsiveItems = _collectRenderers(
      raw,
      'musicResponsiveListItemRenderer',
    );
    final twoRowItems = _collectRenderers(raw, 'musicTwoRowItemRenderer');

    final songs = <YtmDiscoveryItem>[];
    final videos = <YtmDiscoveryItem>[];
    final artists = <YtmDiscoveryItem>[];
    final playlists = <YtmDiscoveryItem>[];

    for (final item in responsiveItems) {
      final parsed = _parseResponsiveItem(item);
      if (parsed == null) continue;
      switch (parsed.kind) {
        case YtmItemKind.song:
          songs.add(parsed);
        case YtmItemKind.video:
          videos.add(parsed);
        case YtmItemKind.artist:
          artists.add(parsed);
        case YtmItemKind.album:
        case YtmItemKind.playlist:
          playlists.add(parsed);
      }
    }

    for (final item in twoRowItems) {
      final parsed = _parseTwoRowRenderer(item);
      if (parsed == null) continue;
      switch (parsed.kind) {
        case YtmItemKind.song:
          songs.add(parsed);
        case YtmItemKind.video:
          videos.add(parsed);
        case YtmItemKind.artist:
          artists.add(parsed);
        case YtmItemKind.album:
        case YtmItemKind.playlist:
          playlists.add(parsed);
      }
    }

    return YtmChartsData(
      trendingSongs: songs,
      topVideos: videos,
      topArtists: artists,
      chartPlaylists: playlists,
    );
  }

  ({List<YtmCategoryTile> genres, List<YtmCategoryTile> moods})
  _parseMoodsAndGenres(Map<String, Object?> raw) {
    final genres = <YtmCategoryTile>[];
    final moods = <YtmCategoryTile>[];

    final grids = _collectRenderers(raw, 'gridRenderer');
    for (var i = 0; i < grids.length; i++) {
      final buttons = _collectRenderers(
        grids[i],
        'musicNavigationButtonRenderer',
      );
      final isMoodSection = i == 0;
      for (final btn in buttons) {
        final title = _extractRunsText(_asMap(btn['buttonText']));
        final clickEndpoint = _asMap(btn['clickCommand']);
        final browseEndpoint = _asMap(clickEndpoint['browseEndpoint']);
        final browseId = browseEndpoint['browseId'] as String? ?? '';
        final params = browseEndpoint['params'] as String?;
        final solid = _asMap(btn['solid']);
        final leftStripe = (solid['leftStripeColor'] as num?)?.toInt();

        if (title.isEmpty || browseId.isEmpty) continue;
        final tile = YtmCategoryTile(
          id: '${browseId}_${params ?? title}',
          title: title,
          browseId: browseId,
          params: params,
          isMood: isMoodSection,
          accentColorValue: leftStripe,
        );
        if (isMoodSection) {
          moods.add(tile);
        } else {
          genres.add(tile);
        }
      }
    }

    return (genres: genres, moods: moods);
  }

  ({List<YtmDiscoveryItem> releases, List<YtmDiscoveryItem> albums})
  _parseNewReleases(Map<String, Object?> raw) {
    final items = _collectRenderers(raw, 'musicTwoRowItemRenderer')
        .map(_parseTwoRowRenderer)
        .whereType<YtmDiscoveryItem>()
        .toList(growable: false);
    final albums = items
        .where((YtmDiscoveryItem e) => e.kind == YtmItemKind.album)
        .toList(growable: false);
    return (releases: items, albums: albums);
  }

  YtmDiscoveryItem? _parseResponsiveItem(Map<String, Object?> item) {
    final flexColumns = _asList(item['flexColumns']);
    final columnTexts = <List<String>>[];
    final artistRuns = <String>[];
    String? artistId;
    String? albumId;

    for (final col in flexColumns) {
      final colMap = _asMap(col);
      final textMap = _asMap(
        _asMap(colMap['musicResponsiveListItemFlexColumnRenderer'])['text'],
      );
      final runs = _asList(textMap['runs']);
      final colTokens = <String>[];
      for (final run in runs) {
        final runMap = _asMap(run);
        final rawText = runMap['text'] as String?;
        final trimmedText = rawText?.trim() ?? '';
        final browseEndpoint = _asMap(
          _asMap(runMap['navigationEndpoint'])['browseEndpoint'],
        );
        final browseId = browseEndpoint['browseId'] as String?;
        final pageType =
            _asMap(
                  _asMap(
                    browseEndpoint['browseEndpointContextSupportedConfigs'],
                  )['browseEndpointContextMusicConfig'],
                )['pageType']
                as String?;

        if (browseId != null) {
          if (browseId.startsWith('UC') ||
              pageType == 'MUSIC_PAGE_TYPE_ARTIST' ||
              pageType == 'MUSIC_PAGE_TYPE_USER_CHANNEL') {
            artistId ??= browseId;
            if (trimmedText.isNotEmpty) {
              final normalizedRun = Track.normalizeArtistName(trimmedText);
              if (normalizedRun.isNotEmpty) {
                artistRuns.add(normalizedRun);
              }
            }
          } else if (browseId.startsWith('MPREb') ||
              pageType == 'MUSIC_PAGE_TYPE_ALBUM') {
            albumId ??= browseId;
          }
        }
        if (trimmedText.isNotEmpty && trimmedText != '•') {
          colTokens.add(trimmedText);
        }
      }
      columnTexts.add(colTokens);
    }

    final title = (columnTexts.isNotEmpty && columnTexts.first.isNotEmpty)
        ? columnTexts.first.join(' ')
        : '';
    var subtitle = artistRuns.join(' & ');
    if (subtitle.isEmpty && columnTexts.length > 1) {
      final fallbackTokens = columnTexts[1]
          .map(Track.normalizeArtistName)
          .where((String t) => !_isNonArtistToken(t))
          .toList(growable: false);
      if (fallbackTokens.isNotEmpty) {
        subtitle = fallbackTokens.first;
      }
    }
    final artwork = _extractThumbnailsUrl(item);

    final navBrowse = _asMap(
      _asMap(item['navigationEndpoint'])['browseEndpoint'],
    );
    final browseId = navBrowse['browseId'] as String?;
    final videoId = _findNestedString(item, 'videoId');

    if (videoId != null && videoId.isNotEmpty) {
      final pageType = _findNestedString(item, 'musicVideoType');
      final isVideo = pageType == 'MUSIC_VIDEO_TYPE_OMV';
      if (subtitle.isEmpty) {
        _logMissingArtist(
          source: '_parseResponsiveItem',
          id: videoId,
          rawArtist: columnTexts.length > 1 ? columnTexts[1].join(' | ') : '',
        );
      }
      return YtmDiscoveryItem(
        id: videoId,
        kind: isVideo ? YtmItemKind.video : YtmItemKind.song,
        title: title,
        subtitle: subtitle,
        artistId: artistId,
        albumId: albumId,
        artworkUrl: artwork,
      );
    }

    if (browseId != null && browseId.isNotEmpty) {
      final kind = browseId.startsWith('UC')
          ? YtmItemKind.artist
          : (browseId.startsWith('MPREb')
                ? YtmItemKind.album
                : YtmItemKind.playlist);
      return YtmDiscoveryItem(
        id: browseId,
        kind: kind,
        title: title,
        subtitle: subtitle.isEmpty ? kind.name : subtitle,
        artistId: kind == YtmItemKind.artist ? browseId : artistId,
        albumId: kind == YtmItemKind.album ? browseId : null,
        playlistId: kind == YtmItemKind.playlist ? browseId : null,
        artworkUrl: artwork,
      );
    }
    return null;
  }

  YtmDiscoveryItem? _parseTwoRowRenderer(Map<String, Object?> item) {
    final title = _extractRunsText(_asMap(item['title']));
    final subtitle = _cleanTwoRowSubtitle(
      _extractRunsText(_asMap(item['subtitle'])),
    );
    if (title.isEmpty) return null;

    final artwork = _extractThumbnailsUrl(item);
    final nav = _asMap(item['navigationEndpoint']);
    final watch = _asMap(nav['watchEndpoint']);
    final videoId = watch['videoId'] as String?;
    final browse = _asMap(nav['browseEndpoint']);
    final browseId = browse['browseId'] as String?;
    final pageType =
        _asMap(
              _asMap(
                browse['browseEndpointContextSupportedConfigs'],
              )['browseEndpointContextMusicConfig'],
            )['pageType']
            as String?;

    if (videoId != null && videoId.isNotEmpty) {
      if (subtitle.isEmpty) {
        _logMissingArtist(
          source: '_parseTwoRowRenderer',
          id: videoId,
          rawArtist: _extractRunsText(_asMap(item['subtitle'])),
        );
      }
      return YtmDiscoveryItem(
        id: videoId,
        kind: YtmItemKind.song,
        title: title,
        subtitle: subtitle,
        artworkUrl: artwork,
      );
    }

    if (browseId != null && browseId.isNotEmpty) {
      final kind = switch (pageType) {
        'MUSIC_PAGE_TYPE_ALBUM' => YtmItemKind.album,
        'MUSIC_PAGE_TYPE_ARTIST' => YtmItemKind.artist,
        'MUSIC_PAGE_TYPE_PLAYLIST' => YtmItemKind.playlist,
        _ when browseId.startsWith('UC') => YtmItemKind.artist,
        _ when browseId.startsWith('MPREb') => YtmItemKind.album,
        _ => YtmItemKind.playlist,
      };
      return YtmDiscoveryItem(
        id: browseId,
        kind: kind,
        title: title,
        subtitle: subtitle,
        artistId: kind == YtmItemKind.artist ? browseId : null,
        albumId: kind == YtmItemKind.album ? browseId : null,
        playlistId: kind == YtmItemKind.playlist ? browseId : null,
        artworkUrl: artwork,
      );
    }
    return null;
  }

  List<Map<String, Object?>> _collectRenderers(
    Object? root,
    String rendererKey,
  ) {
    final out = <Map<String, Object?>>[];
    void walk(Object? node) {
      if (node is Map) {
        for (final entry in node.entries) {
          if (entry.key.toString() == rendererKey && entry.value is Map) {
            out.add(_asMap(entry.value));
          }
          walk(entry.value);
        }
      } else if (node is List) {
        for (final item in node) {
          walk(item);
        }
      }
    }

    walk(root);
    return out;
  }

  String? _findNestedString(Object? node, String key) {
    if (node is Map) {
      for (final entry in node.entries) {
        if (entry.key.toString() == key && entry.value is String) {
          return entry.value as String;
        }
        final nested = _findNestedString(entry.value, key);
        if (nested != null) return nested;
      }
    } else if (node is List) {
      for (final item in node) {
        final nested = _findNestedString(item, key);
        if (nested != null) return nested;
      }
    }
    return null;
  }

  String _extractRunsText(Map<String, Object?> map) {
    final runs = _asList(map['runs']);
    if (runs.isEmpty) {
      return (map['simpleText'] as String? ?? '').trim();
    }
    return runs
        .map((Object? r) => _asMap(r)['text'] as String? ?? '')
        .join()
        .trim();
  }

  String? _extractThumbnailsUrl(Map<String, Object?> root) {
    final candidates = <Map<String, Object?>>[];
    void collectThumbnails(Object? node) {
      if (node is Map) {
        for (final entry in node.entries) {
          if (entry.key.toString() == 'thumbnails' && entry.value is List) {
            for (final item in entry.value as List<Object?>) {
              if (item is Map) {
                candidates.add(_asMap(item));
              }
            }
          } else {
            collectThumbnails(entry.value);
          }
        }
      } else if (node is List) {
        for (final item in node) {
          collectThumbnails(item);
        }
      }
    }

    final thumbRoot = root['thumbnail'] ?? root['thumbnailRenderer'] ?? root;
    collectThumbnails(thumbRoot);
    if (candidates.isEmpty && !identical(thumbRoot, root)) {
      collectThumbnails(root);
    }

    final valid = candidates.where((Map<String, Object?> m) {
      final url = m['url'] as String?;
      return url != null && url.trim().isNotEmpty;
    }).toList();
    if (valid.isEmpty) return null;

    valid.sort((Map<String, Object?> a, Map<String, Object?> b) {
      final wa = (a['width'] as num?)?.toInt() ?? 0;
      final wb = (b['width'] as num?)?.toInt() ?? 0;
      return wa.compareTo(wb);
    });
    final rawUrl = (valid.last['url'] as String).trim();
    return rawUrl.startsWith('//') ? 'https:$rawUrl' : rawUrl;
  }

  String? _bestThumbnail(List<ThumbnailFull> thumbnails) {
    if (thumbnails.isEmpty) return null;
    final sorted = List<ThumbnailFull>.of(thumbnails)
      ..sort((ThumbnailFull a, ThumbnailFull b) => a.width.compareTo(b.width));
    final rawUrl = sorted.last.url.trim();
    return rawUrl.startsWith('//') ? 'https:$rawUrl' : rawUrl;
  }

  Map<String, Object?> _asMap(Object? raw) {
    if (raw is Map<String, Object?>) return raw;
    if (raw is Map) {
      return raw.map((Object? k, Object? v) => MapEntry(k.toString(), v));
    }
    return const <String, Object?>{};
  }

  List<Object?> _asList(Object? raw) {
    if (raw is List<Object?>) return raw;
    if (raw is List) return List<Object?>.of(raw);
    return const <Object?>[];
  }
}
