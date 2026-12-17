// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'radio_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RadioStation _$RadioStationFromJson(Map<String, dynamic> json) =>
    _RadioStation(
      id: json['id'] as String,
      name: json['name'] as String,
      streamUrl: json['streamUrl'] as String,
      category: json['category'] as String?,
      artworkUrl: json['artworkUrl'] as String?,
      country: json['country'] as String?,
      codec: json['codec'] as String?,
      bitrateKbps: (json['bitrateKbps'] as num?)?.toInt(),
      isFavorite: json['isFavorite'] as bool? ?? false,
      isCustom: json['isCustom'] as bool? ?? true,
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$RadioStationToJson(_RadioStation instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'streamUrl': instance.streamUrl,
      'category': instance.category,
      'artworkUrl': instance.artworkUrl,
      'country': instance.country,
      'codec': instance.codec,
      'bitrateKbps': instance.bitrateKbps,
      'isFavorite': instance.isFavorite,
      'isCustom': instance.isCustom,
      'createdAtMs': instance.createdAtMs,
    };
