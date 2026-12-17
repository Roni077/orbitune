// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_LyricsEntry _$LyricsEntryFromJson(Map<String, dynamic> json) => _LyricsEntry(
  trackKey: json['trackKey'] as String,
  syncedLrc: json['syncedLrc'] as String?,
  plainLyrics: json['plainLyrics'] as String?,
  source: $enumDecode(_$LyricsSourceEnumMap, json['source']),
  offsetMs: (json['offsetMs'] as num?)?.toInt() ?? 0,
  updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$LyricsEntryToJson(_LyricsEntry instance) =>
    <String, dynamic>{
      'trackKey': instance.trackKey,
      'syncedLrc': instance.syncedLrc,
      'plainLyrics': instance.plainLyrics,
      'source': _$LyricsSourceEnumMap[instance.source]!,
      'offsetMs': instance.offsetMs,
      'updatedAtMs': instance.updatedAtMs,
    };

const _$LyricsSourceEnumMap = {
  LyricsSource.embedded: 'embedded',
  LyricsSource.lrcSidecar: 'lrcSidecar',
  LyricsSource.imported: 'imported',
  LyricsSource.ytMusic: 'ytMusic',
  LyricsSource.lrclib: 'lrclib',
};
