// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'radio_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RadioStation {

 String get id; String get name; String get streamUrl; String? get category; String? get artworkUrl; String? get country; String? get codec; int? get bitrateKbps; bool get isFavorite; bool get isCustom; int get createdAtMs;
/// Create a copy of RadioStation
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RadioStationCopyWith<RadioStation> get copyWith => _$RadioStationCopyWithImpl<RadioStation>(this as RadioStation, _$identity);

  /// Serializes this RadioStation to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RadioStation&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.streamUrl, streamUrl) || other.streamUrl == streamUrl)&&(identical(other.category, category) || other.category == category)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.country, country) || other.country == country)&&(identical(other.codec, codec) || other.codec == codec)&&(identical(other.bitrateKbps, bitrateKbps) || other.bitrateKbps == bitrateKbps)&&(identical(other.isFavorite, isFavorite) || other.isFavorite == isFavorite)&&(identical(other.isCustom, isCustom) || other.isCustom == isCustom)&&(identical(other.createdAtMs, createdAtMs) || other.createdAtMs == createdAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,streamUrl,category,artworkUrl,country,codec,bitrateKbps,isFavorite,isCustom,createdAtMs);

@override
String toString() {
  return 'RadioStation(id: $id, name: $name, streamUrl: $streamUrl, category: $category, artworkUrl: $artworkUrl, country: $country, codec: $codec, bitrateKbps: $bitrateKbps, isFavorite: $isFavorite, isCustom: $isCustom, createdAtMs: $createdAtMs)';
}


}

/// @nodoc
abstract mixin class $RadioStationCopyWith<$Res>  {
  factory $RadioStationCopyWith(RadioStation value, $Res Function(RadioStation) _then) = _$RadioStationCopyWithImpl;
@useResult
$Res call({
 String id, String name, String streamUrl, String? category, String? artworkUrl, String? country, String? codec, int? bitrateKbps, bool isFavorite, bool isCustom, int createdAtMs
});




}
/// @nodoc
class _$RadioStationCopyWithImpl<$Res>
    implements $RadioStationCopyWith<$Res> {
  _$RadioStationCopyWithImpl(this._self, this._then);

  final RadioStation _self;
  final $Res Function(RadioStation) _then;

/// Create a copy of RadioStation
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? streamUrl = null,Object? category = freezed,Object? artworkUrl = freezed,Object? country = freezed,Object? codec = freezed,Object? bitrateKbps = freezed,Object? isFavorite = null,Object? isCustom = null,Object? createdAtMs = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,streamUrl: null == streamUrl ? _self.streamUrl : streamUrl // ignore: cast_nullable_to_non_nullable
as String,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,codec: freezed == codec ? _self.codec : codec // ignore: cast_nullable_to_non_nullable
as String?,bitrateKbps: freezed == bitrateKbps ? _self.bitrateKbps : bitrateKbps // ignore: cast_nullable_to_non_nullable
as int?,isFavorite: null == isFavorite ? _self.isFavorite : isFavorite // ignore: cast_nullable_to_non_nullable
as bool,isCustom: null == isCustom ? _self.isCustom : isCustom // ignore: cast_nullable_to_non_nullable
as bool,createdAtMs: null == createdAtMs ? _self.createdAtMs : createdAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [RadioStation].
extension RadioStationPatterns on RadioStation {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RadioStation value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RadioStation() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RadioStation value)  $default,){
final _that = this;
switch (_that) {
case _RadioStation():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RadioStation value)?  $default,){
final _that = this;
switch (_that) {
case _RadioStation() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String streamUrl,  String? category,  String? artworkUrl,  String? country,  String? codec,  int? bitrateKbps,  bool isFavorite,  bool isCustom,  int createdAtMs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RadioStation() when $default != null:
return $default(_that.id,_that.name,_that.streamUrl,_that.category,_that.artworkUrl,_that.country,_that.codec,_that.bitrateKbps,_that.isFavorite,_that.isCustom,_that.createdAtMs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String streamUrl,  String? category,  String? artworkUrl,  String? country,  String? codec,  int? bitrateKbps,  bool isFavorite,  bool isCustom,  int createdAtMs)  $default,) {final _that = this;
switch (_that) {
case _RadioStation():
return $default(_that.id,_that.name,_that.streamUrl,_that.category,_that.artworkUrl,_that.country,_that.codec,_that.bitrateKbps,_that.isFavorite,_that.isCustom,_that.createdAtMs);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String streamUrl,  String? category,  String? artworkUrl,  String? country,  String? codec,  int? bitrateKbps,  bool isFavorite,  bool isCustom,  int createdAtMs)?  $default,) {final _that = this;
switch (_that) {
case _RadioStation() when $default != null:
return $default(_that.id,_that.name,_that.streamUrl,_that.category,_that.artworkUrl,_that.country,_that.codec,_that.bitrateKbps,_that.isFavorite,_that.isCustom,_that.createdAtMs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RadioStation extends RadioStation {
  const _RadioStation({required this.id, required this.name, required this.streamUrl, this.category, this.artworkUrl, this.country, this.codec, this.bitrateKbps, this.isFavorite = false, this.isCustom = true, this.createdAtMs = 0}): super._();
  factory _RadioStation.fromJson(Map<String, dynamic> json) => _$RadioStationFromJson(json);

@override final  String id;
@override final  String name;
@override final  String streamUrl;
@override final  String? category;
@override final  String? artworkUrl;
@override final  String? country;
@override final  String? codec;
@override final  int? bitrateKbps;
@override@JsonKey() final  bool isFavorite;
@override@JsonKey() final  bool isCustom;
@override@JsonKey() final  int createdAtMs;

/// Create a copy of RadioStation
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RadioStationCopyWith<_RadioStation> get copyWith => __$RadioStationCopyWithImpl<_RadioStation>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RadioStationToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RadioStation&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.streamUrl, streamUrl) || other.streamUrl == streamUrl)&&(identical(other.category, category) || other.category == category)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.country, country) || other.country == country)&&(identical(other.codec, codec) || other.codec == codec)&&(identical(other.bitrateKbps, bitrateKbps) || other.bitrateKbps == bitrateKbps)&&(identical(other.isFavorite, isFavorite) || other.isFavorite == isFavorite)&&(identical(other.isCustom, isCustom) || other.isCustom == isCustom)&&(identical(other.createdAtMs, createdAtMs) || other.createdAtMs == createdAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,streamUrl,category,artworkUrl,country,codec,bitrateKbps,isFavorite,isCustom,createdAtMs);

@override
String toString() {
  return 'RadioStation(id: $id, name: $name, streamUrl: $streamUrl, category: $category, artworkUrl: $artworkUrl, country: $country, codec: $codec, bitrateKbps: $bitrateKbps, isFavorite: $isFavorite, isCustom: $isCustom, createdAtMs: $createdAtMs)';
}


}

/// @nodoc
abstract mixin class _$RadioStationCopyWith<$Res> implements $RadioStationCopyWith<$Res> {
  factory _$RadioStationCopyWith(_RadioStation value, $Res Function(_RadioStation) _then) = __$RadioStationCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String streamUrl, String? category, String? artworkUrl, String? country, String? codec, int? bitrateKbps, bool isFavorite, bool isCustom, int createdAtMs
});




}
/// @nodoc
class __$RadioStationCopyWithImpl<$Res>
    implements _$RadioStationCopyWith<$Res> {
  __$RadioStationCopyWithImpl(this._self, this._then);

  final _RadioStation _self;
  final $Res Function(_RadioStation) _then;

/// Create a copy of RadioStation
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? streamUrl = null,Object? category = freezed,Object? artworkUrl = freezed,Object? country = freezed,Object? codec = freezed,Object? bitrateKbps = freezed,Object? isFavorite = null,Object? isCustom = null,Object? createdAtMs = null,}) {
  return _then(_RadioStation(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,streamUrl: null == streamUrl ? _self.streamUrl : streamUrl // ignore: cast_nullable_to_non_nullable
as String,category: freezed == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,codec: freezed == codec ? _self.codec : codec // ignore: cast_nullable_to_non_nullable
as String?,bitrateKbps: freezed == bitrateKbps ? _self.bitrateKbps : bitrateKbps // ignore: cast_nullable_to_non_nullable
as int?,isFavorite: null == isFavorite ? _self.isFavorite : isFavorite // ignore: cast_nullable_to_non_nullable
as bool,isCustom: null == isCustom ? _self.isCustom : isCustom // ignore: cast_nullable_to_non_nullable
as bool,createdAtMs: null == createdAtMs ? _self.createdAtMs : createdAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
