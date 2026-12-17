// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'track.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Track _$TrackFromJson(Map<String, dynamic> json) => _Track(
  id: json['id'] as String,
  sourceType: $enumDecode(_$TrackSourceTypeEnumMap, json['sourceType']),
  externalId: json['externalId'] as String?,
  title: json['title'] as String,
  artist: json['artist'] as String,
  album: json['album'] as String?,
  albumId: json['albumId'] as String?,
  artistId: json['artistId'] as String?,
  durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
  artworkUrl: json['artworkUrl'] as String?,
  localPath: json['localPath'] as String?,
  fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt(),
  codec:
      $enumDecodeNullable(_$AudioCodecEnumMap, json['codec']) ??
      AudioCodec.unknown,
  bitrateKbps: (json['bitrateKbps'] as num?)?.toInt(),
  replayGainDb: (json['replayGainDb'] as num?)?.toDouble(),
  isDownloadable: json['isDownloadable'] as bool? ?? false,
  playCount: (json['playCount'] as num?)?.toInt() ?? 0,
  lastPlayedAtMs: (json['lastPlayedAtMs'] as num?)?.toInt(),
  createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
  updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
  streamUri: json['streamUri'] as String?,
  headers: (json['headers'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, e as String),
  ),
  isLiveStream: json['isLiveStream'] as bool? ?? false,
);

Map<String, dynamic> _$TrackToJson(_Track instance) => <String, dynamic>{
  'id': instance.id,
  'sourceType': _$TrackSourceTypeEnumMap[instance.sourceType]!,
  'externalId': instance.externalId,
  'title': instance.title,
  'artist': instance.artist,
  'album': instance.album,
  'albumId': instance.albumId,
  'artistId': instance.artistId,
  'durationMs': instance.durationMs,
  'artworkUrl': instance.artworkUrl,
  'localPath': instance.localPath,
  'fileSizeBytes': instance.fileSizeBytes,
  'codec': _$AudioCodecEnumMap[instance.codec]!,
  'bitrateKbps': instance.bitrateKbps,
  'replayGainDb': instance.replayGainDb,
  'isDownloadable': instance.isDownloadable,
  'playCount': instance.playCount,
  'lastPlayedAtMs': instance.lastPlayedAtMs,
  'createdAtMs': instance.createdAtMs,
  'updatedAtMs': instance.updatedAtMs,
  'streamUri': instance.streamUri,
  'headers': instance.headers,
  'isLiveStream': instance.isLiveStream,
};

const _$TrackSourceTypeEnumMap = {
  TrackSourceType.youtubeMusic: 'youtubeMusic',
  TrackSourceType.local: 'local',
  TrackSourceType.download: 'download',
  TrackSourceType.directUrl: 'directUrl',
  TrackSourceType.radio: 'radio',
};

const _$AudioCodecEnumMap = {
  AudioCodec.mp3: 'mp3',
  AudioCodec.aac: 'aac',
  AudioCodec.flac: 'flac',
  AudioCodec.ogg: 'ogg',
  AudioCodec.wav: 'wav',
  AudioCodec.hls: 'hls',
  AudioCodec.m3u8: 'm3u8',
  AudioCodec.unknown: 'unknown',
};
