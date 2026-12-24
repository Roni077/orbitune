// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AppSettings _$AppSettingsFromJson(Map<String, dynamic> json) => _AppSettings(
  themeMode:
      $enumDecodeNullable(_$AppThemeModeEnumMap, json['themeMode']) ??
      AppThemeMode.dark,
  useDynamicColor: json['useDynamicColor'] as bool? ?? true,
  thumbnailQuality:
      $enumDecodeNullable(
        _$ThumbnailQualityPreferenceEnumMap,
        json['thumbnailQuality'],
      ) ??
      ThumbnailQualityPreference.high,
  localeCode: json['localeCode'] as String?,
  onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
  crossfadeSeconds:
      (json['crossfadeSeconds'] as num?)?.toInt() ??
      AppConstants.defaultCrossfadeSeconds,
  gaplessPlayback: json['gaplessPlayback'] as bool? ?? true,
  autoplayEnabled: json['autoplayEnabled'] as bool? ?? true,
  audioQuality:
      $enumDecodeNullable(
        _$AudioQualityPreferenceEnumMap,
        json['audioQuality'],
      ) ??
      AudioQualityPreference.high,
  playbackSpeed: (json['playbackSpeed'] as num?)?.toDouble() ?? 1.0,
  equalizerEnabled: json['equalizerEnabled'] as bool? ?? false,
  activeEqualizerPreset: json['activeEqualizerPreset'] as String? ?? 'Flat',
  volumeNormalization: json['volumeNormalization'] as bool? ?? false,
  replayGainEnabled: json['replayGainEnabled'] as bool? ?? true,
  replayGainPreampDb: (json['replayGainPreampDb'] as num?)?.toDouble() ?? 0.0,
  lyricsFontSize: (json['lyricsFontSize'] as num?)?.toDouble() ?? 22.0,
  lyricsAlignment:
      $enumDecodeNullable(_$LyricsAlignmentEnumMap, json['lyricsAlignment']) ??
      LyricsAlignment.center,
  lyricsBackgroundMode:
      $enumDecodeNullable(
        _$LyricsBackgroundModeEnumMap,
        json['lyricsBackgroundMode'],
      ) ??
      LyricsBackgroundMode.artworkGradient,
  streamingNetworkMode:
      $enumDecodeNullable(
        _$StreamingNetworkModeEnumMap,
        json['streamingNetworkMode'],
      ) ??
      StreamingNetworkMode.all,
  bufferProfile:
      $enumDecodeNullable(_$BufferProfileEnumMap, json['bufferProfile']) ??
      BufferProfile.balanced,
  downloadWifiOnly: json['downloadWifiOnly'] as bool? ?? true,
  downloadDirectoryPath: json['downloadDirectoryPath'] as String?,
  showNotifications: json['showNotifications'] as bool? ?? true,
  backgroundPlaybackEnabled: json['backgroundPlaybackEnabled'] as bool? ?? true,
  maxCacheSizeMb:
      (json['maxCacheSizeMb'] as num?)?.toInt() ??
      AppConstants.defaultMaxCacheSizeMb,
  autoSaveSessionLogs:
      json['autoSaveSessionLogs'] as bool? ??
      AppConstants.autoSaveSessionLogsDefault,
  homeSectionOrder:
      (json['homeSectionOrder'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      AppConstants.defaultHomeSectionOrder,
  hiddenHomeSections:
      (json['hiddenHomeSections'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
);

Map<String, dynamic> _$AppSettingsToJson(_AppSettings instance) =>
    <String, dynamic>{
      'themeMode': _$AppThemeModeEnumMap[instance.themeMode]!,
      'useDynamicColor': instance.useDynamicColor,
      'thumbnailQuality':
          _$ThumbnailQualityPreferenceEnumMap[instance.thumbnailQuality]!,
      'localeCode': instance.localeCode,
      'onboardingCompleted': instance.onboardingCompleted,
      'crossfadeSeconds': instance.crossfadeSeconds,
      'gaplessPlayback': instance.gaplessPlayback,
      'autoplayEnabled': instance.autoplayEnabled,
      'audioQuality': _$AudioQualityPreferenceEnumMap[instance.audioQuality]!,
      'playbackSpeed': instance.playbackSpeed,
      'equalizerEnabled': instance.equalizerEnabled,
      'activeEqualizerPreset': instance.activeEqualizerPreset,
      'volumeNormalization': instance.volumeNormalization,
      'replayGainEnabled': instance.replayGainEnabled,
      'replayGainPreampDb': instance.replayGainPreampDb,
      'lyricsFontSize': instance.lyricsFontSize,
      'lyricsAlignment': _$LyricsAlignmentEnumMap[instance.lyricsAlignment]!,
      'lyricsBackgroundMode':
          _$LyricsBackgroundModeEnumMap[instance.lyricsBackgroundMode]!,
      'streamingNetworkMode':
          _$StreamingNetworkModeEnumMap[instance.streamingNetworkMode]!,
      'bufferProfile': _$BufferProfileEnumMap[instance.bufferProfile]!,
      'downloadWifiOnly': instance.downloadWifiOnly,
      'downloadDirectoryPath': instance.downloadDirectoryPath,
      'showNotifications': instance.showNotifications,
      'backgroundPlaybackEnabled': instance.backgroundPlaybackEnabled,
      'maxCacheSizeMb': instance.maxCacheSizeMb,
      'autoSaveSessionLogs': instance.autoSaveSessionLogs,
      'homeSectionOrder': instance.homeSectionOrder,
      'hiddenHomeSections': instance.hiddenHomeSections,
    };

const _$AppThemeModeEnumMap = {
  AppThemeMode.system: 'system',
  AppThemeMode.light: 'light',
  AppThemeMode.dark: 'dark',
  AppThemeMode.amoled: 'amoled',
};

const _$ThumbnailQualityPreferenceEnumMap = {
  ThumbnailQualityPreference.low: 'low',
  ThumbnailQualityPreference.medium: 'medium',
  ThumbnailQualityPreference.high: 'high',
};

const _$AudioQualityPreferenceEnumMap = {
  AudioQualityPreference.low: 'low',
  AudioQualityPreference.medium: 'medium',
  AudioQualityPreference.high: 'high',
  AudioQualityPreference.lossless: 'lossless',
};

const _$LyricsAlignmentEnumMap = {
  LyricsAlignment.center: 'center',
  LyricsAlignment.start: 'start',
};

const _$LyricsBackgroundModeEnumMap = {
  LyricsBackgroundMode.artworkGradient: 'artworkGradient',
  LyricsBackgroundMode.themeSurface: 'themeSurface',
  LyricsBackgroundMode.amoledBlack: 'amoledBlack',
  LyricsBackgroundMode.frostedDark: 'frostedDark',
};

const _$StreamingNetworkModeEnumMap = {
  StreamingNetworkMode.all: 'all',
  StreamingNetworkMode.wifiOnly: 'wifiOnly',
  StreamingNetworkMode.dataSaver: 'dataSaver',
};

const _$BufferProfileEnumMap = {
  BufferProfile.lowLatency: 'lowLatency',
  BufferProfile.balanced: 'balanced',
  BufferProfile.highStability: 'highStability',
};
