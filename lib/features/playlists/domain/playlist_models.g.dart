// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'playlist_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SmartPlaylistRule _$SmartPlaylistRuleFromJson(Map<String, dynamic> json) =>
    _SmartPlaylistRule(
      kind: $enumDecode(_$SmartPlaylistKindEnumMap, json['kind']),
      sourceFilter: $enumDecodeNullable(
        _$TrackSourceTypeEnumMap,
        json['sourceFilter'],
      ),
      minPlayCount: (json['minPlayCount'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 50,
    );

Map<String, dynamic> _$SmartPlaylistRuleToJson(_SmartPlaylistRule instance) =>
    <String, dynamic>{
      'kind': _$SmartPlaylistKindEnumMap[instance.kind]!,
      'sourceFilter': _$TrackSourceTypeEnumMap[instance.sourceFilter],
      'minPlayCount': instance.minPlayCount,
      'limit': instance.limit,
    };

const _$SmartPlaylistKindEnumMap = {
  SmartPlaylistKind.mostPlayed: 'mostPlayed',
  SmartPlaylistKind.recentlyAdded: 'recentlyAdded',
  SmartPlaylistKind.favorites: 'favorites',
  SmartPlaylistKind.localOnly: 'localOnly',
  SmartPlaylistKind.downloadedOffline: 'downloadedOffline',
  SmartPlaylistKind.custom: 'custom',
};

const _$TrackSourceTypeEnumMap = {
  TrackSourceType.youtubeMusic: 'youtubeMusic',
  TrackSourceType.local: 'local',
  TrackSourceType.download: 'download',
  TrackSourceType.directUrl: 'directUrl',
  TrackSourceType.radio: 'radio',
};

_PlaylistSummary _$PlaylistSummaryFromJson(Map<String, dynamic> json) =>
    _PlaylistSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      artworkPath: json['artworkPath'] as String?,
      isSmart: json['isSmart'] as bool? ?? false,
      smartRule: json['smartRule'] == null
          ? null
          : SmartPlaylistRule.fromJson(
              json['smartRule'] as Map<String, dynamic>,
            ),
      isFavorite: json['isFavorite'] as bool? ?? false,
      isPinned: json['isPinned'] as bool? ?? false,
      collectionTag: json['collectionTag'] as String?,
      trackCount: (json['trackCount'] as num?)?.toInt() ?? 0,
      totalDurationMs: (json['totalDurationMs'] as num?)?.toInt() ?? 0,
      createdAtMs: (json['createdAtMs'] as num).toInt(),
      updatedAtMs: (json['updatedAtMs'] as num).toInt(),
    );

Map<String, dynamic> _$PlaylistSummaryToJson(_PlaylistSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'artworkPath': instance.artworkPath,
      'isSmart': instance.isSmart,
      'smartRule': instance.smartRule,
      'isFavorite': instance.isFavorite,
      'isPinned': instance.isPinned,
      'collectionTag': instance.collectionTag,
      'trackCount': instance.trackCount,
      'totalDurationMs': instance.totalDurationMs,
      'createdAtMs': instance.createdAtMs,
      'updatedAtMs': instance.updatedAtMs,
    };
