// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'equalizer_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EqualizerProfile _$EqualizerProfileFromJson(Map<String, dynamic> json) =>
    _EqualizerProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      isPreset: json['isPreset'] as bool? ?? false,
      bandGainsDb: (json['bandGainsDb'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList(),
      bassBoost: (json['bassBoost'] as num?)?.toInt() ?? 0,
      virtualizer: (json['virtualizer'] as num?)?.toInt() ?? 0,
      trebleDb: (json['trebleDb'] as num?)?.toDouble() ?? 0.0,
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      loudnessGainMb: (json['loudnessGainMb'] as num?)?.toInt() ?? 0,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$EqualizerProfileToJson(_EqualizerProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'isPreset': instance.isPreset,
      'bandGainsDb': instance.bandGainsDb,
      'bassBoost': instance.bassBoost,
      'virtualizer': instance.virtualizer,
      'trebleDb': instance.trebleDb,
      'balance': instance.balance,
      'loudnessGainMb': instance.loudnessGainMb,
      'updatedAtMs': instance.updatedAtMs,
    };
