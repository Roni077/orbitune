// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ytm_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_YtmDiscoveryItem _$YtmDiscoveryItemFromJson(Map<String, dynamic> json) =>
    _YtmDiscoveryItem(
      id: json['id'] as String,
      kind: $enumDecode(_$YtmItemKindEnumMap, json['kind']),
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      artworkUrl: json['artworkUrl'] as String?,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      artistId: json['artistId'] as String?,
      albumName: json['albumName'] as String?,
      albumId: json['albumId'] as String?,
      playlistId: json['playlistId'] as String?,
      year: (json['year'] as num?)?.toInt(),
    );

Map<String, dynamic> _$YtmDiscoveryItemToJson(_YtmDiscoveryItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'kind': _$YtmItemKindEnumMap[instance.kind]!,
      'title': instance.title,
      'subtitle': instance.subtitle,
      'artworkUrl': instance.artworkUrl,
      'durationMs': instance.durationMs,
      'artistId': instance.artistId,
      'albumName': instance.albumName,
      'albumId': instance.albumId,
      'playlistId': instance.playlistId,
      'year': instance.year,
    };

const _$YtmItemKindEnumMap = {
  YtmItemKind.song: 'song',
  YtmItemKind.video: 'video',
  YtmItemKind.album: 'album',
  YtmItemKind.artist: 'artist',
  YtmItemKind.playlist: 'playlist',
};

_YtmHomeSection _$YtmHomeSectionFromJson(Map<String, dynamic> json) =>
    _YtmHomeSection(
      id: json['id'] as String,
      title: json['title'] as String,
      categoryTag: json['categoryTag'] as String? ?? 'suggested',
      items:
          (json['items'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
    );

Map<String, dynamic> _$YtmHomeSectionToJson(_YtmHomeSection instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'categoryTag': instance.categoryTag,
      'items': instance.items,
    };

_YtmCategoryTile _$YtmCategoryTileFromJson(Map<String, dynamic> json) =>
    _YtmCategoryTile(
      id: json['id'] as String,
      title: json['title'] as String,
      browseId: json['browseId'] as String,
      params: json['params'] as String?,
      isMood: json['isMood'] as bool? ?? false,
      accentColorValue: (json['accentColorValue'] as num?)?.toInt(),
    );

Map<String, dynamic> _$YtmCategoryTileToJson(_YtmCategoryTile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'browseId': instance.browseId,
      'params': instance.params,
      'isMood': instance.isMood,
      'accentColorValue': instance.accentColorValue,
    };

_YtmChartsData _$YtmChartsDataFromJson(Map<String, dynamic> json) =>
    _YtmChartsData(
      trendingSongs:
          (json['trendingSongs'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      topVideos:
          (json['topVideos'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      topArtists:
          (json['topArtists'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      chartPlaylists:
          (json['chartPlaylists'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
    );

Map<String, dynamic> _$YtmChartsDataToJson(_YtmChartsData instance) =>
    <String, dynamic>{
      'trendingSongs': instance.trendingSongs,
      'topVideos': instance.topVideos,
      'topArtists': instance.topArtists,
      'chartPlaylists': instance.chartPlaylists,
    };

_YtmExploreData _$YtmExploreDataFromJson(Map<String, dynamic> json) =>
    _YtmExploreData(
      charts: YtmChartsData.fromJson(json['charts'] as Map<String, dynamic>),
      newReleases:
          (json['newReleases'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      popularAlbums:
          (json['popularAlbums'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      genres:
          (json['genres'] as List<dynamic>?)
              ?.map((e) => YtmCategoryTile.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmCategoryTile>[],
      moods:
          (json['moods'] as List<dynamic>?)
              ?.map((e) => YtmCategoryTile.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmCategoryTile>[],
    );

Map<String, dynamic> _$YtmExploreDataToJson(_YtmExploreData instance) =>
    <String, dynamic>{
      'charts': instance.charts,
      'newReleases': instance.newReleases,
      'popularAlbums': instance.popularAlbums,
      'genres': instance.genres,
      'moods': instance.moods,
    };

_YtmSearchResults _$YtmSearchResultsFromJson(Map<String, dynamic> json) =>
    _YtmSearchResults(
      query: json['query'] as String,
      allItems:
          (json['allItems'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      songs:
          (json['songs'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      artists:
          (json['artists'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      albums:
          (json['albums'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      playlists:
          (json['playlists'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      videos:
          (json['videos'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
    );

Map<String, dynamic> _$YtmSearchResultsToJson(_YtmSearchResults instance) =>
    <String, dynamic>{
      'query': instance.query,
      'allItems': instance.allItems,
      'songs': instance.songs,
      'artists': instance.artists,
      'albums': instance.albums,
      'playlists': instance.playlists,
      'videos': instance.videos,
    };

_YtmSongDetails _$YtmSongDetailsFromJson(Map<String, dynamic> json) =>
    _YtmSongDetails(
      track: Track.fromJson(json['track'] as Map<String, dynamic>),
      description: json['description'] as String?,
      relatedSongs:
          (json['relatedSongs'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      suggestedTracks:
          (json['suggestedTracks'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
    );

Map<String, dynamic> _$YtmSongDetailsToJson(_YtmSongDetails instance) =>
    <String, dynamic>{
      'track': instance.track,
      'description': instance.description,
      'relatedSongs': instance.relatedSongs,
      'suggestedTracks': instance.suggestedTracks,
    };

_YtmArtistDetails _$YtmArtistDetailsFromJson(Map<String, dynamic> json) =>
    _YtmArtistDetails(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      artworkUrl: json['artworkUrl'] as String?,
      topSongs:
          (json['topSongs'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      albums:
          (json['albums'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      singles:
          (json['singles'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      videos:
          (json['videos'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      featuredPlaylists:
          (json['featuredPlaylists'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
      similarArtists:
          (json['similarArtists'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
    );

Map<String, dynamic> _$YtmArtistDetailsToJson(_YtmArtistDetails instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'artworkUrl': instance.artworkUrl,
      'topSongs': instance.topSongs,
      'albums': instance.albums,
      'singles': instance.singles,
      'videos': instance.videos,
      'featuredPlaylists': instance.featuredPlaylists,
      'similarArtists': instance.similarArtists,
    };

_YtmAlbumDetails _$YtmAlbumDetailsFromJson(Map<String, dynamic> json) =>
    _YtmAlbumDetails(
      id: json['id'] as String,
      playlistId: json['playlistId'] as String,
      title: json['title'] as String,
      artistName: json['artistName'] as String,
      artistId: json['artistId'] as String?,
      year: (json['year'] as num?)?.toInt(),
      description: json['description'] as String?,
      artworkUrl: json['artworkUrl'] as String?,
      tracks:
          (json['tracks'] as List<dynamic>?)
              ?.map((e) => YtmDiscoveryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <YtmDiscoveryItem>[],
    );

Map<String, dynamic> _$YtmAlbumDetailsToJson(_YtmAlbumDetails instance) =>
    <String, dynamic>{
      'id': instance.id,
      'playlistId': instance.playlistId,
      'title': instance.title,
      'artistName': instance.artistName,
      'artistId': instance.artistId,
      'year': instance.year,
      'description': instance.description,
      'artworkUrl': instance.artworkUrl,
      'tracks': instance.tracks,
    };

_YtmPlaylistDetails _$YtmPlaylistDetailsFromJson(Map<String, dynamic> json) =>
    _YtmPlaylistDetails(
      id: json['id'] as String,
      title: json['title'] as String,
      authorName: json['authorName'] as String,
      authorId: json['authorId'] as String?,
      description: json['description'] as String?,
      artworkUrl: json['artworkUrl'] as String?,
      trackCount: (json['trackCount'] as num?)?.toInt() ?? 0,
      isLocal: json['isLocal'] as bool? ?? false,
      tracks:
          (json['tracks'] as List<dynamic>?)
              ?.map((e) => Track.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <Track>[],
    );

Map<String, dynamic> _$YtmPlaylistDetailsToJson(_YtmPlaylistDetails instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'authorName': instance.authorName,
      'authorId': instance.authorId,
      'description': instance.description,
      'artworkUrl': instance.artworkUrl,
      'trackCount': instance.trackCount,
      'isLocal': instance.isLocal,
      'tracks': instance.tracks,
    };
