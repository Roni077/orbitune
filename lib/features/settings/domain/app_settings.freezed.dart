// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AppSettings {

 AppThemeMode get themeMode; bool get useDynamicColor; ThumbnailQualityPreference get thumbnailQuality; String? get localeCode; bool get onboardingCompleted; int get crossfadeSeconds; bool get gaplessPlayback; bool get autoplayEnabled; AudioQualityPreference get audioQuality; double get playbackSpeed; bool get equalizerEnabled; String get activeEqualizerPreset; bool get volumeNormalization; bool get replayGainEnabled; double get replayGainPreampDb; double get lyricsFontSize; LyricsAlignment get lyricsAlignment; LyricsBackgroundMode get lyricsBackgroundMode; StreamingNetworkMode get streamingNetworkMode; BufferProfile get bufferProfile; bool get downloadWifiOnly; String? get downloadDirectoryPath; bool get showNotifications; bool get backgroundPlaybackEnabled; int get maxCacheSizeMb; bool get autoSaveSessionLogs; List<String> get homeSectionOrder; List<String> get hiddenHomeSections;
/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppSettingsCopyWith<AppSettings> get copyWith => _$AppSettingsCopyWithImpl<AppSettings>(this as AppSettings, _$identity);

  /// Serializes this AppSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppSettings&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.useDynamicColor, useDynamicColor) || other.useDynamicColor == useDynamicColor)&&(identical(other.thumbnailQuality, thumbnailQuality) || other.thumbnailQuality == thumbnailQuality)&&(identical(other.localeCode, localeCode) || other.localeCode == localeCode)&&(identical(other.onboardingCompleted, onboardingCompleted) || other.onboardingCompleted == onboardingCompleted)&&(identical(other.crossfadeSeconds, crossfadeSeconds) || other.crossfadeSeconds == crossfadeSeconds)&&(identical(other.gaplessPlayback, gaplessPlayback) || other.gaplessPlayback == gaplessPlayback)&&(identical(other.autoplayEnabled, autoplayEnabled) || other.autoplayEnabled == autoplayEnabled)&&(identical(other.audioQuality, audioQuality) || other.audioQuality == audioQuality)&&(identical(other.playbackSpeed, playbackSpeed) || other.playbackSpeed == playbackSpeed)&&(identical(other.equalizerEnabled, equalizerEnabled) || other.equalizerEnabled == equalizerEnabled)&&(identical(other.activeEqualizerPreset, activeEqualizerPreset) || other.activeEqualizerPreset == activeEqualizerPreset)&&(identical(other.volumeNormalization, volumeNormalization) || other.volumeNormalization == volumeNormalization)&&(identical(other.replayGainEnabled, replayGainEnabled) || other.replayGainEnabled == replayGainEnabled)&&(identical(other.replayGainPreampDb, replayGainPreampDb) || other.replayGainPreampDb == replayGainPreampDb)&&(identical(other.lyricsFontSize, lyricsFontSize) || other.lyricsFontSize == lyricsFontSize)&&(identical(other.lyricsAlignment, lyricsAlignment) || other.lyricsAlignment == lyricsAlignment)&&(identical(other.lyricsBackgroundMode, lyricsBackgroundMode) || other.lyricsBackgroundMode == lyricsBackgroundMode)&&(identical(other.streamingNetworkMode, streamingNetworkMode) || other.streamingNetworkMode == streamingNetworkMode)&&(identical(other.bufferProfile, bufferProfile) || other.bufferProfile == bufferProfile)&&(identical(other.downloadWifiOnly, downloadWifiOnly) || other.downloadWifiOnly == downloadWifiOnly)&&(identical(other.downloadDirectoryPath, downloadDirectoryPath) || other.downloadDirectoryPath == downloadDirectoryPath)&&(identical(other.showNotifications, showNotifications) || other.showNotifications == showNotifications)&&(identical(other.backgroundPlaybackEnabled, backgroundPlaybackEnabled) || other.backgroundPlaybackEnabled == backgroundPlaybackEnabled)&&(identical(other.maxCacheSizeMb, maxCacheSizeMb) || other.maxCacheSizeMb == maxCacheSizeMb)&&(identical(other.autoSaveSessionLogs, autoSaveSessionLogs) || other.autoSaveSessionLogs == autoSaveSessionLogs)&&const DeepCollectionEquality().equals(other.homeSectionOrder, homeSectionOrder)&&const DeepCollectionEquality().equals(other.hiddenHomeSections, hiddenHomeSections));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,themeMode,useDynamicColor,thumbnailQuality,localeCode,onboardingCompleted,crossfadeSeconds,gaplessPlayback,autoplayEnabled,audioQuality,playbackSpeed,equalizerEnabled,activeEqualizerPreset,volumeNormalization,replayGainEnabled,replayGainPreampDb,lyricsFontSize,lyricsAlignment,lyricsBackgroundMode,streamingNetworkMode,bufferProfile,downloadWifiOnly,downloadDirectoryPath,showNotifications,backgroundPlaybackEnabled,maxCacheSizeMb,autoSaveSessionLogs,const DeepCollectionEquality().hash(homeSectionOrder),const DeepCollectionEquality().hash(hiddenHomeSections)]);

@override
String toString() {
  return 'AppSettings(themeMode: $themeMode, useDynamicColor: $useDynamicColor, thumbnailQuality: $thumbnailQuality, localeCode: $localeCode, onboardingCompleted: $onboardingCompleted, crossfadeSeconds: $crossfadeSeconds, gaplessPlayback: $gaplessPlayback, autoplayEnabled: $autoplayEnabled, audioQuality: $audioQuality, playbackSpeed: $playbackSpeed, equalizerEnabled: $equalizerEnabled, activeEqualizerPreset: $activeEqualizerPreset, volumeNormalization: $volumeNormalization, replayGainEnabled: $replayGainEnabled, replayGainPreampDb: $replayGainPreampDb, lyricsFontSize: $lyricsFontSize, lyricsAlignment: $lyricsAlignment, lyricsBackgroundMode: $lyricsBackgroundMode, streamingNetworkMode: $streamingNetworkMode, bufferProfile: $bufferProfile, downloadWifiOnly: $downloadWifiOnly, downloadDirectoryPath: $downloadDirectoryPath, showNotifications: $showNotifications, backgroundPlaybackEnabled: $backgroundPlaybackEnabled, maxCacheSizeMb: $maxCacheSizeMb, autoSaveSessionLogs: $autoSaveSessionLogs, homeSectionOrder: $homeSectionOrder, hiddenHomeSections: $hiddenHomeSections)';
}


}

/// @nodoc
abstract mixin class $AppSettingsCopyWith<$Res>  {
  factory $AppSettingsCopyWith(AppSettings value, $Res Function(AppSettings) _then) = _$AppSettingsCopyWithImpl;
@useResult
$Res call({
 AppThemeMode themeMode, bool useDynamicColor, ThumbnailQualityPreference thumbnailQuality, String? localeCode, bool onboardingCompleted, int crossfadeSeconds, bool gaplessPlayback, bool autoplayEnabled, AudioQualityPreference audioQuality, double playbackSpeed, bool equalizerEnabled, String activeEqualizerPreset, bool volumeNormalization, bool replayGainEnabled, double replayGainPreampDb, double lyricsFontSize, LyricsAlignment lyricsAlignment, LyricsBackgroundMode lyricsBackgroundMode, StreamingNetworkMode streamingNetworkMode, BufferProfile bufferProfile, bool downloadWifiOnly, String? downloadDirectoryPath, bool showNotifications, bool backgroundPlaybackEnabled, int maxCacheSizeMb, bool autoSaveSessionLogs, List<String> homeSectionOrder, List<String> hiddenHomeSections
});




}
/// @nodoc
class _$AppSettingsCopyWithImpl<$Res>
    implements $AppSettingsCopyWith<$Res> {
  _$AppSettingsCopyWithImpl(this._self, this._then);

  final AppSettings _self;
  final $Res Function(AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? themeMode = null,Object? useDynamicColor = null,Object? thumbnailQuality = null,Object? localeCode = freezed,Object? onboardingCompleted = null,Object? crossfadeSeconds = null,Object? gaplessPlayback = null,Object? autoplayEnabled = null,Object? audioQuality = null,Object? playbackSpeed = null,Object? equalizerEnabled = null,Object? activeEqualizerPreset = null,Object? volumeNormalization = null,Object? replayGainEnabled = null,Object? replayGainPreampDb = null,Object? lyricsFontSize = null,Object? lyricsAlignment = null,Object? lyricsBackgroundMode = null,Object? streamingNetworkMode = null,Object? bufferProfile = null,Object? downloadWifiOnly = null,Object? downloadDirectoryPath = freezed,Object? showNotifications = null,Object? backgroundPlaybackEnabled = null,Object? maxCacheSizeMb = null,Object? autoSaveSessionLogs = null,Object? homeSectionOrder = null,Object? hiddenHomeSections = null,}) {
  return _then(_self.copyWith(
themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as AppThemeMode,useDynamicColor: null == useDynamicColor ? _self.useDynamicColor : useDynamicColor // ignore: cast_nullable_to_non_nullable
as bool,thumbnailQuality: null == thumbnailQuality ? _self.thumbnailQuality : thumbnailQuality // ignore: cast_nullable_to_non_nullable
as ThumbnailQualityPreference,localeCode: freezed == localeCode ? _self.localeCode : localeCode // ignore: cast_nullable_to_non_nullable
as String?,onboardingCompleted: null == onboardingCompleted ? _self.onboardingCompleted : onboardingCompleted // ignore: cast_nullable_to_non_nullable
as bool,crossfadeSeconds: null == crossfadeSeconds ? _self.crossfadeSeconds : crossfadeSeconds // ignore: cast_nullable_to_non_nullable
as int,gaplessPlayback: null == gaplessPlayback ? _self.gaplessPlayback : gaplessPlayback // ignore: cast_nullable_to_non_nullable
as bool,autoplayEnabled: null == autoplayEnabled ? _self.autoplayEnabled : autoplayEnabled // ignore: cast_nullable_to_non_nullable
as bool,audioQuality: null == audioQuality ? _self.audioQuality : audioQuality // ignore: cast_nullable_to_non_nullable
as AudioQualityPreference,playbackSpeed: null == playbackSpeed ? _self.playbackSpeed : playbackSpeed // ignore: cast_nullable_to_non_nullable
as double,equalizerEnabled: null == equalizerEnabled ? _self.equalizerEnabled : equalizerEnabled // ignore: cast_nullable_to_non_nullable
as bool,activeEqualizerPreset: null == activeEqualizerPreset ? _self.activeEqualizerPreset : activeEqualizerPreset // ignore: cast_nullable_to_non_nullable
as String,volumeNormalization: null == volumeNormalization ? _self.volumeNormalization : volumeNormalization // ignore: cast_nullable_to_non_nullable
as bool,replayGainEnabled: null == replayGainEnabled ? _self.replayGainEnabled : replayGainEnabled // ignore: cast_nullable_to_non_nullable
as bool,replayGainPreampDb: null == replayGainPreampDb ? _self.replayGainPreampDb : replayGainPreampDb // ignore: cast_nullable_to_non_nullable
as double,lyricsFontSize: null == lyricsFontSize ? _self.lyricsFontSize : lyricsFontSize // ignore: cast_nullable_to_non_nullable
as double,lyricsAlignment: null == lyricsAlignment ? _self.lyricsAlignment : lyricsAlignment // ignore: cast_nullable_to_non_nullable
as LyricsAlignment,lyricsBackgroundMode: null == lyricsBackgroundMode ? _self.lyricsBackgroundMode : lyricsBackgroundMode // ignore: cast_nullable_to_non_nullable
as LyricsBackgroundMode,streamingNetworkMode: null == streamingNetworkMode ? _self.streamingNetworkMode : streamingNetworkMode // ignore: cast_nullable_to_non_nullable
as StreamingNetworkMode,bufferProfile: null == bufferProfile ? _self.bufferProfile : bufferProfile // ignore: cast_nullable_to_non_nullable
as BufferProfile,downloadWifiOnly: null == downloadWifiOnly ? _self.downloadWifiOnly : downloadWifiOnly // ignore: cast_nullable_to_non_nullable
as bool,downloadDirectoryPath: freezed == downloadDirectoryPath ? _self.downloadDirectoryPath : downloadDirectoryPath // ignore: cast_nullable_to_non_nullable
as String?,showNotifications: null == showNotifications ? _self.showNotifications : showNotifications // ignore: cast_nullable_to_non_nullable
as bool,backgroundPlaybackEnabled: null == backgroundPlaybackEnabled ? _self.backgroundPlaybackEnabled : backgroundPlaybackEnabled // ignore: cast_nullable_to_non_nullable
as bool,maxCacheSizeMb: null == maxCacheSizeMb ? _self.maxCacheSizeMb : maxCacheSizeMb // ignore: cast_nullable_to_non_nullable
as int,autoSaveSessionLogs: null == autoSaveSessionLogs ? _self.autoSaveSessionLogs : autoSaveSessionLogs // ignore: cast_nullable_to_non_nullable
as bool,homeSectionOrder: null == homeSectionOrder ? _self.homeSectionOrder : homeSectionOrder // ignore: cast_nullable_to_non_nullable
as List<String>,hiddenHomeSections: null == hiddenHomeSections ? _self.hiddenHomeSections : hiddenHomeSections // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [AppSettings].
extension AppSettingsPatterns on AppSettings {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AppThemeMode themeMode,  bool useDynamicColor,  ThumbnailQualityPreference thumbnailQuality,  String? localeCode,  bool onboardingCompleted,  int crossfadeSeconds,  bool gaplessPlayback,  bool autoplayEnabled,  AudioQualityPreference audioQuality,  double playbackSpeed,  bool equalizerEnabled,  String activeEqualizerPreset,  bool volumeNormalization,  bool replayGainEnabled,  double replayGainPreampDb,  double lyricsFontSize,  LyricsAlignment lyricsAlignment,  LyricsBackgroundMode lyricsBackgroundMode,  StreamingNetworkMode streamingNetworkMode,  BufferProfile bufferProfile,  bool downloadWifiOnly,  String? downloadDirectoryPath,  bool showNotifications,  bool backgroundPlaybackEnabled,  int maxCacheSizeMb,  bool autoSaveSessionLogs,  List<String> homeSectionOrder,  List<String> hiddenHomeSections)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.themeMode,_that.useDynamicColor,_that.thumbnailQuality,_that.localeCode,_that.onboardingCompleted,_that.crossfadeSeconds,_that.gaplessPlayback,_that.autoplayEnabled,_that.audioQuality,_that.playbackSpeed,_that.equalizerEnabled,_that.activeEqualizerPreset,_that.volumeNormalization,_that.replayGainEnabled,_that.replayGainPreampDb,_that.lyricsFontSize,_that.lyricsAlignment,_that.lyricsBackgroundMode,_that.streamingNetworkMode,_that.bufferProfile,_that.downloadWifiOnly,_that.downloadDirectoryPath,_that.showNotifications,_that.backgroundPlaybackEnabled,_that.maxCacheSizeMb,_that.autoSaveSessionLogs,_that.homeSectionOrder,_that.hiddenHomeSections);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AppThemeMode themeMode,  bool useDynamicColor,  ThumbnailQualityPreference thumbnailQuality,  String? localeCode,  bool onboardingCompleted,  int crossfadeSeconds,  bool gaplessPlayback,  bool autoplayEnabled,  AudioQualityPreference audioQuality,  double playbackSpeed,  bool equalizerEnabled,  String activeEqualizerPreset,  bool volumeNormalization,  bool replayGainEnabled,  double replayGainPreampDb,  double lyricsFontSize,  LyricsAlignment lyricsAlignment,  LyricsBackgroundMode lyricsBackgroundMode,  StreamingNetworkMode streamingNetworkMode,  BufferProfile bufferProfile,  bool downloadWifiOnly,  String? downloadDirectoryPath,  bool showNotifications,  bool backgroundPlaybackEnabled,  int maxCacheSizeMb,  bool autoSaveSessionLogs,  List<String> homeSectionOrder,  List<String> hiddenHomeSections)  $default,) {final _that = this;
switch (_that) {
case _AppSettings():
return $default(_that.themeMode,_that.useDynamicColor,_that.thumbnailQuality,_that.localeCode,_that.onboardingCompleted,_that.crossfadeSeconds,_that.gaplessPlayback,_that.autoplayEnabled,_that.audioQuality,_that.playbackSpeed,_that.equalizerEnabled,_that.activeEqualizerPreset,_that.volumeNormalization,_that.replayGainEnabled,_that.replayGainPreampDb,_that.lyricsFontSize,_that.lyricsAlignment,_that.lyricsBackgroundMode,_that.streamingNetworkMode,_that.bufferProfile,_that.downloadWifiOnly,_that.downloadDirectoryPath,_that.showNotifications,_that.backgroundPlaybackEnabled,_that.maxCacheSizeMb,_that.autoSaveSessionLogs,_that.homeSectionOrder,_that.hiddenHomeSections);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AppThemeMode themeMode,  bool useDynamicColor,  ThumbnailQualityPreference thumbnailQuality,  String? localeCode,  bool onboardingCompleted,  int crossfadeSeconds,  bool gaplessPlayback,  bool autoplayEnabled,  AudioQualityPreference audioQuality,  double playbackSpeed,  bool equalizerEnabled,  String activeEqualizerPreset,  bool volumeNormalization,  bool replayGainEnabled,  double replayGainPreampDb,  double lyricsFontSize,  LyricsAlignment lyricsAlignment,  LyricsBackgroundMode lyricsBackgroundMode,  StreamingNetworkMode streamingNetworkMode,  BufferProfile bufferProfile,  bool downloadWifiOnly,  String? downloadDirectoryPath,  bool showNotifications,  bool backgroundPlaybackEnabled,  int maxCacheSizeMb,  bool autoSaveSessionLogs,  List<String> homeSectionOrder,  List<String> hiddenHomeSections)?  $default,) {final _that = this;
switch (_that) {
case _AppSettings() when $default != null:
return $default(_that.themeMode,_that.useDynamicColor,_that.thumbnailQuality,_that.localeCode,_that.onboardingCompleted,_that.crossfadeSeconds,_that.gaplessPlayback,_that.autoplayEnabled,_that.audioQuality,_that.playbackSpeed,_that.equalizerEnabled,_that.activeEqualizerPreset,_that.volumeNormalization,_that.replayGainEnabled,_that.replayGainPreampDb,_that.lyricsFontSize,_that.lyricsAlignment,_that.lyricsBackgroundMode,_that.streamingNetworkMode,_that.bufferProfile,_that.downloadWifiOnly,_that.downloadDirectoryPath,_that.showNotifications,_that.backgroundPlaybackEnabled,_that.maxCacheSizeMb,_that.autoSaveSessionLogs,_that.homeSectionOrder,_that.hiddenHomeSections);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppSettings implements AppSettings {
  const _AppSettings({this.themeMode = AppThemeMode.dark, this.useDynamicColor = true, this.thumbnailQuality = ThumbnailQualityPreference.high, this.localeCode, this.onboardingCompleted = false, this.crossfadeSeconds = AppConstants.defaultCrossfadeSeconds, this.gaplessPlayback = true, this.autoplayEnabled = true, this.audioQuality = AudioQualityPreference.high, this.playbackSpeed = 1.0, this.equalizerEnabled = false, this.activeEqualizerPreset = 'Flat', this.volumeNormalization = false, this.replayGainEnabled = true, this.replayGainPreampDb = 0.0, this.lyricsFontSize = 22.0, this.lyricsAlignment = LyricsAlignment.center, this.lyricsBackgroundMode = LyricsBackgroundMode.artworkGradient, this.streamingNetworkMode = StreamingNetworkMode.all, this.bufferProfile = BufferProfile.balanced, this.downloadWifiOnly = true, this.downloadDirectoryPath, this.showNotifications = true, this.backgroundPlaybackEnabled = true, this.maxCacheSizeMb = AppConstants.defaultMaxCacheSizeMb, this.autoSaveSessionLogs = AppConstants.autoSaveSessionLogsDefault, final  List<String> homeSectionOrder = AppConstants.defaultHomeSectionOrder, final  List<String> hiddenHomeSections = const <String>[]}): _homeSectionOrder = homeSectionOrder,_hiddenHomeSections = hiddenHomeSections;
  factory _AppSettings.fromJson(Map<String, dynamic> json) => _$AppSettingsFromJson(json);

@override@JsonKey() final  AppThemeMode themeMode;
@override@JsonKey() final  bool useDynamicColor;
@override@JsonKey() final  ThumbnailQualityPreference thumbnailQuality;
@override final  String? localeCode;
@override@JsonKey() final  bool onboardingCompleted;
@override@JsonKey() final  int crossfadeSeconds;
@override@JsonKey() final  bool gaplessPlayback;
@override@JsonKey() final  bool autoplayEnabled;
@override@JsonKey() final  AudioQualityPreference audioQuality;
@override@JsonKey() final  double playbackSpeed;
@override@JsonKey() final  bool equalizerEnabled;
@override@JsonKey() final  String activeEqualizerPreset;
@override@JsonKey() final  bool volumeNormalization;
@override@JsonKey() final  bool replayGainEnabled;
@override@JsonKey() final  double replayGainPreampDb;
@override@JsonKey() final  double lyricsFontSize;
@override@JsonKey() final  LyricsAlignment lyricsAlignment;
@override@JsonKey() final  LyricsBackgroundMode lyricsBackgroundMode;
@override@JsonKey() final  StreamingNetworkMode streamingNetworkMode;
@override@JsonKey() final  BufferProfile bufferProfile;
@override@JsonKey() final  bool downloadWifiOnly;
@override final  String? downloadDirectoryPath;
@override@JsonKey() final  bool showNotifications;
@override@JsonKey() final  bool backgroundPlaybackEnabled;
@override@JsonKey() final  int maxCacheSizeMb;
@override@JsonKey() final  bool autoSaveSessionLogs;
 final  List<String> _homeSectionOrder;
@override@JsonKey() List<String> get homeSectionOrder {
  if (_homeSectionOrder is EqualUnmodifiableListView) return _homeSectionOrder;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_homeSectionOrder);
}

 final  List<String> _hiddenHomeSections;
@override@JsonKey() List<String> get hiddenHomeSections {
  if (_hiddenHomeSections is EqualUnmodifiableListView) return _hiddenHomeSections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_hiddenHomeSections);
}


/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppSettingsCopyWith<_AppSettings> get copyWith => __$AppSettingsCopyWithImpl<_AppSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppSettings&&(identical(other.themeMode, themeMode) || other.themeMode == themeMode)&&(identical(other.useDynamicColor, useDynamicColor) || other.useDynamicColor == useDynamicColor)&&(identical(other.thumbnailQuality, thumbnailQuality) || other.thumbnailQuality == thumbnailQuality)&&(identical(other.localeCode, localeCode) || other.localeCode == localeCode)&&(identical(other.onboardingCompleted, onboardingCompleted) || other.onboardingCompleted == onboardingCompleted)&&(identical(other.crossfadeSeconds, crossfadeSeconds) || other.crossfadeSeconds == crossfadeSeconds)&&(identical(other.gaplessPlayback, gaplessPlayback) || other.gaplessPlayback == gaplessPlayback)&&(identical(other.autoplayEnabled, autoplayEnabled) || other.autoplayEnabled == autoplayEnabled)&&(identical(other.audioQuality, audioQuality) || other.audioQuality == audioQuality)&&(identical(other.playbackSpeed, playbackSpeed) || other.playbackSpeed == playbackSpeed)&&(identical(other.equalizerEnabled, equalizerEnabled) || other.equalizerEnabled == equalizerEnabled)&&(identical(other.activeEqualizerPreset, activeEqualizerPreset) || other.activeEqualizerPreset == activeEqualizerPreset)&&(identical(other.volumeNormalization, volumeNormalization) || other.volumeNormalization == volumeNormalization)&&(identical(other.replayGainEnabled, replayGainEnabled) || other.replayGainEnabled == replayGainEnabled)&&(identical(other.replayGainPreampDb, replayGainPreampDb) || other.replayGainPreampDb == replayGainPreampDb)&&(identical(other.lyricsFontSize, lyricsFontSize) || other.lyricsFontSize == lyricsFontSize)&&(identical(other.lyricsAlignment, lyricsAlignment) || other.lyricsAlignment == lyricsAlignment)&&(identical(other.lyricsBackgroundMode, lyricsBackgroundMode) || other.lyricsBackgroundMode == lyricsBackgroundMode)&&(identical(other.streamingNetworkMode, streamingNetworkMode) || other.streamingNetworkMode == streamingNetworkMode)&&(identical(other.bufferProfile, bufferProfile) || other.bufferProfile == bufferProfile)&&(identical(other.downloadWifiOnly, downloadWifiOnly) || other.downloadWifiOnly == downloadWifiOnly)&&(identical(other.downloadDirectoryPath, downloadDirectoryPath) || other.downloadDirectoryPath == downloadDirectoryPath)&&(identical(other.showNotifications, showNotifications) || other.showNotifications == showNotifications)&&(identical(other.backgroundPlaybackEnabled, backgroundPlaybackEnabled) || other.backgroundPlaybackEnabled == backgroundPlaybackEnabled)&&(identical(other.maxCacheSizeMb, maxCacheSizeMb) || other.maxCacheSizeMb == maxCacheSizeMb)&&(identical(other.autoSaveSessionLogs, autoSaveSessionLogs) || other.autoSaveSessionLogs == autoSaveSessionLogs)&&const DeepCollectionEquality().equals(other._homeSectionOrder, _homeSectionOrder)&&const DeepCollectionEquality().equals(other._hiddenHomeSections, _hiddenHomeSections));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,themeMode,useDynamicColor,thumbnailQuality,localeCode,onboardingCompleted,crossfadeSeconds,gaplessPlayback,autoplayEnabled,audioQuality,playbackSpeed,equalizerEnabled,activeEqualizerPreset,volumeNormalization,replayGainEnabled,replayGainPreampDb,lyricsFontSize,lyricsAlignment,lyricsBackgroundMode,streamingNetworkMode,bufferProfile,downloadWifiOnly,downloadDirectoryPath,showNotifications,backgroundPlaybackEnabled,maxCacheSizeMb,autoSaveSessionLogs,const DeepCollectionEquality().hash(_homeSectionOrder),const DeepCollectionEquality().hash(_hiddenHomeSections)]);

@override
String toString() {
  return 'AppSettings(themeMode: $themeMode, useDynamicColor: $useDynamicColor, thumbnailQuality: $thumbnailQuality, localeCode: $localeCode, onboardingCompleted: $onboardingCompleted, crossfadeSeconds: $crossfadeSeconds, gaplessPlayback: $gaplessPlayback, autoplayEnabled: $autoplayEnabled, audioQuality: $audioQuality, playbackSpeed: $playbackSpeed, equalizerEnabled: $equalizerEnabled, activeEqualizerPreset: $activeEqualizerPreset, volumeNormalization: $volumeNormalization, replayGainEnabled: $replayGainEnabled, replayGainPreampDb: $replayGainPreampDb, lyricsFontSize: $lyricsFontSize, lyricsAlignment: $lyricsAlignment, lyricsBackgroundMode: $lyricsBackgroundMode, streamingNetworkMode: $streamingNetworkMode, bufferProfile: $bufferProfile, downloadWifiOnly: $downloadWifiOnly, downloadDirectoryPath: $downloadDirectoryPath, showNotifications: $showNotifications, backgroundPlaybackEnabled: $backgroundPlaybackEnabled, maxCacheSizeMb: $maxCacheSizeMb, autoSaveSessionLogs: $autoSaveSessionLogs, homeSectionOrder: $homeSectionOrder, hiddenHomeSections: $hiddenHomeSections)';
}


}

/// @nodoc
abstract mixin class _$AppSettingsCopyWith<$Res> implements $AppSettingsCopyWith<$Res> {
  factory _$AppSettingsCopyWith(_AppSettings value, $Res Function(_AppSettings) _then) = __$AppSettingsCopyWithImpl;
@override @useResult
$Res call({
 AppThemeMode themeMode, bool useDynamicColor, ThumbnailQualityPreference thumbnailQuality, String? localeCode, bool onboardingCompleted, int crossfadeSeconds, bool gaplessPlayback, bool autoplayEnabled, AudioQualityPreference audioQuality, double playbackSpeed, bool equalizerEnabled, String activeEqualizerPreset, bool volumeNormalization, bool replayGainEnabled, double replayGainPreampDb, double lyricsFontSize, LyricsAlignment lyricsAlignment, LyricsBackgroundMode lyricsBackgroundMode, StreamingNetworkMode streamingNetworkMode, BufferProfile bufferProfile, bool downloadWifiOnly, String? downloadDirectoryPath, bool showNotifications, bool backgroundPlaybackEnabled, int maxCacheSizeMb, bool autoSaveSessionLogs, List<String> homeSectionOrder, List<String> hiddenHomeSections
});




}
/// @nodoc
class __$AppSettingsCopyWithImpl<$Res>
    implements _$AppSettingsCopyWith<$Res> {
  __$AppSettingsCopyWithImpl(this._self, this._then);

  final _AppSettings _self;
  final $Res Function(_AppSettings) _then;

/// Create a copy of AppSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? themeMode = null,Object? useDynamicColor = null,Object? thumbnailQuality = null,Object? localeCode = freezed,Object? onboardingCompleted = null,Object? crossfadeSeconds = null,Object? gaplessPlayback = null,Object? autoplayEnabled = null,Object? audioQuality = null,Object? playbackSpeed = null,Object? equalizerEnabled = null,Object? activeEqualizerPreset = null,Object? volumeNormalization = null,Object? replayGainEnabled = null,Object? replayGainPreampDb = null,Object? lyricsFontSize = null,Object? lyricsAlignment = null,Object? lyricsBackgroundMode = null,Object? streamingNetworkMode = null,Object? bufferProfile = null,Object? downloadWifiOnly = null,Object? downloadDirectoryPath = freezed,Object? showNotifications = null,Object? backgroundPlaybackEnabled = null,Object? maxCacheSizeMb = null,Object? autoSaveSessionLogs = null,Object? homeSectionOrder = null,Object? hiddenHomeSections = null,}) {
  return _then(_AppSettings(
themeMode: null == themeMode ? _self.themeMode : themeMode // ignore: cast_nullable_to_non_nullable
as AppThemeMode,useDynamicColor: null == useDynamicColor ? _self.useDynamicColor : useDynamicColor // ignore: cast_nullable_to_non_nullable
as bool,thumbnailQuality: null == thumbnailQuality ? _self.thumbnailQuality : thumbnailQuality // ignore: cast_nullable_to_non_nullable
as ThumbnailQualityPreference,localeCode: freezed == localeCode ? _self.localeCode : localeCode // ignore: cast_nullable_to_non_nullable
as String?,onboardingCompleted: null == onboardingCompleted ? _self.onboardingCompleted : onboardingCompleted // ignore: cast_nullable_to_non_nullable
as bool,crossfadeSeconds: null == crossfadeSeconds ? _self.crossfadeSeconds : crossfadeSeconds // ignore: cast_nullable_to_non_nullable
as int,gaplessPlayback: null == gaplessPlayback ? _self.gaplessPlayback : gaplessPlayback // ignore: cast_nullable_to_non_nullable
as bool,autoplayEnabled: null == autoplayEnabled ? _self.autoplayEnabled : autoplayEnabled // ignore: cast_nullable_to_non_nullable
as bool,audioQuality: null == audioQuality ? _self.audioQuality : audioQuality // ignore: cast_nullable_to_non_nullable
as AudioQualityPreference,playbackSpeed: null == playbackSpeed ? _self.playbackSpeed : playbackSpeed // ignore: cast_nullable_to_non_nullable
as double,equalizerEnabled: null == equalizerEnabled ? _self.equalizerEnabled : equalizerEnabled // ignore: cast_nullable_to_non_nullable
as bool,activeEqualizerPreset: null == activeEqualizerPreset ? _self.activeEqualizerPreset : activeEqualizerPreset // ignore: cast_nullable_to_non_nullable
as String,volumeNormalization: null == volumeNormalization ? _self.volumeNormalization : volumeNormalization // ignore: cast_nullable_to_non_nullable
as bool,replayGainEnabled: null == replayGainEnabled ? _self.replayGainEnabled : replayGainEnabled // ignore: cast_nullable_to_non_nullable
as bool,replayGainPreampDb: null == replayGainPreampDb ? _self.replayGainPreampDb : replayGainPreampDb // ignore: cast_nullable_to_non_nullable
as double,lyricsFontSize: null == lyricsFontSize ? _self.lyricsFontSize : lyricsFontSize // ignore: cast_nullable_to_non_nullable
as double,lyricsAlignment: null == lyricsAlignment ? _self.lyricsAlignment : lyricsAlignment // ignore: cast_nullable_to_non_nullable
as LyricsAlignment,lyricsBackgroundMode: null == lyricsBackgroundMode ? _self.lyricsBackgroundMode : lyricsBackgroundMode // ignore: cast_nullable_to_non_nullable
as LyricsBackgroundMode,streamingNetworkMode: null == streamingNetworkMode ? _self.streamingNetworkMode : streamingNetworkMode // ignore: cast_nullable_to_non_nullable
as StreamingNetworkMode,bufferProfile: null == bufferProfile ? _self.bufferProfile : bufferProfile // ignore: cast_nullable_to_non_nullable
as BufferProfile,downloadWifiOnly: null == downloadWifiOnly ? _self.downloadWifiOnly : downloadWifiOnly // ignore: cast_nullable_to_non_nullable
as bool,downloadDirectoryPath: freezed == downloadDirectoryPath ? _self.downloadDirectoryPath : downloadDirectoryPath // ignore: cast_nullable_to_non_nullable
as String?,showNotifications: null == showNotifications ? _self.showNotifications : showNotifications // ignore: cast_nullable_to_non_nullable
as bool,backgroundPlaybackEnabled: null == backgroundPlaybackEnabled ? _self.backgroundPlaybackEnabled : backgroundPlaybackEnabled // ignore: cast_nullable_to_non_nullable
as bool,maxCacheSizeMb: null == maxCacheSizeMb ? _self.maxCacheSizeMb : maxCacheSizeMb // ignore: cast_nullable_to_non_nullable
as int,autoSaveSessionLogs: null == autoSaveSessionLogs ? _self.autoSaveSessionLogs : autoSaveSessionLogs // ignore: cast_nullable_to_non_nullable
as bool,homeSectionOrder: null == homeSectionOrder ? _self._homeSectionOrder : homeSectionOrder // ignore: cast_nullable_to_non_nullable
as List<String>,hiddenHomeSections: null == hiddenHomeSections ? _self._hiddenHomeSections : hiddenHomeSections // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
