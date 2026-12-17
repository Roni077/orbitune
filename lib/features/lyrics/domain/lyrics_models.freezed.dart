// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lyrics_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LyricsEntry {

 String get trackKey; String? get syncedLrc; String? get plainLyrics; LyricsSource get source; int get offsetMs; int get updatedAtMs;
/// Create a copy of LyricsEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LyricsEntryCopyWith<LyricsEntry> get copyWith => _$LyricsEntryCopyWithImpl<LyricsEntry>(this as LyricsEntry, _$identity);

  /// Serializes this LyricsEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LyricsEntry&&(identical(other.trackKey, trackKey) || other.trackKey == trackKey)&&(identical(other.syncedLrc, syncedLrc) || other.syncedLrc == syncedLrc)&&(identical(other.plainLyrics, plainLyrics) || other.plainLyrics == plainLyrics)&&(identical(other.source, source) || other.source == source)&&(identical(other.offsetMs, offsetMs) || other.offsetMs == offsetMs)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,trackKey,syncedLrc,plainLyrics,source,offsetMs,updatedAtMs);

@override
String toString() {
  return 'LyricsEntry(trackKey: $trackKey, syncedLrc: $syncedLrc, plainLyrics: $plainLyrics, source: $source, offsetMs: $offsetMs, updatedAtMs: $updatedAtMs)';
}


}

/// @nodoc
abstract mixin class $LyricsEntryCopyWith<$Res>  {
  factory $LyricsEntryCopyWith(LyricsEntry value, $Res Function(LyricsEntry) _then) = _$LyricsEntryCopyWithImpl;
@useResult
$Res call({
 String trackKey, String? syncedLrc, String? plainLyrics, LyricsSource source, int offsetMs, int updatedAtMs
});




}
/// @nodoc
class _$LyricsEntryCopyWithImpl<$Res>
    implements $LyricsEntryCopyWith<$Res> {
  _$LyricsEntryCopyWithImpl(this._self, this._then);

  final LyricsEntry _self;
  final $Res Function(LyricsEntry) _then;

/// Create a copy of LyricsEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? trackKey = null,Object? syncedLrc = freezed,Object? plainLyrics = freezed,Object? source = null,Object? offsetMs = null,Object? updatedAtMs = null,}) {
  return _then(_self.copyWith(
trackKey: null == trackKey ? _self.trackKey : trackKey // ignore: cast_nullable_to_non_nullable
as String,syncedLrc: freezed == syncedLrc ? _self.syncedLrc : syncedLrc // ignore: cast_nullable_to_non_nullable
as String?,plainLyrics: freezed == plainLyrics ? _self.plainLyrics : plainLyrics // ignore: cast_nullable_to_non_nullable
as String?,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as LyricsSource,offsetMs: null == offsetMs ? _self.offsetMs : offsetMs // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [LyricsEntry].
extension LyricsEntryPatterns on LyricsEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LyricsEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LyricsEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LyricsEntry value)  $default,){
final _that = this;
switch (_that) {
case _LyricsEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LyricsEntry value)?  $default,){
final _that = this;
switch (_that) {
case _LyricsEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String trackKey,  String? syncedLrc,  String? plainLyrics,  LyricsSource source,  int offsetMs,  int updatedAtMs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LyricsEntry() when $default != null:
return $default(_that.trackKey,_that.syncedLrc,_that.plainLyrics,_that.source,_that.offsetMs,_that.updatedAtMs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String trackKey,  String? syncedLrc,  String? plainLyrics,  LyricsSource source,  int offsetMs,  int updatedAtMs)  $default,) {final _that = this;
switch (_that) {
case _LyricsEntry():
return $default(_that.trackKey,_that.syncedLrc,_that.plainLyrics,_that.source,_that.offsetMs,_that.updatedAtMs);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String trackKey,  String? syncedLrc,  String? plainLyrics,  LyricsSource source,  int offsetMs,  int updatedAtMs)?  $default,) {final _that = this;
switch (_that) {
case _LyricsEntry() when $default != null:
return $default(_that.trackKey,_that.syncedLrc,_that.plainLyrics,_that.source,_that.offsetMs,_that.updatedAtMs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LyricsEntry extends LyricsEntry {
  const _LyricsEntry({required this.trackKey, this.syncedLrc, this.plainLyrics, required this.source, this.offsetMs = 0, this.updatedAtMs = 0}): super._();
  factory _LyricsEntry.fromJson(Map<String, dynamic> json) => _$LyricsEntryFromJson(json);

@override final  String trackKey;
@override final  String? syncedLrc;
@override final  String? plainLyrics;
@override final  LyricsSource source;
@override@JsonKey() final  int offsetMs;
@override@JsonKey() final  int updatedAtMs;

/// Create a copy of LyricsEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LyricsEntryCopyWith<_LyricsEntry> get copyWith => __$LyricsEntryCopyWithImpl<_LyricsEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LyricsEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LyricsEntry&&(identical(other.trackKey, trackKey) || other.trackKey == trackKey)&&(identical(other.syncedLrc, syncedLrc) || other.syncedLrc == syncedLrc)&&(identical(other.plainLyrics, plainLyrics) || other.plainLyrics == plainLyrics)&&(identical(other.source, source) || other.source == source)&&(identical(other.offsetMs, offsetMs) || other.offsetMs == offsetMs)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,trackKey,syncedLrc,plainLyrics,source,offsetMs,updatedAtMs);

@override
String toString() {
  return 'LyricsEntry(trackKey: $trackKey, syncedLrc: $syncedLrc, plainLyrics: $plainLyrics, source: $source, offsetMs: $offsetMs, updatedAtMs: $updatedAtMs)';
}


}

/// @nodoc
abstract mixin class _$LyricsEntryCopyWith<$Res> implements $LyricsEntryCopyWith<$Res> {
  factory _$LyricsEntryCopyWith(_LyricsEntry value, $Res Function(_LyricsEntry) _then) = __$LyricsEntryCopyWithImpl;
@override @useResult
$Res call({
 String trackKey, String? syncedLrc, String? plainLyrics, LyricsSource source, int offsetMs, int updatedAtMs
});




}
/// @nodoc
class __$LyricsEntryCopyWithImpl<$Res>
    implements _$LyricsEntryCopyWith<$Res> {
  __$LyricsEntryCopyWithImpl(this._self, this._then);

  final _LyricsEntry _self;
  final $Res Function(_LyricsEntry) _then;

/// Create a copy of LyricsEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? trackKey = null,Object? syncedLrc = freezed,Object? plainLyrics = freezed,Object? source = null,Object? offsetMs = null,Object? updatedAtMs = null,}) {
  return _then(_LyricsEntry(
trackKey: null == trackKey ? _self.trackKey : trackKey // ignore: cast_nullable_to_non_nullable
as String,syncedLrc: freezed == syncedLrc ? _self.syncedLrc : syncedLrc // ignore: cast_nullable_to_non_nullable
as String?,plainLyrics: freezed == plainLyrics ? _self.plainLyrics : plainLyrics // ignore: cast_nullable_to_non_nullable
as String?,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as LyricsSource,offsetMs: null == offsetMs ? _self.offsetMs : offsetMs // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
