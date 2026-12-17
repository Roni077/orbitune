// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'playback_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PlaybackStateSnapshot {

 List<Track> get queue; int get currentIndex; PlayerStatus get status; bool get playing; Duration get position; Duration get bufferedPosition; Duration get duration; double get speed; bool get shuffleEnabled; OrbituneRepeatMode get repeatMode; int get crossfadeSeconds; bool get gaplessEnabled; bool get isReconnecting; int get reconnectAttempt; AppFailure? get activeFailure; int? get audioSessionId; String? get liveStreamTitle;
/// Create a copy of PlaybackStateSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlaybackStateSnapshotCopyWith<PlaybackStateSnapshot> get copyWith => _$PlaybackStateSnapshotCopyWithImpl<PlaybackStateSnapshot>(this as PlaybackStateSnapshot, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlaybackStateSnapshot&&const DeepCollectionEquality().equals(other.queue, queue)&&(identical(other.currentIndex, currentIndex) || other.currentIndex == currentIndex)&&(identical(other.status, status) || other.status == status)&&(identical(other.playing, playing) || other.playing == playing)&&(identical(other.position, position) || other.position == position)&&(identical(other.bufferedPosition, bufferedPosition) || other.bufferedPosition == bufferedPosition)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.speed, speed) || other.speed == speed)&&(identical(other.shuffleEnabled, shuffleEnabled) || other.shuffleEnabled == shuffleEnabled)&&(identical(other.repeatMode, repeatMode) || other.repeatMode == repeatMode)&&(identical(other.crossfadeSeconds, crossfadeSeconds) || other.crossfadeSeconds == crossfadeSeconds)&&(identical(other.gaplessEnabled, gaplessEnabled) || other.gaplessEnabled == gaplessEnabled)&&(identical(other.isReconnecting, isReconnecting) || other.isReconnecting == isReconnecting)&&(identical(other.reconnectAttempt, reconnectAttempt) || other.reconnectAttempt == reconnectAttempt)&&(identical(other.activeFailure, activeFailure) || other.activeFailure == activeFailure)&&(identical(other.audioSessionId, audioSessionId) || other.audioSessionId == audioSessionId)&&(identical(other.liveStreamTitle, liveStreamTitle) || other.liveStreamTitle == liveStreamTitle));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(queue),currentIndex,status,playing,position,bufferedPosition,duration,speed,shuffleEnabled,repeatMode,crossfadeSeconds,gaplessEnabled,isReconnecting,reconnectAttempt,activeFailure,audioSessionId,liveStreamTitle);

@override
String toString() {
  return 'PlaybackStateSnapshot(queue: $queue, currentIndex: $currentIndex, status: $status, playing: $playing, position: $position, bufferedPosition: $bufferedPosition, duration: $duration, speed: $speed, shuffleEnabled: $shuffleEnabled, repeatMode: $repeatMode, crossfadeSeconds: $crossfadeSeconds, gaplessEnabled: $gaplessEnabled, isReconnecting: $isReconnecting, reconnectAttempt: $reconnectAttempt, activeFailure: $activeFailure, audioSessionId: $audioSessionId, liveStreamTitle: $liveStreamTitle)';
}


}

/// @nodoc
abstract mixin class $PlaybackStateSnapshotCopyWith<$Res>  {
  factory $PlaybackStateSnapshotCopyWith(PlaybackStateSnapshot value, $Res Function(PlaybackStateSnapshot) _then) = _$PlaybackStateSnapshotCopyWithImpl;
@useResult
$Res call({
 List<Track> queue, int currentIndex, PlayerStatus status, bool playing, Duration position, Duration bufferedPosition, Duration duration, double speed, bool shuffleEnabled, OrbituneRepeatMode repeatMode, int crossfadeSeconds, bool gaplessEnabled, bool isReconnecting, int reconnectAttempt, AppFailure? activeFailure, int? audioSessionId, String? liveStreamTitle
});




}
/// @nodoc
class _$PlaybackStateSnapshotCopyWithImpl<$Res>
    implements $PlaybackStateSnapshotCopyWith<$Res> {
  _$PlaybackStateSnapshotCopyWithImpl(this._self, this._then);

  final PlaybackStateSnapshot _self;
  final $Res Function(PlaybackStateSnapshot) _then;

/// Create a copy of PlaybackStateSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? queue = null,Object? currentIndex = null,Object? status = null,Object? playing = null,Object? position = null,Object? bufferedPosition = null,Object? duration = null,Object? speed = null,Object? shuffleEnabled = null,Object? repeatMode = null,Object? crossfadeSeconds = null,Object? gaplessEnabled = null,Object? isReconnecting = null,Object? reconnectAttempt = null,Object? activeFailure = freezed,Object? audioSessionId = freezed,Object? liveStreamTitle = freezed,}) {
  return _then(_self.copyWith(
queue: null == queue ? _self.queue : queue // ignore: cast_nullable_to_non_nullable
as List<Track>,currentIndex: null == currentIndex ? _self.currentIndex : currentIndex // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PlayerStatus,playing: null == playing ? _self.playing : playing // ignore: cast_nullable_to_non_nullable
as bool,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Duration,bufferedPosition: null == bufferedPosition ? _self.bufferedPosition : bufferedPosition // ignore: cast_nullable_to_non_nullable
as Duration,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,speed: null == speed ? _self.speed : speed // ignore: cast_nullable_to_non_nullable
as double,shuffleEnabled: null == shuffleEnabled ? _self.shuffleEnabled : shuffleEnabled // ignore: cast_nullable_to_non_nullable
as bool,repeatMode: null == repeatMode ? _self.repeatMode : repeatMode // ignore: cast_nullable_to_non_nullable
as OrbituneRepeatMode,crossfadeSeconds: null == crossfadeSeconds ? _self.crossfadeSeconds : crossfadeSeconds // ignore: cast_nullable_to_non_nullable
as int,gaplessEnabled: null == gaplessEnabled ? _self.gaplessEnabled : gaplessEnabled // ignore: cast_nullable_to_non_nullable
as bool,isReconnecting: null == isReconnecting ? _self.isReconnecting : isReconnecting // ignore: cast_nullable_to_non_nullable
as bool,reconnectAttempt: null == reconnectAttempt ? _self.reconnectAttempt : reconnectAttempt // ignore: cast_nullable_to_non_nullable
as int,activeFailure: freezed == activeFailure ? _self.activeFailure : activeFailure // ignore: cast_nullable_to_non_nullable
as AppFailure?,audioSessionId: freezed == audioSessionId ? _self.audioSessionId : audioSessionId // ignore: cast_nullable_to_non_nullable
as int?,liveStreamTitle: freezed == liveStreamTitle ? _self.liveStreamTitle : liveStreamTitle // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PlaybackStateSnapshot].
extension PlaybackStateSnapshotPatterns on PlaybackStateSnapshot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlaybackStateSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlaybackStateSnapshot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlaybackStateSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _PlaybackStateSnapshot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlaybackStateSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _PlaybackStateSnapshot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Track> queue,  int currentIndex,  PlayerStatus status,  bool playing,  Duration position,  Duration bufferedPosition,  Duration duration,  double speed,  bool shuffleEnabled,  OrbituneRepeatMode repeatMode,  int crossfadeSeconds,  bool gaplessEnabled,  bool isReconnecting,  int reconnectAttempt,  AppFailure? activeFailure,  int? audioSessionId,  String? liveStreamTitle)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlaybackStateSnapshot() when $default != null:
return $default(_that.queue,_that.currentIndex,_that.status,_that.playing,_that.position,_that.bufferedPosition,_that.duration,_that.speed,_that.shuffleEnabled,_that.repeatMode,_that.crossfadeSeconds,_that.gaplessEnabled,_that.isReconnecting,_that.reconnectAttempt,_that.activeFailure,_that.audioSessionId,_that.liveStreamTitle);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Track> queue,  int currentIndex,  PlayerStatus status,  bool playing,  Duration position,  Duration bufferedPosition,  Duration duration,  double speed,  bool shuffleEnabled,  OrbituneRepeatMode repeatMode,  int crossfadeSeconds,  bool gaplessEnabled,  bool isReconnecting,  int reconnectAttempt,  AppFailure? activeFailure,  int? audioSessionId,  String? liveStreamTitle)  $default,) {final _that = this;
switch (_that) {
case _PlaybackStateSnapshot():
return $default(_that.queue,_that.currentIndex,_that.status,_that.playing,_that.position,_that.bufferedPosition,_that.duration,_that.speed,_that.shuffleEnabled,_that.repeatMode,_that.crossfadeSeconds,_that.gaplessEnabled,_that.isReconnecting,_that.reconnectAttempt,_that.activeFailure,_that.audioSessionId,_that.liveStreamTitle);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Track> queue,  int currentIndex,  PlayerStatus status,  bool playing,  Duration position,  Duration bufferedPosition,  Duration duration,  double speed,  bool shuffleEnabled,  OrbituneRepeatMode repeatMode,  int crossfadeSeconds,  bool gaplessEnabled,  bool isReconnecting,  int reconnectAttempt,  AppFailure? activeFailure,  int? audioSessionId,  String? liveStreamTitle)?  $default,) {final _that = this;
switch (_that) {
case _PlaybackStateSnapshot() when $default != null:
return $default(_that.queue,_that.currentIndex,_that.status,_that.playing,_that.position,_that.bufferedPosition,_that.duration,_that.speed,_that.shuffleEnabled,_that.repeatMode,_that.crossfadeSeconds,_that.gaplessEnabled,_that.isReconnecting,_that.reconnectAttempt,_that.activeFailure,_that.audioSessionId,_that.liveStreamTitle);case _:
  return null;

}
}

}

/// @nodoc


class _PlaybackStateSnapshot extends PlaybackStateSnapshot {
  const _PlaybackStateSnapshot({final  List<Track> queue = const <Track>[], this.currentIndex = -1, this.status = PlayerStatus.idle, this.playing = false, this.position = Duration.zero, this.bufferedPosition = Duration.zero, this.duration = Duration.zero, this.speed = 1.0, this.shuffleEnabled = false, this.repeatMode = OrbituneRepeatMode.off, this.crossfadeSeconds = AppConstants.defaultCrossfadeSeconds, this.gaplessEnabled = true, this.isReconnecting = false, this.reconnectAttempt = 0, this.activeFailure, this.audioSessionId, this.liveStreamTitle}): _queue = queue,super._();
  

 final  List<Track> _queue;
@override@JsonKey() List<Track> get queue {
  if (_queue is EqualUnmodifiableListView) return _queue;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_queue);
}

@override@JsonKey() final  int currentIndex;
@override@JsonKey() final  PlayerStatus status;
@override@JsonKey() final  bool playing;
@override@JsonKey() final  Duration position;
@override@JsonKey() final  Duration bufferedPosition;
@override@JsonKey() final  Duration duration;
@override@JsonKey() final  double speed;
@override@JsonKey() final  bool shuffleEnabled;
@override@JsonKey() final  OrbituneRepeatMode repeatMode;
@override@JsonKey() final  int crossfadeSeconds;
@override@JsonKey() final  bool gaplessEnabled;
@override@JsonKey() final  bool isReconnecting;
@override@JsonKey() final  int reconnectAttempt;
@override final  AppFailure? activeFailure;
@override final  int? audioSessionId;
@override final  String? liveStreamTitle;

/// Create a copy of PlaybackStateSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlaybackStateSnapshotCopyWith<_PlaybackStateSnapshot> get copyWith => __$PlaybackStateSnapshotCopyWithImpl<_PlaybackStateSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlaybackStateSnapshot&&const DeepCollectionEquality().equals(other._queue, _queue)&&(identical(other.currentIndex, currentIndex) || other.currentIndex == currentIndex)&&(identical(other.status, status) || other.status == status)&&(identical(other.playing, playing) || other.playing == playing)&&(identical(other.position, position) || other.position == position)&&(identical(other.bufferedPosition, bufferedPosition) || other.bufferedPosition == bufferedPosition)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.speed, speed) || other.speed == speed)&&(identical(other.shuffleEnabled, shuffleEnabled) || other.shuffleEnabled == shuffleEnabled)&&(identical(other.repeatMode, repeatMode) || other.repeatMode == repeatMode)&&(identical(other.crossfadeSeconds, crossfadeSeconds) || other.crossfadeSeconds == crossfadeSeconds)&&(identical(other.gaplessEnabled, gaplessEnabled) || other.gaplessEnabled == gaplessEnabled)&&(identical(other.isReconnecting, isReconnecting) || other.isReconnecting == isReconnecting)&&(identical(other.reconnectAttempt, reconnectAttempt) || other.reconnectAttempt == reconnectAttempt)&&(identical(other.activeFailure, activeFailure) || other.activeFailure == activeFailure)&&(identical(other.audioSessionId, audioSessionId) || other.audioSessionId == audioSessionId)&&(identical(other.liveStreamTitle, liveStreamTitle) || other.liveStreamTitle == liveStreamTitle));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_queue),currentIndex,status,playing,position,bufferedPosition,duration,speed,shuffleEnabled,repeatMode,crossfadeSeconds,gaplessEnabled,isReconnecting,reconnectAttempt,activeFailure,audioSessionId,liveStreamTitle);

@override
String toString() {
  return 'PlaybackStateSnapshot(queue: $queue, currentIndex: $currentIndex, status: $status, playing: $playing, position: $position, bufferedPosition: $bufferedPosition, duration: $duration, speed: $speed, shuffleEnabled: $shuffleEnabled, repeatMode: $repeatMode, crossfadeSeconds: $crossfadeSeconds, gaplessEnabled: $gaplessEnabled, isReconnecting: $isReconnecting, reconnectAttempt: $reconnectAttempt, activeFailure: $activeFailure, audioSessionId: $audioSessionId, liveStreamTitle: $liveStreamTitle)';
}


}

/// @nodoc
abstract mixin class _$PlaybackStateSnapshotCopyWith<$Res> implements $PlaybackStateSnapshotCopyWith<$Res> {
  factory _$PlaybackStateSnapshotCopyWith(_PlaybackStateSnapshot value, $Res Function(_PlaybackStateSnapshot) _then) = __$PlaybackStateSnapshotCopyWithImpl;
@override @useResult
$Res call({
 List<Track> queue, int currentIndex, PlayerStatus status, bool playing, Duration position, Duration bufferedPosition, Duration duration, double speed, bool shuffleEnabled, OrbituneRepeatMode repeatMode, int crossfadeSeconds, bool gaplessEnabled, bool isReconnecting, int reconnectAttempt, AppFailure? activeFailure, int? audioSessionId, String? liveStreamTitle
});




}
/// @nodoc
class __$PlaybackStateSnapshotCopyWithImpl<$Res>
    implements _$PlaybackStateSnapshotCopyWith<$Res> {
  __$PlaybackStateSnapshotCopyWithImpl(this._self, this._then);

  final _PlaybackStateSnapshot _self;
  final $Res Function(_PlaybackStateSnapshot) _then;

/// Create a copy of PlaybackStateSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? queue = null,Object? currentIndex = null,Object? status = null,Object? playing = null,Object? position = null,Object? bufferedPosition = null,Object? duration = null,Object? speed = null,Object? shuffleEnabled = null,Object? repeatMode = null,Object? crossfadeSeconds = null,Object? gaplessEnabled = null,Object? isReconnecting = null,Object? reconnectAttempt = null,Object? activeFailure = freezed,Object? audioSessionId = freezed,Object? liveStreamTitle = freezed,}) {
  return _then(_PlaybackStateSnapshot(
queue: null == queue ? _self._queue : queue // ignore: cast_nullable_to_non_nullable
as List<Track>,currentIndex: null == currentIndex ? _self.currentIndex : currentIndex // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PlayerStatus,playing: null == playing ? _self.playing : playing // ignore: cast_nullable_to_non_nullable
as bool,position: null == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as Duration,bufferedPosition: null == bufferedPosition ? _self.bufferedPosition : bufferedPosition // ignore: cast_nullable_to_non_nullable
as Duration,duration: null == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration,speed: null == speed ? _self.speed : speed // ignore: cast_nullable_to_non_nullable
as double,shuffleEnabled: null == shuffleEnabled ? _self.shuffleEnabled : shuffleEnabled // ignore: cast_nullable_to_non_nullable
as bool,repeatMode: null == repeatMode ? _self.repeatMode : repeatMode // ignore: cast_nullable_to_non_nullable
as OrbituneRepeatMode,crossfadeSeconds: null == crossfadeSeconds ? _self.crossfadeSeconds : crossfadeSeconds // ignore: cast_nullable_to_non_nullable
as int,gaplessEnabled: null == gaplessEnabled ? _self.gaplessEnabled : gaplessEnabled // ignore: cast_nullable_to_non_nullable
as bool,isReconnecting: null == isReconnecting ? _self.isReconnecting : isReconnecting // ignore: cast_nullable_to_non_nullable
as bool,reconnectAttempt: null == reconnectAttempt ? _self.reconnectAttempt : reconnectAttempt // ignore: cast_nullable_to_non_nullable
as int,activeFailure: freezed == activeFailure ? _self.activeFailure : activeFailure // ignore: cast_nullable_to_non_nullable
as AppFailure?,audioSessionId: freezed == audioSessionId ? _self.audioSessionId : audioSessionId // ignore: cast_nullable_to_non_nullable
as int?,liveStreamTitle: freezed == liveStreamTitle ? _self.liveStreamTitle : liveStreamTitle // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
