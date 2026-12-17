// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'download_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DownloadTaskRecord _$DownloadTaskRecordFromJson(Map<String, dynamic> json) =>
    _DownloadTaskRecord(
      id: json['id'] as String,
      trackId: json['trackId'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      album: json['album'] as String?,
      artworkUrl: json['artworkUrl'] as String?,
      sourceUrl: json['sourceUrl'] as String,
      localPath: json['localPath'] as String,
      status: $enumDecode(_$DownloadStatusEnumMap, json['status']),
      bytesReceived: (json['bytesReceived'] as num?)?.toInt() ?? 0,
      totalBytes: (json['totalBytes'] as num?)?.toInt() ?? 0,
      sha256: json['sha256'] as String?,
      errorMessage: json['errorMessage'] as String?,
      createdAtMs: (json['createdAtMs'] as num).toInt(),
      updatedAtMs: (json['updatedAtMs'] as num).toInt(),
    );

Map<String, dynamic> _$DownloadTaskRecordToJson(_DownloadTaskRecord instance) =>
    <String, dynamic>{
      'id': instance.id,
      'trackId': instance.trackId,
      'title': instance.title,
      'artist': instance.artist,
      'album': instance.album,
      'artworkUrl': instance.artworkUrl,
      'sourceUrl': instance.sourceUrl,
      'localPath': instance.localPath,
      'status': _$DownloadStatusEnumMap[instance.status]!,
      'bytesReceived': instance.bytesReceived,
      'totalBytes': instance.totalBytes,
      'sha256': instance.sha256,
      'errorMessage': instance.errorMessage,
      'createdAtMs': instance.createdAtMs,
      'updatedAtMs': instance.updatedAtMs,
    };

const _$DownloadStatusEnumMap = {
  DownloadStatus.queued: 'queued',
  DownloadStatus.downloading: 'downloading',
  DownloadStatus.paused: 'paused',
  DownloadStatus.completed: 'completed',
  DownloadStatus.failed: 'failed',
  DownloadStatus.canceled: 'canceled',
};
