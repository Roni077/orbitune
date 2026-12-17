// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ytm_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$YtmUrlTarget {

 YtmUrlTargetKind get kind; String get id; String get routePath;
/// Create a copy of YtmUrlTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmUrlTargetCopyWith<YtmUrlTarget> get copyWith => _$YtmUrlTargetCopyWithImpl<YtmUrlTarget>(this as YtmUrlTarget, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmUrlTarget&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.id, id) || other.id == id)&&(identical(other.routePath, routePath) || other.routePath == routePath));
}


@override
int get hashCode => Object.hash(runtimeType,kind,id,routePath);

@override
String toString() {
  return 'YtmUrlTarget(kind: $kind, id: $id, routePath: $routePath)';
}


}

/// @nodoc
abstract mixin class $YtmUrlTargetCopyWith<$Res>  {
  factory $YtmUrlTargetCopyWith(YtmUrlTarget value, $Res Function(YtmUrlTarget) _then) = _$YtmUrlTargetCopyWithImpl;
@useResult
$Res call({
 YtmUrlTargetKind kind, String id, String routePath
});




}
/// @nodoc
class _$YtmUrlTargetCopyWithImpl<$Res>
    implements $YtmUrlTargetCopyWith<$Res> {
  _$YtmUrlTargetCopyWithImpl(this._self, this._then);

  final YtmUrlTarget _self;
  final $Res Function(YtmUrlTarget) _then;

/// Create a copy of YtmUrlTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? id = null,Object? routePath = null,}) {
  return _then(_self.copyWith(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as YtmUrlTargetKind,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,routePath: null == routePath ? _self.routePath : routePath // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmUrlTarget].
extension YtmUrlTargetPatterns on YtmUrlTarget {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmUrlTarget value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmUrlTarget() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmUrlTarget value)  $default,){
final _that = this;
switch (_that) {
case _YtmUrlTarget():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmUrlTarget value)?  $default,){
final _that = this;
switch (_that) {
case _YtmUrlTarget() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( YtmUrlTargetKind kind,  String id,  String routePath)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmUrlTarget() when $default != null:
return $default(_that.kind,_that.id,_that.routePath);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( YtmUrlTargetKind kind,  String id,  String routePath)  $default,) {final _that = this;
switch (_that) {
case _YtmUrlTarget():
return $default(_that.kind,_that.id,_that.routePath);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( YtmUrlTargetKind kind,  String id,  String routePath)?  $default,) {final _that = this;
switch (_that) {
case _YtmUrlTarget() when $default != null:
return $default(_that.kind,_that.id,_that.routePath);case _:
  return null;

}
}

}

/// @nodoc


class _YtmUrlTarget extends YtmUrlTarget {
  const _YtmUrlTarget({required this.kind, required this.id, required this.routePath}): super._();
  

@override final  YtmUrlTargetKind kind;
@override final  String id;
@override final  String routePath;

/// Create a copy of YtmUrlTarget
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmUrlTargetCopyWith<_YtmUrlTarget> get copyWith => __$YtmUrlTargetCopyWithImpl<_YtmUrlTarget>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmUrlTarget&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.id, id) || other.id == id)&&(identical(other.routePath, routePath) || other.routePath == routePath));
}


@override
int get hashCode => Object.hash(runtimeType,kind,id,routePath);

@override
String toString() {
  return 'YtmUrlTarget(kind: $kind, id: $id, routePath: $routePath)';
}


}

/// @nodoc
abstract mixin class _$YtmUrlTargetCopyWith<$Res> implements $YtmUrlTargetCopyWith<$Res> {
  factory _$YtmUrlTargetCopyWith(_YtmUrlTarget value, $Res Function(_YtmUrlTarget) _then) = __$YtmUrlTargetCopyWithImpl;
@override @useResult
$Res call({
 YtmUrlTargetKind kind, String id, String routePath
});




}
/// @nodoc
class __$YtmUrlTargetCopyWithImpl<$Res>
    implements _$YtmUrlTargetCopyWith<$Res> {
  __$YtmUrlTargetCopyWithImpl(this._self, this._then);

  final _YtmUrlTarget _self;
  final $Res Function(_YtmUrlTarget) _then;

/// Create a copy of YtmUrlTarget
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? id = null,Object? routePath = null,}) {
  return _then(_YtmUrlTarget(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as YtmUrlTargetKind,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,routePath: null == routePath ? _self.routePath : routePath // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$YtmDiscoveryItem {

 String get id; YtmItemKind get kind; String get title; String get subtitle; String? get artworkUrl; int get durationMs; String? get artistId; String? get albumName; String? get albumId; String? get playlistId; int? get year;
/// Create a copy of YtmDiscoveryItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmDiscoveryItemCopyWith<YtmDiscoveryItem> get copyWith => _$YtmDiscoveryItemCopyWithImpl<YtmDiscoveryItem>(this as YtmDiscoveryItem, _$identity);

  /// Serializes this YtmDiscoveryItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmDiscoveryItem&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.title, title) || other.title == title)&&(identical(other.subtitle, subtitle) || other.subtitle == subtitle)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.durationMs, durationMs) || other.durationMs == durationMs)&&(identical(other.artistId, artistId) || other.artistId == artistId)&&(identical(other.albumName, albumName) || other.albumName == albumName)&&(identical(other.albumId, albumId) || other.albumId == albumId)&&(identical(other.playlistId, playlistId) || other.playlistId == playlistId)&&(identical(other.year, year) || other.year == year));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,kind,title,subtitle,artworkUrl,durationMs,artistId,albumName,albumId,playlistId,year);

@override
String toString() {
  return 'YtmDiscoveryItem(id: $id, kind: $kind, title: $title, subtitle: $subtitle, artworkUrl: $artworkUrl, durationMs: $durationMs, artistId: $artistId, albumName: $albumName, albumId: $albumId, playlistId: $playlistId, year: $year)';
}


}

/// @nodoc
abstract mixin class $YtmDiscoveryItemCopyWith<$Res>  {
  factory $YtmDiscoveryItemCopyWith(YtmDiscoveryItem value, $Res Function(YtmDiscoveryItem) _then) = _$YtmDiscoveryItemCopyWithImpl;
@useResult
$Res call({
 String id, YtmItemKind kind, String title, String subtitle, String? artworkUrl, int durationMs, String? artistId, String? albumName, String? albumId, String? playlistId, int? year
});




}
/// @nodoc
class _$YtmDiscoveryItemCopyWithImpl<$Res>
    implements $YtmDiscoveryItemCopyWith<$Res> {
  _$YtmDiscoveryItemCopyWithImpl(this._self, this._then);

  final YtmDiscoveryItem _self;
  final $Res Function(YtmDiscoveryItem) _then;

/// Create a copy of YtmDiscoveryItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? kind = null,Object? title = null,Object? subtitle = null,Object? artworkUrl = freezed,Object? durationMs = null,Object? artistId = freezed,Object? albumName = freezed,Object? albumId = freezed,Object? playlistId = freezed,Object? year = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as YtmItemKind,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,subtitle: null == subtitle ? _self.subtitle : subtitle // ignore: cast_nullable_to_non_nullable
as String,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,durationMs: null == durationMs ? _self.durationMs : durationMs // ignore: cast_nullable_to_non_nullable
as int,artistId: freezed == artistId ? _self.artistId : artistId // ignore: cast_nullable_to_non_nullable
as String?,albumName: freezed == albumName ? _self.albumName : albumName // ignore: cast_nullable_to_non_nullable
as String?,albumId: freezed == albumId ? _self.albumId : albumId // ignore: cast_nullable_to_non_nullable
as String?,playlistId: freezed == playlistId ? _self.playlistId : playlistId // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmDiscoveryItem].
extension YtmDiscoveryItemPatterns on YtmDiscoveryItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmDiscoveryItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmDiscoveryItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmDiscoveryItem value)  $default,){
final _that = this;
switch (_that) {
case _YtmDiscoveryItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmDiscoveryItem value)?  $default,){
final _that = this;
switch (_that) {
case _YtmDiscoveryItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  YtmItemKind kind,  String title,  String subtitle,  String? artworkUrl,  int durationMs,  String? artistId,  String? albumName,  String? albumId,  String? playlistId,  int? year)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmDiscoveryItem() when $default != null:
return $default(_that.id,_that.kind,_that.title,_that.subtitle,_that.artworkUrl,_that.durationMs,_that.artistId,_that.albumName,_that.albumId,_that.playlistId,_that.year);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  YtmItemKind kind,  String title,  String subtitle,  String? artworkUrl,  int durationMs,  String? artistId,  String? albumName,  String? albumId,  String? playlistId,  int? year)  $default,) {final _that = this;
switch (_that) {
case _YtmDiscoveryItem():
return $default(_that.id,_that.kind,_that.title,_that.subtitle,_that.artworkUrl,_that.durationMs,_that.artistId,_that.albumName,_that.albumId,_that.playlistId,_that.year);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  YtmItemKind kind,  String title,  String subtitle,  String? artworkUrl,  int durationMs,  String? artistId,  String? albumName,  String? albumId,  String? playlistId,  int? year)?  $default,) {final _that = this;
switch (_that) {
case _YtmDiscoveryItem() when $default != null:
return $default(_that.id,_that.kind,_that.title,_that.subtitle,_that.artworkUrl,_that.durationMs,_that.artistId,_that.albumName,_that.albumId,_that.playlistId,_that.year);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmDiscoveryItem extends YtmDiscoveryItem {
  const _YtmDiscoveryItem({required this.id, required this.kind, required this.title, required this.subtitle, this.artworkUrl, this.durationMs = 0, this.artistId, this.albumName, this.albumId, this.playlistId, this.year}): super._();
  factory _YtmDiscoveryItem.fromJson(Map<String, dynamic> json) => _$YtmDiscoveryItemFromJson(json);

@override final  String id;
@override final  YtmItemKind kind;
@override final  String title;
@override final  String subtitle;
@override final  String? artworkUrl;
@override@JsonKey() final  int durationMs;
@override final  String? artistId;
@override final  String? albumName;
@override final  String? albumId;
@override final  String? playlistId;
@override final  int? year;

/// Create a copy of YtmDiscoveryItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmDiscoveryItemCopyWith<_YtmDiscoveryItem> get copyWith => __$YtmDiscoveryItemCopyWithImpl<_YtmDiscoveryItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmDiscoveryItemToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmDiscoveryItem&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.title, title) || other.title == title)&&(identical(other.subtitle, subtitle) || other.subtitle == subtitle)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.durationMs, durationMs) || other.durationMs == durationMs)&&(identical(other.artistId, artistId) || other.artistId == artistId)&&(identical(other.albumName, albumName) || other.albumName == albumName)&&(identical(other.albumId, albumId) || other.albumId == albumId)&&(identical(other.playlistId, playlistId) || other.playlistId == playlistId)&&(identical(other.year, year) || other.year == year));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,kind,title,subtitle,artworkUrl,durationMs,artistId,albumName,albumId,playlistId,year);

@override
String toString() {
  return 'YtmDiscoveryItem(id: $id, kind: $kind, title: $title, subtitle: $subtitle, artworkUrl: $artworkUrl, durationMs: $durationMs, artistId: $artistId, albumName: $albumName, albumId: $albumId, playlistId: $playlistId, year: $year)';
}


}

/// @nodoc
abstract mixin class _$YtmDiscoveryItemCopyWith<$Res> implements $YtmDiscoveryItemCopyWith<$Res> {
  factory _$YtmDiscoveryItemCopyWith(_YtmDiscoveryItem value, $Res Function(_YtmDiscoveryItem) _then) = __$YtmDiscoveryItemCopyWithImpl;
@override @useResult
$Res call({
 String id, YtmItemKind kind, String title, String subtitle, String? artworkUrl, int durationMs, String? artistId, String? albumName, String? albumId, String? playlistId, int? year
});




}
/// @nodoc
class __$YtmDiscoveryItemCopyWithImpl<$Res>
    implements _$YtmDiscoveryItemCopyWith<$Res> {
  __$YtmDiscoveryItemCopyWithImpl(this._self, this._then);

  final _YtmDiscoveryItem _self;
  final $Res Function(_YtmDiscoveryItem) _then;

/// Create a copy of YtmDiscoveryItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kind = null,Object? title = null,Object? subtitle = null,Object? artworkUrl = freezed,Object? durationMs = null,Object? artistId = freezed,Object? albumName = freezed,Object? albumId = freezed,Object? playlistId = freezed,Object? year = freezed,}) {
  return _then(_YtmDiscoveryItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as YtmItemKind,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,subtitle: null == subtitle ? _self.subtitle : subtitle // ignore: cast_nullable_to_non_nullable
as String,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,durationMs: null == durationMs ? _self.durationMs : durationMs // ignore: cast_nullable_to_non_nullable
as int,artistId: freezed == artistId ? _self.artistId : artistId // ignore: cast_nullable_to_non_nullable
as String?,albumName: freezed == albumName ? _self.albumName : albumName // ignore: cast_nullable_to_non_nullable
as String?,albumId: freezed == albumId ? _self.albumId : albumId // ignore: cast_nullable_to_non_nullable
as String?,playlistId: freezed == playlistId ? _self.playlistId : playlistId // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$YtmHomeSection {

 String get id; String get title; String get categoryTag; List<YtmDiscoveryItem> get items;
/// Create a copy of YtmHomeSection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmHomeSectionCopyWith<YtmHomeSection> get copyWith => _$YtmHomeSectionCopyWithImpl<YtmHomeSection>(this as YtmHomeSection, _$identity);

  /// Serializes this YtmHomeSection to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmHomeSection&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.categoryTag, categoryTag) || other.categoryTag == categoryTag)&&const DeepCollectionEquality().equals(other.items, items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,categoryTag,const DeepCollectionEquality().hash(items));

@override
String toString() {
  return 'YtmHomeSection(id: $id, title: $title, categoryTag: $categoryTag, items: $items)';
}


}

/// @nodoc
abstract mixin class $YtmHomeSectionCopyWith<$Res>  {
  factory $YtmHomeSectionCopyWith(YtmHomeSection value, $Res Function(YtmHomeSection) _then) = _$YtmHomeSectionCopyWithImpl;
@useResult
$Res call({
 String id, String title, String categoryTag, List<YtmDiscoveryItem> items
});




}
/// @nodoc
class _$YtmHomeSectionCopyWithImpl<$Res>
    implements $YtmHomeSectionCopyWith<$Res> {
  _$YtmHomeSectionCopyWithImpl(this._self, this._then);

  final YtmHomeSection _self;
  final $Res Function(YtmHomeSection) _then;

/// Create a copy of YtmHomeSection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? categoryTag = null,Object? items = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,categoryTag: null == categoryTag ? _self.categoryTag : categoryTag // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmHomeSection].
extension YtmHomeSectionPatterns on YtmHomeSection {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmHomeSection value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmHomeSection() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmHomeSection value)  $default,){
final _that = this;
switch (_that) {
case _YtmHomeSection():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmHomeSection value)?  $default,){
final _that = this;
switch (_that) {
case _YtmHomeSection() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String categoryTag,  List<YtmDiscoveryItem> items)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmHomeSection() when $default != null:
return $default(_that.id,_that.title,_that.categoryTag,_that.items);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String categoryTag,  List<YtmDiscoveryItem> items)  $default,) {final _that = this;
switch (_that) {
case _YtmHomeSection():
return $default(_that.id,_that.title,_that.categoryTag,_that.items);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String categoryTag,  List<YtmDiscoveryItem> items)?  $default,) {final _that = this;
switch (_that) {
case _YtmHomeSection() when $default != null:
return $default(_that.id,_that.title,_that.categoryTag,_that.items);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmHomeSection implements YtmHomeSection {
  const _YtmHomeSection({required this.id, required this.title, this.categoryTag = 'suggested', final  List<YtmDiscoveryItem> items = const <YtmDiscoveryItem>[]}): _items = items;
  factory _YtmHomeSection.fromJson(Map<String, dynamic> json) => _$YtmHomeSectionFromJson(json);

@override final  String id;
@override final  String title;
@override@JsonKey() final  String categoryTag;
 final  List<YtmDiscoveryItem> _items;
@override@JsonKey() List<YtmDiscoveryItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of YtmHomeSection
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmHomeSectionCopyWith<_YtmHomeSection> get copyWith => __$YtmHomeSectionCopyWithImpl<_YtmHomeSection>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmHomeSectionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmHomeSection&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.categoryTag, categoryTag) || other.categoryTag == categoryTag)&&const DeepCollectionEquality().equals(other._items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,categoryTag,const DeepCollectionEquality().hash(_items));

@override
String toString() {
  return 'YtmHomeSection(id: $id, title: $title, categoryTag: $categoryTag, items: $items)';
}


}

/// @nodoc
abstract mixin class _$YtmHomeSectionCopyWith<$Res> implements $YtmHomeSectionCopyWith<$Res> {
  factory _$YtmHomeSectionCopyWith(_YtmHomeSection value, $Res Function(_YtmHomeSection) _then) = __$YtmHomeSectionCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String categoryTag, List<YtmDiscoveryItem> items
});




}
/// @nodoc
class __$YtmHomeSectionCopyWithImpl<$Res>
    implements _$YtmHomeSectionCopyWith<$Res> {
  __$YtmHomeSectionCopyWithImpl(this._self, this._then);

  final _YtmHomeSection _self;
  final $Res Function(_YtmHomeSection) _then;

/// Create a copy of YtmHomeSection
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? categoryTag = null,Object? items = null,}) {
  return _then(_YtmHomeSection(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,categoryTag: null == categoryTag ? _self.categoryTag : categoryTag // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}


}


/// @nodoc
mixin _$YtmCategoryTile {

 String get id; String get title; String get browseId; String? get params; bool get isMood; int? get accentColorValue;
/// Create a copy of YtmCategoryTile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmCategoryTileCopyWith<YtmCategoryTile> get copyWith => _$YtmCategoryTileCopyWithImpl<YtmCategoryTile>(this as YtmCategoryTile, _$identity);

  /// Serializes this YtmCategoryTile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmCategoryTile&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.browseId, browseId) || other.browseId == browseId)&&(identical(other.params, params) || other.params == params)&&(identical(other.isMood, isMood) || other.isMood == isMood)&&(identical(other.accentColorValue, accentColorValue) || other.accentColorValue == accentColorValue));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,browseId,params,isMood,accentColorValue);

@override
String toString() {
  return 'YtmCategoryTile(id: $id, title: $title, browseId: $browseId, params: $params, isMood: $isMood, accentColorValue: $accentColorValue)';
}


}

/// @nodoc
abstract mixin class $YtmCategoryTileCopyWith<$Res>  {
  factory $YtmCategoryTileCopyWith(YtmCategoryTile value, $Res Function(YtmCategoryTile) _then) = _$YtmCategoryTileCopyWithImpl;
@useResult
$Res call({
 String id, String title, String browseId, String? params, bool isMood, int? accentColorValue
});




}
/// @nodoc
class _$YtmCategoryTileCopyWithImpl<$Res>
    implements $YtmCategoryTileCopyWith<$Res> {
  _$YtmCategoryTileCopyWithImpl(this._self, this._then);

  final YtmCategoryTile _self;
  final $Res Function(YtmCategoryTile) _then;

/// Create a copy of YtmCategoryTile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? browseId = null,Object? params = freezed,Object? isMood = null,Object? accentColorValue = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,browseId: null == browseId ? _self.browseId : browseId // ignore: cast_nullable_to_non_nullable
as String,params: freezed == params ? _self.params : params // ignore: cast_nullable_to_non_nullable
as String?,isMood: null == isMood ? _self.isMood : isMood // ignore: cast_nullable_to_non_nullable
as bool,accentColorValue: freezed == accentColorValue ? _self.accentColorValue : accentColorValue // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmCategoryTile].
extension YtmCategoryTilePatterns on YtmCategoryTile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmCategoryTile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmCategoryTile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmCategoryTile value)  $default,){
final _that = this;
switch (_that) {
case _YtmCategoryTile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmCategoryTile value)?  $default,){
final _that = this;
switch (_that) {
case _YtmCategoryTile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String browseId,  String? params,  bool isMood,  int? accentColorValue)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmCategoryTile() when $default != null:
return $default(_that.id,_that.title,_that.browseId,_that.params,_that.isMood,_that.accentColorValue);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String browseId,  String? params,  bool isMood,  int? accentColorValue)  $default,) {final _that = this;
switch (_that) {
case _YtmCategoryTile():
return $default(_that.id,_that.title,_that.browseId,_that.params,_that.isMood,_that.accentColorValue);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String browseId,  String? params,  bool isMood,  int? accentColorValue)?  $default,) {final _that = this;
switch (_that) {
case _YtmCategoryTile() when $default != null:
return $default(_that.id,_that.title,_that.browseId,_that.params,_that.isMood,_that.accentColorValue);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmCategoryTile implements YtmCategoryTile {
  const _YtmCategoryTile({required this.id, required this.title, required this.browseId, this.params, this.isMood = false, this.accentColorValue});
  factory _YtmCategoryTile.fromJson(Map<String, dynamic> json) => _$YtmCategoryTileFromJson(json);

@override final  String id;
@override final  String title;
@override final  String browseId;
@override final  String? params;
@override@JsonKey() final  bool isMood;
@override final  int? accentColorValue;

/// Create a copy of YtmCategoryTile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmCategoryTileCopyWith<_YtmCategoryTile> get copyWith => __$YtmCategoryTileCopyWithImpl<_YtmCategoryTile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmCategoryTileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmCategoryTile&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.browseId, browseId) || other.browseId == browseId)&&(identical(other.params, params) || other.params == params)&&(identical(other.isMood, isMood) || other.isMood == isMood)&&(identical(other.accentColorValue, accentColorValue) || other.accentColorValue == accentColorValue));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,browseId,params,isMood,accentColorValue);

@override
String toString() {
  return 'YtmCategoryTile(id: $id, title: $title, browseId: $browseId, params: $params, isMood: $isMood, accentColorValue: $accentColorValue)';
}


}

/// @nodoc
abstract mixin class _$YtmCategoryTileCopyWith<$Res> implements $YtmCategoryTileCopyWith<$Res> {
  factory _$YtmCategoryTileCopyWith(_YtmCategoryTile value, $Res Function(_YtmCategoryTile) _then) = __$YtmCategoryTileCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String browseId, String? params, bool isMood, int? accentColorValue
});




}
/// @nodoc
class __$YtmCategoryTileCopyWithImpl<$Res>
    implements _$YtmCategoryTileCopyWith<$Res> {
  __$YtmCategoryTileCopyWithImpl(this._self, this._then);

  final _YtmCategoryTile _self;
  final $Res Function(_YtmCategoryTile) _then;

/// Create a copy of YtmCategoryTile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? browseId = null,Object? params = freezed,Object? isMood = null,Object? accentColorValue = freezed,}) {
  return _then(_YtmCategoryTile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,browseId: null == browseId ? _self.browseId : browseId // ignore: cast_nullable_to_non_nullable
as String,params: freezed == params ? _self.params : params // ignore: cast_nullable_to_non_nullable
as String?,isMood: null == isMood ? _self.isMood : isMood // ignore: cast_nullable_to_non_nullable
as bool,accentColorValue: freezed == accentColorValue ? _self.accentColorValue : accentColorValue // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$YtmChartsData {

 List<YtmDiscoveryItem> get trendingSongs; List<YtmDiscoveryItem> get topVideos; List<YtmDiscoveryItem> get topArtists; List<YtmDiscoveryItem> get chartPlaylists;
/// Create a copy of YtmChartsData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmChartsDataCopyWith<YtmChartsData> get copyWith => _$YtmChartsDataCopyWithImpl<YtmChartsData>(this as YtmChartsData, _$identity);

  /// Serializes this YtmChartsData to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmChartsData&&const DeepCollectionEquality().equals(other.trendingSongs, trendingSongs)&&const DeepCollectionEquality().equals(other.topVideos, topVideos)&&const DeepCollectionEquality().equals(other.topArtists, topArtists)&&const DeepCollectionEquality().equals(other.chartPlaylists, chartPlaylists));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(trendingSongs),const DeepCollectionEquality().hash(topVideos),const DeepCollectionEquality().hash(topArtists),const DeepCollectionEquality().hash(chartPlaylists));

@override
String toString() {
  return 'YtmChartsData(trendingSongs: $trendingSongs, topVideos: $topVideos, topArtists: $topArtists, chartPlaylists: $chartPlaylists)';
}


}

/// @nodoc
abstract mixin class $YtmChartsDataCopyWith<$Res>  {
  factory $YtmChartsDataCopyWith(YtmChartsData value, $Res Function(YtmChartsData) _then) = _$YtmChartsDataCopyWithImpl;
@useResult
$Res call({
 List<YtmDiscoveryItem> trendingSongs, List<YtmDiscoveryItem> topVideos, List<YtmDiscoveryItem> topArtists, List<YtmDiscoveryItem> chartPlaylists
});




}
/// @nodoc
class _$YtmChartsDataCopyWithImpl<$Res>
    implements $YtmChartsDataCopyWith<$Res> {
  _$YtmChartsDataCopyWithImpl(this._self, this._then);

  final YtmChartsData _self;
  final $Res Function(YtmChartsData) _then;

/// Create a copy of YtmChartsData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? trendingSongs = null,Object? topVideos = null,Object? topArtists = null,Object? chartPlaylists = null,}) {
  return _then(_self.copyWith(
trendingSongs: null == trendingSongs ? _self.trendingSongs : trendingSongs // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,topVideos: null == topVideos ? _self.topVideos : topVideos // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,topArtists: null == topArtists ? _self.topArtists : topArtists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,chartPlaylists: null == chartPlaylists ? _self.chartPlaylists : chartPlaylists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmChartsData].
extension YtmChartsDataPatterns on YtmChartsData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmChartsData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmChartsData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmChartsData value)  $default,){
final _that = this;
switch (_that) {
case _YtmChartsData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmChartsData value)?  $default,){
final _that = this;
switch (_that) {
case _YtmChartsData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<YtmDiscoveryItem> trendingSongs,  List<YtmDiscoveryItem> topVideos,  List<YtmDiscoveryItem> topArtists,  List<YtmDiscoveryItem> chartPlaylists)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmChartsData() when $default != null:
return $default(_that.trendingSongs,_that.topVideos,_that.topArtists,_that.chartPlaylists);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<YtmDiscoveryItem> trendingSongs,  List<YtmDiscoveryItem> topVideos,  List<YtmDiscoveryItem> topArtists,  List<YtmDiscoveryItem> chartPlaylists)  $default,) {final _that = this;
switch (_that) {
case _YtmChartsData():
return $default(_that.trendingSongs,_that.topVideos,_that.topArtists,_that.chartPlaylists);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<YtmDiscoveryItem> trendingSongs,  List<YtmDiscoveryItem> topVideos,  List<YtmDiscoveryItem> topArtists,  List<YtmDiscoveryItem> chartPlaylists)?  $default,) {final _that = this;
switch (_that) {
case _YtmChartsData() when $default != null:
return $default(_that.trendingSongs,_that.topVideos,_that.topArtists,_that.chartPlaylists);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmChartsData implements YtmChartsData {
  const _YtmChartsData({final  List<YtmDiscoveryItem> trendingSongs = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> topVideos = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> topArtists = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> chartPlaylists = const <YtmDiscoveryItem>[]}): _trendingSongs = trendingSongs,_topVideos = topVideos,_topArtists = topArtists,_chartPlaylists = chartPlaylists;
  factory _YtmChartsData.fromJson(Map<String, dynamic> json) => _$YtmChartsDataFromJson(json);

 final  List<YtmDiscoveryItem> _trendingSongs;
@override@JsonKey() List<YtmDiscoveryItem> get trendingSongs {
  if (_trendingSongs is EqualUnmodifiableListView) return _trendingSongs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_trendingSongs);
}

 final  List<YtmDiscoveryItem> _topVideos;
@override@JsonKey() List<YtmDiscoveryItem> get topVideos {
  if (_topVideos is EqualUnmodifiableListView) return _topVideos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_topVideos);
}

 final  List<YtmDiscoveryItem> _topArtists;
@override@JsonKey() List<YtmDiscoveryItem> get topArtists {
  if (_topArtists is EqualUnmodifiableListView) return _topArtists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_topArtists);
}

 final  List<YtmDiscoveryItem> _chartPlaylists;
@override@JsonKey() List<YtmDiscoveryItem> get chartPlaylists {
  if (_chartPlaylists is EqualUnmodifiableListView) return _chartPlaylists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_chartPlaylists);
}


/// Create a copy of YtmChartsData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmChartsDataCopyWith<_YtmChartsData> get copyWith => __$YtmChartsDataCopyWithImpl<_YtmChartsData>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmChartsDataToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmChartsData&&const DeepCollectionEquality().equals(other._trendingSongs, _trendingSongs)&&const DeepCollectionEquality().equals(other._topVideos, _topVideos)&&const DeepCollectionEquality().equals(other._topArtists, _topArtists)&&const DeepCollectionEquality().equals(other._chartPlaylists, _chartPlaylists));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_trendingSongs),const DeepCollectionEquality().hash(_topVideos),const DeepCollectionEquality().hash(_topArtists),const DeepCollectionEquality().hash(_chartPlaylists));

@override
String toString() {
  return 'YtmChartsData(trendingSongs: $trendingSongs, topVideos: $topVideos, topArtists: $topArtists, chartPlaylists: $chartPlaylists)';
}


}

/// @nodoc
abstract mixin class _$YtmChartsDataCopyWith<$Res> implements $YtmChartsDataCopyWith<$Res> {
  factory _$YtmChartsDataCopyWith(_YtmChartsData value, $Res Function(_YtmChartsData) _then) = __$YtmChartsDataCopyWithImpl;
@override @useResult
$Res call({
 List<YtmDiscoveryItem> trendingSongs, List<YtmDiscoveryItem> topVideos, List<YtmDiscoveryItem> topArtists, List<YtmDiscoveryItem> chartPlaylists
});




}
/// @nodoc
class __$YtmChartsDataCopyWithImpl<$Res>
    implements _$YtmChartsDataCopyWith<$Res> {
  __$YtmChartsDataCopyWithImpl(this._self, this._then);

  final _YtmChartsData _self;
  final $Res Function(_YtmChartsData) _then;

/// Create a copy of YtmChartsData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? trendingSongs = null,Object? topVideos = null,Object? topArtists = null,Object? chartPlaylists = null,}) {
  return _then(_YtmChartsData(
trendingSongs: null == trendingSongs ? _self._trendingSongs : trendingSongs // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,topVideos: null == topVideos ? _self._topVideos : topVideos // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,topArtists: null == topArtists ? _self._topArtists : topArtists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,chartPlaylists: null == chartPlaylists ? _self._chartPlaylists : chartPlaylists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}


}


/// @nodoc
mixin _$YtmExploreData {

 YtmChartsData get charts; List<YtmDiscoveryItem> get newReleases; List<YtmDiscoveryItem> get popularAlbums; List<YtmCategoryTile> get genres; List<YtmCategoryTile> get moods;
/// Create a copy of YtmExploreData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmExploreDataCopyWith<YtmExploreData> get copyWith => _$YtmExploreDataCopyWithImpl<YtmExploreData>(this as YtmExploreData, _$identity);

  /// Serializes this YtmExploreData to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmExploreData&&(identical(other.charts, charts) || other.charts == charts)&&const DeepCollectionEquality().equals(other.newReleases, newReleases)&&const DeepCollectionEquality().equals(other.popularAlbums, popularAlbums)&&const DeepCollectionEquality().equals(other.genres, genres)&&const DeepCollectionEquality().equals(other.moods, moods));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,charts,const DeepCollectionEquality().hash(newReleases),const DeepCollectionEquality().hash(popularAlbums),const DeepCollectionEquality().hash(genres),const DeepCollectionEquality().hash(moods));

@override
String toString() {
  return 'YtmExploreData(charts: $charts, newReleases: $newReleases, popularAlbums: $popularAlbums, genres: $genres, moods: $moods)';
}


}

/// @nodoc
abstract mixin class $YtmExploreDataCopyWith<$Res>  {
  factory $YtmExploreDataCopyWith(YtmExploreData value, $Res Function(YtmExploreData) _then) = _$YtmExploreDataCopyWithImpl;
@useResult
$Res call({
 YtmChartsData charts, List<YtmDiscoveryItem> newReleases, List<YtmDiscoveryItem> popularAlbums, List<YtmCategoryTile> genres, List<YtmCategoryTile> moods
});


$YtmChartsDataCopyWith<$Res> get charts;

}
/// @nodoc
class _$YtmExploreDataCopyWithImpl<$Res>
    implements $YtmExploreDataCopyWith<$Res> {
  _$YtmExploreDataCopyWithImpl(this._self, this._then);

  final YtmExploreData _self;
  final $Res Function(YtmExploreData) _then;

/// Create a copy of YtmExploreData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? charts = null,Object? newReleases = null,Object? popularAlbums = null,Object? genres = null,Object? moods = null,}) {
  return _then(_self.copyWith(
charts: null == charts ? _self.charts : charts // ignore: cast_nullable_to_non_nullable
as YtmChartsData,newReleases: null == newReleases ? _self.newReleases : newReleases // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,popularAlbums: null == popularAlbums ? _self.popularAlbums : popularAlbums // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,genres: null == genres ? _self.genres : genres // ignore: cast_nullable_to_non_nullable
as List<YtmCategoryTile>,moods: null == moods ? _self.moods : moods // ignore: cast_nullable_to_non_nullable
as List<YtmCategoryTile>,
  ));
}
/// Create a copy of YtmExploreData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$YtmChartsDataCopyWith<$Res> get charts {
  
  return $YtmChartsDataCopyWith<$Res>(_self.charts, (value) {
    return _then(_self.copyWith(charts: value));
  });
}
}


/// Adds pattern-matching-related methods to [YtmExploreData].
extension YtmExploreDataPatterns on YtmExploreData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmExploreData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmExploreData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmExploreData value)  $default,){
final _that = this;
switch (_that) {
case _YtmExploreData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmExploreData value)?  $default,){
final _that = this;
switch (_that) {
case _YtmExploreData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( YtmChartsData charts,  List<YtmDiscoveryItem> newReleases,  List<YtmDiscoveryItem> popularAlbums,  List<YtmCategoryTile> genres,  List<YtmCategoryTile> moods)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmExploreData() when $default != null:
return $default(_that.charts,_that.newReleases,_that.popularAlbums,_that.genres,_that.moods);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( YtmChartsData charts,  List<YtmDiscoveryItem> newReleases,  List<YtmDiscoveryItem> popularAlbums,  List<YtmCategoryTile> genres,  List<YtmCategoryTile> moods)  $default,) {final _that = this;
switch (_that) {
case _YtmExploreData():
return $default(_that.charts,_that.newReleases,_that.popularAlbums,_that.genres,_that.moods);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( YtmChartsData charts,  List<YtmDiscoveryItem> newReleases,  List<YtmDiscoveryItem> popularAlbums,  List<YtmCategoryTile> genres,  List<YtmCategoryTile> moods)?  $default,) {final _that = this;
switch (_that) {
case _YtmExploreData() when $default != null:
return $default(_that.charts,_that.newReleases,_that.popularAlbums,_that.genres,_that.moods);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmExploreData implements YtmExploreData {
  const _YtmExploreData({required this.charts, final  List<YtmDiscoveryItem> newReleases = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> popularAlbums = const <YtmDiscoveryItem>[], final  List<YtmCategoryTile> genres = const <YtmCategoryTile>[], final  List<YtmCategoryTile> moods = const <YtmCategoryTile>[]}): _newReleases = newReleases,_popularAlbums = popularAlbums,_genres = genres,_moods = moods;
  factory _YtmExploreData.fromJson(Map<String, dynamic> json) => _$YtmExploreDataFromJson(json);

@override final  YtmChartsData charts;
 final  List<YtmDiscoveryItem> _newReleases;
@override@JsonKey() List<YtmDiscoveryItem> get newReleases {
  if (_newReleases is EqualUnmodifiableListView) return _newReleases;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_newReleases);
}

 final  List<YtmDiscoveryItem> _popularAlbums;
@override@JsonKey() List<YtmDiscoveryItem> get popularAlbums {
  if (_popularAlbums is EqualUnmodifiableListView) return _popularAlbums;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_popularAlbums);
}

 final  List<YtmCategoryTile> _genres;
@override@JsonKey() List<YtmCategoryTile> get genres {
  if (_genres is EqualUnmodifiableListView) return _genres;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_genres);
}

 final  List<YtmCategoryTile> _moods;
@override@JsonKey() List<YtmCategoryTile> get moods {
  if (_moods is EqualUnmodifiableListView) return _moods;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_moods);
}


/// Create a copy of YtmExploreData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmExploreDataCopyWith<_YtmExploreData> get copyWith => __$YtmExploreDataCopyWithImpl<_YtmExploreData>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmExploreDataToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmExploreData&&(identical(other.charts, charts) || other.charts == charts)&&const DeepCollectionEquality().equals(other._newReleases, _newReleases)&&const DeepCollectionEquality().equals(other._popularAlbums, _popularAlbums)&&const DeepCollectionEquality().equals(other._genres, _genres)&&const DeepCollectionEquality().equals(other._moods, _moods));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,charts,const DeepCollectionEquality().hash(_newReleases),const DeepCollectionEquality().hash(_popularAlbums),const DeepCollectionEquality().hash(_genres),const DeepCollectionEquality().hash(_moods));

@override
String toString() {
  return 'YtmExploreData(charts: $charts, newReleases: $newReleases, popularAlbums: $popularAlbums, genres: $genres, moods: $moods)';
}


}

/// @nodoc
abstract mixin class _$YtmExploreDataCopyWith<$Res> implements $YtmExploreDataCopyWith<$Res> {
  factory _$YtmExploreDataCopyWith(_YtmExploreData value, $Res Function(_YtmExploreData) _then) = __$YtmExploreDataCopyWithImpl;
@override @useResult
$Res call({
 YtmChartsData charts, List<YtmDiscoveryItem> newReleases, List<YtmDiscoveryItem> popularAlbums, List<YtmCategoryTile> genres, List<YtmCategoryTile> moods
});


@override $YtmChartsDataCopyWith<$Res> get charts;

}
/// @nodoc
class __$YtmExploreDataCopyWithImpl<$Res>
    implements _$YtmExploreDataCopyWith<$Res> {
  __$YtmExploreDataCopyWithImpl(this._self, this._then);

  final _YtmExploreData _self;
  final $Res Function(_YtmExploreData) _then;

/// Create a copy of YtmExploreData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? charts = null,Object? newReleases = null,Object? popularAlbums = null,Object? genres = null,Object? moods = null,}) {
  return _then(_YtmExploreData(
charts: null == charts ? _self.charts : charts // ignore: cast_nullable_to_non_nullable
as YtmChartsData,newReleases: null == newReleases ? _self._newReleases : newReleases // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,popularAlbums: null == popularAlbums ? _self._popularAlbums : popularAlbums // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,genres: null == genres ? _self._genres : genres // ignore: cast_nullable_to_non_nullable
as List<YtmCategoryTile>,moods: null == moods ? _self._moods : moods // ignore: cast_nullable_to_non_nullable
as List<YtmCategoryTile>,
  ));
}

/// Create a copy of YtmExploreData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$YtmChartsDataCopyWith<$Res> get charts {
  
  return $YtmChartsDataCopyWith<$Res>(_self.charts, (value) {
    return _then(_self.copyWith(charts: value));
  });
}
}


/// @nodoc
mixin _$YtmSearchResults {

 String get query; List<YtmDiscoveryItem> get allItems; List<YtmDiscoveryItem> get songs; List<YtmDiscoveryItem> get artists; List<YtmDiscoveryItem> get albums; List<YtmDiscoveryItem> get playlists; List<YtmDiscoveryItem> get videos;
/// Create a copy of YtmSearchResults
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmSearchResultsCopyWith<YtmSearchResults> get copyWith => _$YtmSearchResultsCopyWithImpl<YtmSearchResults>(this as YtmSearchResults, _$identity);

  /// Serializes this YtmSearchResults to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmSearchResults&&(identical(other.query, query) || other.query == query)&&const DeepCollectionEquality().equals(other.allItems, allItems)&&const DeepCollectionEquality().equals(other.songs, songs)&&const DeepCollectionEquality().equals(other.artists, artists)&&const DeepCollectionEquality().equals(other.albums, albums)&&const DeepCollectionEquality().equals(other.playlists, playlists)&&const DeepCollectionEquality().equals(other.videos, videos));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,query,const DeepCollectionEquality().hash(allItems),const DeepCollectionEquality().hash(songs),const DeepCollectionEquality().hash(artists),const DeepCollectionEquality().hash(albums),const DeepCollectionEquality().hash(playlists),const DeepCollectionEquality().hash(videos));

@override
String toString() {
  return 'YtmSearchResults(query: $query, allItems: $allItems, songs: $songs, artists: $artists, albums: $albums, playlists: $playlists, videos: $videos)';
}


}

/// @nodoc
abstract mixin class $YtmSearchResultsCopyWith<$Res>  {
  factory $YtmSearchResultsCopyWith(YtmSearchResults value, $Res Function(YtmSearchResults) _then) = _$YtmSearchResultsCopyWithImpl;
@useResult
$Res call({
 String query, List<YtmDiscoveryItem> allItems, List<YtmDiscoveryItem> songs, List<YtmDiscoveryItem> artists, List<YtmDiscoveryItem> albums, List<YtmDiscoveryItem> playlists, List<YtmDiscoveryItem> videos
});




}
/// @nodoc
class _$YtmSearchResultsCopyWithImpl<$Res>
    implements $YtmSearchResultsCopyWith<$Res> {
  _$YtmSearchResultsCopyWithImpl(this._self, this._then);

  final YtmSearchResults _self;
  final $Res Function(YtmSearchResults) _then;

/// Create a copy of YtmSearchResults
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? query = null,Object? allItems = null,Object? songs = null,Object? artists = null,Object? albums = null,Object? playlists = null,Object? videos = null,}) {
  return _then(_self.copyWith(
query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,allItems: null == allItems ? _self.allItems : allItems // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,songs: null == songs ? _self.songs : songs // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,artists: null == artists ? _self.artists : artists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,albums: null == albums ? _self.albums : albums // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,playlists: null == playlists ? _self.playlists : playlists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,videos: null == videos ? _self.videos : videos // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmSearchResults].
extension YtmSearchResultsPatterns on YtmSearchResults {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmSearchResults value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmSearchResults() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmSearchResults value)  $default,){
final _that = this;
switch (_that) {
case _YtmSearchResults():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmSearchResults value)?  $default,){
final _that = this;
switch (_that) {
case _YtmSearchResults() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String query,  List<YtmDiscoveryItem> allItems,  List<YtmDiscoveryItem> songs,  List<YtmDiscoveryItem> artists,  List<YtmDiscoveryItem> albums,  List<YtmDiscoveryItem> playlists,  List<YtmDiscoveryItem> videos)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmSearchResults() when $default != null:
return $default(_that.query,_that.allItems,_that.songs,_that.artists,_that.albums,_that.playlists,_that.videos);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String query,  List<YtmDiscoveryItem> allItems,  List<YtmDiscoveryItem> songs,  List<YtmDiscoveryItem> artists,  List<YtmDiscoveryItem> albums,  List<YtmDiscoveryItem> playlists,  List<YtmDiscoveryItem> videos)  $default,) {final _that = this;
switch (_that) {
case _YtmSearchResults():
return $default(_that.query,_that.allItems,_that.songs,_that.artists,_that.albums,_that.playlists,_that.videos);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String query,  List<YtmDiscoveryItem> allItems,  List<YtmDiscoveryItem> songs,  List<YtmDiscoveryItem> artists,  List<YtmDiscoveryItem> albums,  List<YtmDiscoveryItem> playlists,  List<YtmDiscoveryItem> videos)?  $default,) {final _that = this;
switch (_that) {
case _YtmSearchResults() when $default != null:
return $default(_that.query,_that.allItems,_that.songs,_that.artists,_that.albums,_that.playlists,_that.videos);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmSearchResults implements YtmSearchResults {
  const _YtmSearchResults({required this.query, final  List<YtmDiscoveryItem> allItems = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> songs = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> artists = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> albums = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> playlists = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> videos = const <YtmDiscoveryItem>[]}): _allItems = allItems,_songs = songs,_artists = artists,_albums = albums,_playlists = playlists,_videos = videos;
  factory _YtmSearchResults.fromJson(Map<String, dynamic> json) => _$YtmSearchResultsFromJson(json);

@override final  String query;
 final  List<YtmDiscoveryItem> _allItems;
@override@JsonKey() List<YtmDiscoveryItem> get allItems {
  if (_allItems is EqualUnmodifiableListView) return _allItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allItems);
}

 final  List<YtmDiscoveryItem> _songs;
@override@JsonKey() List<YtmDiscoveryItem> get songs {
  if (_songs is EqualUnmodifiableListView) return _songs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_songs);
}

 final  List<YtmDiscoveryItem> _artists;
@override@JsonKey() List<YtmDiscoveryItem> get artists {
  if (_artists is EqualUnmodifiableListView) return _artists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_artists);
}

 final  List<YtmDiscoveryItem> _albums;
@override@JsonKey() List<YtmDiscoveryItem> get albums {
  if (_albums is EqualUnmodifiableListView) return _albums;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_albums);
}

 final  List<YtmDiscoveryItem> _playlists;
@override@JsonKey() List<YtmDiscoveryItem> get playlists {
  if (_playlists is EqualUnmodifiableListView) return _playlists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_playlists);
}

 final  List<YtmDiscoveryItem> _videos;
@override@JsonKey() List<YtmDiscoveryItem> get videos {
  if (_videos is EqualUnmodifiableListView) return _videos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_videos);
}


/// Create a copy of YtmSearchResults
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmSearchResultsCopyWith<_YtmSearchResults> get copyWith => __$YtmSearchResultsCopyWithImpl<_YtmSearchResults>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmSearchResultsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmSearchResults&&(identical(other.query, query) || other.query == query)&&const DeepCollectionEquality().equals(other._allItems, _allItems)&&const DeepCollectionEquality().equals(other._songs, _songs)&&const DeepCollectionEquality().equals(other._artists, _artists)&&const DeepCollectionEquality().equals(other._albums, _albums)&&const DeepCollectionEquality().equals(other._playlists, _playlists)&&const DeepCollectionEquality().equals(other._videos, _videos));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,query,const DeepCollectionEquality().hash(_allItems),const DeepCollectionEquality().hash(_songs),const DeepCollectionEquality().hash(_artists),const DeepCollectionEquality().hash(_albums),const DeepCollectionEquality().hash(_playlists),const DeepCollectionEquality().hash(_videos));

@override
String toString() {
  return 'YtmSearchResults(query: $query, allItems: $allItems, songs: $songs, artists: $artists, albums: $albums, playlists: $playlists, videos: $videos)';
}


}

/// @nodoc
abstract mixin class _$YtmSearchResultsCopyWith<$Res> implements $YtmSearchResultsCopyWith<$Res> {
  factory _$YtmSearchResultsCopyWith(_YtmSearchResults value, $Res Function(_YtmSearchResults) _then) = __$YtmSearchResultsCopyWithImpl;
@override @useResult
$Res call({
 String query, List<YtmDiscoveryItem> allItems, List<YtmDiscoveryItem> songs, List<YtmDiscoveryItem> artists, List<YtmDiscoveryItem> albums, List<YtmDiscoveryItem> playlists, List<YtmDiscoveryItem> videos
});




}
/// @nodoc
class __$YtmSearchResultsCopyWithImpl<$Res>
    implements _$YtmSearchResultsCopyWith<$Res> {
  __$YtmSearchResultsCopyWithImpl(this._self, this._then);

  final _YtmSearchResults _self;
  final $Res Function(_YtmSearchResults) _then;

/// Create a copy of YtmSearchResults
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? query = null,Object? allItems = null,Object? songs = null,Object? artists = null,Object? albums = null,Object? playlists = null,Object? videos = null,}) {
  return _then(_YtmSearchResults(
query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,allItems: null == allItems ? _self._allItems : allItems // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,songs: null == songs ? _self._songs : songs // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,artists: null == artists ? _self._artists : artists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,albums: null == albums ? _self._albums : albums // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,playlists: null == playlists ? _self._playlists : playlists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,videos: null == videos ? _self._videos : videos // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}


}


/// @nodoc
mixin _$YtmSongDetails {

 Track get track; String? get description; List<YtmDiscoveryItem> get relatedSongs; List<YtmDiscoveryItem> get suggestedTracks;
/// Create a copy of YtmSongDetails
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmSongDetailsCopyWith<YtmSongDetails> get copyWith => _$YtmSongDetailsCopyWithImpl<YtmSongDetails>(this as YtmSongDetails, _$identity);

  /// Serializes this YtmSongDetails to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmSongDetails&&(identical(other.track, track) || other.track == track)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.relatedSongs, relatedSongs)&&const DeepCollectionEquality().equals(other.suggestedTracks, suggestedTracks));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,track,description,const DeepCollectionEquality().hash(relatedSongs),const DeepCollectionEquality().hash(suggestedTracks));

@override
String toString() {
  return 'YtmSongDetails(track: $track, description: $description, relatedSongs: $relatedSongs, suggestedTracks: $suggestedTracks)';
}


}

/// @nodoc
abstract mixin class $YtmSongDetailsCopyWith<$Res>  {
  factory $YtmSongDetailsCopyWith(YtmSongDetails value, $Res Function(YtmSongDetails) _then) = _$YtmSongDetailsCopyWithImpl;
@useResult
$Res call({
 Track track, String? description, List<YtmDiscoveryItem> relatedSongs, List<YtmDiscoveryItem> suggestedTracks
});


$TrackCopyWith<$Res> get track;

}
/// @nodoc
class _$YtmSongDetailsCopyWithImpl<$Res>
    implements $YtmSongDetailsCopyWith<$Res> {
  _$YtmSongDetailsCopyWithImpl(this._self, this._then);

  final YtmSongDetails _self;
  final $Res Function(YtmSongDetails) _then;

/// Create a copy of YtmSongDetails
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? track = null,Object? description = freezed,Object? relatedSongs = null,Object? suggestedTracks = null,}) {
  return _then(_self.copyWith(
track: null == track ? _self.track : track // ignore: cast_nullable_to_non_nullable
as Track,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,relatedSongs: null == relatedSongs ? _self.relatedSongs : relatedSongs // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,suggestedTracks: null == suggestedTracks ? _self.suggestedTracks : suggestedTracks // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}
/// Create a copy of YtmSongDetails
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TrackCopyWith<$Res> get track {
  
  return $TrackCopyWith<$Res>(_self.track, (value) {
    return _then(_self.copyWith(track: value));
  });
}
}


/// Adds pattern-matching-related methods to [YtmSongDetails].
extension YtmSongDetailsPatterns on YtmSongDetails {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmSongDetails value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmSongDetails() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmSongDetails value)  $default,){
final _that = this;
switch (_that) {
case _YtmSongDetails():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmSongDetails value)?  $default,){
final _that = this;
switch (_that) {
case _YtmSongDetails() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Track track,  String? description,  List<YtmDiscoveryItem> relatedSongs,  List<YtmDiscoveryItem> suggestedTracks)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmSongDetails() when $default != null:
return $default(_that.track,_that.description,_that.relatedSongs,_that.suggestedTracks);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Track track,  String? description,  List<YtmDiscoveryItem> relatedSongs,  List<YtmDiscoveryItem> suggestedTracks)  $default,) {final _that = this;
switch (_that) {
case _YtmSongDetails():
return $default(_that.track,_that.description,_that.relatedSongs,_that.suggestedTracks);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Track track,  String? description,  List<YtmDiscoveryItem> relatedSongs,  List<YtmDiscoveryItem> suggestedTracks)?  $default,) {final _that = this;
switch (_that) {
case _YtmSongDetails() when $default != null:
return $default(_that.track,_that.description,_that.relatedSongs,_that.suggestedTracks);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmSongDetails implements YtmSongDetails {
  const _YtmSongDetails({required this.track, this.description, final  List<YtmDiscoveryItem> relatedSongs = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> suggestedTracks = const <YtmDiscoveryItem>[]}): _relatedSongs = relatedSongs,_suggestedTracks = suggestedTracks;
  factory _YtmSongDetails.fromJson(Map<String, dynamic> json) => _$YtmSongDetailsFromJson(json);

@override final  Track track;
@override final  String? description;
 final  List<YtmDiscoveryItem> _relatedSongs;
@override@JsonKey() List<YtmDiscoveryItem> get relatedSongs {
  if (_relatedSongs is EqualUnmodifiableListView) return _relatedSongs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_relatedSongs);
}

 final  List<YtmDiscoveryItem> _suggestedTracks;
@override@JsonKey() List<YtmDiscoveryItem> get suggestedTracks {
  if (_suggestedTracks is EqualUnmodifiableListView) return _suggestedTracks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_suggestedTracks);
}


/// Create a copy of YtmSongDetails
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmSongDetailsCopyWith<_YtmSongDetails> get copyWith => __$YtmSongDetailsCopyWithImpl<_YtmSongDetails>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmSongDetailsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmSongDetails&&(identical(other.track, track) || other.track == track)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other._relatedSongs, _relatedSongs)&&const DeepCollectionEquality().equals(other._suggestedTracks, _suggestedTracks));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,track,description,const DeepCollectionEquality().hash(_relatedSongs),const DeepCollectionEquality().hash(_suggestedTracks));

@override
String toString() {
  return 'YtmSongDetails(track: $track, description: $description, relatedSongs: $relatedSongs, suggestedTracks: $suggestedTracks)';
}


}

/// @nodoc
abstract mixin class _$YtmSongDetailsCopyWith<$Res> implements $YtmSongDetailsCopyWith<$Res> {
  factory _$YtmSongDetailsCopyWith(_YtmSongDetails value, $Res Function(_YtmSongDetails) _then) = __$YtmSongDetailsCopyWithImpl;
@override @useResult
$Res call({
 Track track, String? description, List<YtmDiscoveryItem> relatedSongs, List<YtmDiscoveryItem> suggestedTracks
});


@override $TrackCopyWith<$Res> get track;

}
/// @nodoc
class __$YtmSongDetailsCopyWithImpl<$Res>
    implements _$YtmSongDetailsCopyWith<$Res> {
  __$YtmSongDetailsCopyWithImpl(this._self, this._then);

  final _YtmSongDetails _self;
  final $Res Function(_YtmSongDetails) _then;

/// Create a copy of YtmSongDetails
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? track = null,Object? description = freezed,Object? relatedSongs = null,Object? suggestedTracks = null,}) {
  return _then(_YtmSongDetails(
track: null == track ? _self.track : track // ignore: cast_nullable_to_non_nullable
as Track,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,relatedSongs: null == relatedSongs ? _self._relatedSongs : relatedSongs // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,suggestedTracks: null == suggestedTracks ? _self._suggestedTracks : suggestedTracks // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}

/// Create a copy of YtmSongDetails
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TrackCopyWith<$Res> get track {
  
  return $TrackCopyWith<$Res>(_self.track, (value) {
    return _then(_self.copyWith(track: value));
  });
}
}


/// @nodoc
mixin _$YtmArtistDetails {

 String get id; String get name; String? get description; String? get artworkUrl; List<YtmDiscoveryItem> get topSongs; List<YtmDiscoveryItem> get albums; List<YtmDiscoveryItem> get singles; List<YtmDiscoveryItem> get videos; List<YtmDiscoveryItem> get featuredPlaylists; List<YtmDiscoveryItem> get similarArtists;
/// Create a copy of YtmArtistDetails
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmArtistDetailsCopyWith<YtmArtistDetails> get copyWith => _$YtmArtistDetailsCopyWithImpl<YtmArtistDetails>(this as YtmArtistDetails, _$identity);

  /// Serializes this YtmArtistDetails to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmArtistDetails&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&const DeepCollectionEquality().equals(other.topSongs, topSongs)&&const DeepCollectionEquality().equals(other.albums, albums)&&const DeepCollectionEquality().equals(other.singles, singles)&&const DeepCollectionEquality().equals(other.videos, videos)&&const DeepCollectionEquality().equals(other.featuredPlaylists, featuredPlaylists)&&const DeepCollectionEquality().equals(other.similarArtists, similarArtists));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,description,artworkUrl,const DeepCollectionEquality().hash(topSongs),const DeepCollectionEquality().hash(albums),const DeepCollectionEquality().hash(singles),const DeepCollectionEquality().hash(videos),const DeepCollectionEquality().hash(featuredPlaylists),const DeepCollectionEquality().hash(similarArtists));

@override
String toString() {
  return 'YtmArtistDetails(id: $id, name: $name, description: $description, artworkUrl: $artworkUrl, topSongs: $topSongs, albums: $albums, singles: $singles, videos: $videos, featuredPlaylists: $featuredPlaylists, similarArtists: $similarArtists)';
}


}

/// @nodoc
abstract mixin class $YtmArtistDetailsCopyWith<$Res>  {
  factory $YtmArtistDetailsCopyWith(YtmArtistDetails value, $Res Function(YtmArtistDetails) _then) = _$YtmArtistDetailsCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? description, String? artworkUrl, List<YtmDiscoveryItem> topSongs, List<YtmDiscoveryItem> albums, List<YtmDiscoveryItem> singles, List<YtmDiscoveryItem> videos, List<YtmDiscoveryItem> featuredPlaylists, List<YtmDiscoveryItem> similarArtists
});




}
/// @nodoc
class _$YtmArtistDetailsCopyWithImpl<$Res>
    implements $YtmArtistDetailsCopyWith<$Res> {
  _$YtmArtistDetailsCopyWithImpl(this._self, this._then);

  final YtmArtistDetails _self;
  final $Res Function(YtmArtistDetails) _then;

/// Create a copy of YtmArtistDetails
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? artworkUrl = freezed,Object? topSongs = null,Object? albums = null,Object? singles = null,Object? videos = null,Object? featuredPlaylists = null,Object? similarArtists = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,topSongs: null == topSongs ? _self.topSongs : topSongs // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,albums: null == albums ? _self.albums : albums // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,singles: null == singles ? _self.singles : singles // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,videos: null == videos ? _self.videos : videos // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,featuredPlaylists: null == featuredPlaylists ? _self.featuredPlaylists : featuredPlaylists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,similarArtists: null == similarArtists ? _self.similarArtists : similarArtists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmArtistDetails].
extension YtmArtistDetailsPatterns on YtmArtistDetails {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmArtistDetails value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmArtistDetails() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmArtistDetails value)  $default,){
final _that = this;
switch (_that) {
case _YtmArtistDetails():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmArtistDetails value)?  $default,){
final _that = this;
switch (_that) {
case _YtmArtistDetails() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  String? artworkUrl,  List<YtmDiscoveryItem> topSongs,  List<YtmDiscoveryItem> albums,  List<YtmDiscoveryItem> singles,  List<YtmDiscoveryItem> videos,  List<YtmDiscoveryItem> featuredPlaylists,  List<YtmDiscoveryItem> similarArtists)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmArtistDetails() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.artworkUrl,_that.topSongs,_that.albums,_that.singles,_that.videos,_that.featuredPlaylists,_that.similarArtists);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  String? artworkUrl,  List<YtmDiscoveryItem> topSongs,  List<YtmDiscoveryItem> albums,  List<YtmDiscoveryItem> singles,  List<YtmDiscoveryItem> videos,  List<YtmDiscoveryItem> featuredPlaylists,  List<YtmDiscoveryItem> similarArtists)  $default,) {final _that = this;
switch (_that) {
case _YtmArtistDetails():
return $default(_that.id,_that.name,_that.description,_that.artworkUrl,_that.topSongs,_that.albums,_that.singles,_that.videos,_that.featuredPlaylists,_that.similarArtists);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? description,  String? artworkUrl,  List<YtmDiscoveryItem> topSongs,  List<YtmDiscoveryItem> albums,  List<YtmDiscoveryItem> singles,  List<YtmDiscoveryItem> videos,  List<YtmDiscoveryItem> featuredPlaylists,  List<YtmDiscoveryItem> similarArtists)?  $default,) {final _that = this;
switch (_that) {
case _YtmArtistDetails() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.artworkUrl,_that.topSongs,_that.albums,_that.singles,_that.videos,_that.featuredPlaylists,_that.similarArtists);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmArtistDetails implements YtmArtistDetails {
  const _YtmArtistDetails({required this.id, required this.name, this.description, this.artworkUrl, final  List<YtmDiscoveryItem> topSongs = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> albums = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> singles = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> videos = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> featuredPlaylists = const <YtmDiscoveryItem>[], final  List<YtmDiscoveryItem> similarArtists = const <YtmDiscoveryItem>[]}): _topSongs = topSongs,_albums = albums,_singles = singles,_videos = videos,_featuredPlaylists = featuredPlaylists,_similarArtists = similarArtists;
  factory _YtmArtistDetails.fromJson(Map<String, dynamic> json) => _$YtmArtistDetailsFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? description;
@override final  String? artworkUrl;
 final  List<YtmDiscoveryItem> _topSongs;
@override@JsonKey() List<YtmDiscoveryItem> get topSongs {
  if (_topSongs is EqualUnmodifiableListView) return _topSongs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_topSongs);
}

 final  List<YtmDiscoveryItem> _albums;
@override@JsonKey() List<YtmDiscoveryItem> get albums {
  if (_albums is EqualUnmodifiableListView) return _albums;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_albums);
}

 final  List<YtmDiscoveryItem> _singles;
@override@JsonKey() List<YtmDiscoveryItem> get singles {
  if (_singles is EqualUnmodifiableListView) return _singles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_singles);
}

 final  List<YtmDiscoveryItem> _videos;
@override@JsonKey() List<YtmDiscoveryItem> get videos {
  if (_videos is EqualUnmodifiableListView) return _videos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_videos);
}

 final  List<YtmDiscoveryItem> _featuredPlaylists;
@override@JsonKey() List<YtmDiscoveryItem> get featuredPlaylists {
  if (_featuredPlaylists is EqualUnmodifiableListView) return _featuredPlaylists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_featuredPlaylists);
}

 final  List<YtmDiscoveryItem> _similarArtists;
@override@JsonKey() List<YtmDiscoveryItem> get similarArtists {
  if (_similarArtists is EqualUnmodifiableListView) return _similarArtists;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_similarArtists);
}


/// Create a copy of YtmArtistDetails
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmArtistDetailsCopyWith<_YtmArtistDetails> get copyWith => __$YtmArtistDetailsCopyWithImpl<_YtmArtistDetails>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmArtistDetailsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmArtistDetails&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&const DeepCollectionEquality().equals(other._topSongs, _topSongs)&&const DeepCollectionEquality().equals(other._albums, _albums)&&const DeepCollectionEquality().equals(other._singles, _singles)&&const DeepCollectionEquality().equals(other._videos, _videos)&&const DeepCollectionEquality().equals(other._featuredPlaylists, _featuredPlaylists)&&const DeepCollectionEquality().equals(other._similarArtists, _similarArtists));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,description,artworkUrl,const DeepCollectionEquality().hash(_topSongs),const DeepCollectionEquality().hash(_albums),const DeepCollectionEquality().hash(_singles),const DeepCollectionEquality().hash(_videos),const DeepCollectionEquality().hash(_featuredPlaylists),const DeepCollectionEquality().hash(_similarArtists));

@override
String toString() {
  return 'YtmArtistDetails(id: $id, name: $name, description: $description, artworkUrl: $artworkUrl, topSongs: $topSongs, albums: $albums, singles: $singles, videos: $videos, featuredPlaylists: $featuredPlaylists, similarArtists: $similarArtists)';
}


}

/// @nodoc
abstract mixin class _$YtmArtistDetailsCopyWith<$Res> implements $YtmArtistDetailsCopyWith<$Res> {
  factory _$YtmArtistDetailsCopyWith(_YtmArtistDetails value, $Res Function(_YtmArtistDetails) _then) = __$YtmArtistDetailsCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? description, String? artworkUrl, List<YtmDiscoveryItem> topSongs, List<YtmDiscoveryItem> albums, List<YtmDiscoveryItem> singles, List<YtmDiscoveryItem> videos, List<YtmDiscoveryItem> featuredPlaylists, List<YtmDiscoveryItem> similarArtists
});




}
/// @nodoc
class __$YtmArtistDetailsCopyWithImpl<$Res>
    implements _$YtmArtistDetailsCopyWith<$Res> {
  __$YtmArtistDetailsCopyWithImpl(this._self, this._then);

  final _YtmArtistDetails _self;
  final $Res Function(_YtmArtistDetails) _then;

/// Create a copy of YtmArtistDetails
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? artworkUrl = freezed,Object? topSongs = null,Object? albums = null,Object? singles = null,Object? videos = null,Object? featuredPlaylists = null,Object? similarArtists = null,}) {
  return _then(_YtmArtistDetails(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,topSongs: null == topSongs ? _self._topSongs : topSongs // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,albums: null == albums ? _self._albums : albums // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,singles: null == singles ? _self._singles : singles // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,videos: null == videos ? _self._videos : videos // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,featuredPlaylists: null == featuredPlaylists ? _self._featuredPlaylists : featuredPlaylists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,similarArtists: null == similarArtists ? _self._similarArtists : similarArtists // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}


}


/// @nodoc
mixin _$YtmAlbumDetails {

 String get id; String get playlistId; String get title; String get artistName; String? get artistId; int? get year; String? get description; String? get artworkUrl; List<YtmDiscoveryItem> get tracks;
/// Create a copy of YtmAlbumDetails
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmAlbumDetailsCopyWith<YtmAlbumDetails> get copyWith => _$YtmAlbumDetailsCopyWithImpl<YtmAlbumDetails>(this as YtmAlbumDetails, _$identity);

  /// Serializes this YtmAlbumDetails to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmAlbumDetails&&(identical(other.id, id) || other.id == id)&&(identical(other.playlistId, playlistId) || other.playlistId == playlistId)&&(identical(other.title, title) || other.title == title)&&(identical(other.artistName, artistName) || other.artistName == artistName)&&(identical(other.artistId, artistId) || other.artistId == artistId)&&(identical(other.year, year) || other.year == year)&&(identical(other.description, description) || other.description == description)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&const DeepCollectionEquality().equals(other.tracks, tracks));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,playlistId,title,artistName,artistId,year,description,artworkUrl,const DeepCollectionEquality().hash(tracks));

@override
String toString() {
  return 'YtmAlbumDetails(id: $id, playlistId: $playlistId, title: $title, artistName: $artistName, artistId: $artistId, year: $year, description: $description, artworkUrl: $artworkUrl, tracks: $tracks)';
}


}

/// @nodoc
abstract mixin class $YtmAlbumDetailsCopyWith<$Res>  {
  factory $YtmAlbumDetailsCopyWith(YtmAlbumDetails value, $Res Function(YtmAlbumDetails) _then) = _$YtmAlbumDetailsCopyWithImpl;
@useResult
$Res call({
 String id, String playlistId, String title, String artistName, String? artistId, int? year, String? description, String? artworkUrl, List<YtmDiscoveryItem> tracks
});




}
/// @nodoc
class _$YtmAlbumDetailsCopyWithImpl<$Res>
    implements $YtmAlbumDetailsCopyWith<$Res> {
  _$YtmAlbumDetailsCopyWithImpl(this._self, this._then);

  final YtmAlbumDetails _self;
  final $Res Function(YtmAlbumDetails) _then;

/// Create a copy of YtmAlbumDetails
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? playlistId = null,Object? title = null,Object? artistName = null,Object? artistId = freezed,Object? year = freezed,Object? description = freezed,Object? artworkUrl = freezed,Object? tracks = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,playlistId: null == playlistId ? _self.playlistId : playlistId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,artistName: null == artistName ? _self.artistName : artistName // ignore: cast_nullable_to_non_nullable
as String,artistId: freezed == artistId ? _self.artistId : artistId // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,tracks: null == tracks ? _self.tracks : tracks // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmAlbumDetails].
extension YtmAlbumDetailsPatterns on YtmAlbumDetails {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmAlbumDetails value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmAlbumDetails() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmAlbumDetails value)  $default,){
final _that = this;
switch (_that) {
case _YtmAlbumDetails():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmAlbumDetails value)?  $default,){
final _that = this;
switch (_that) {
case _YtmAlbumDetails() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String playlistId,  String title,  String artistName,  String? artistId,  int? year,  String? description,  String? artworkUrl,  List<YtmDiscoveryItem> tracks)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmAlbumDetails() when $default != null:
return $default(_that.id,_that.playlistId,_that.title,_that.artistName,_that.artistId,_that.year,_that.description,_that.artworkUrl,_that.tracks);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String playlistId,  String title,  String artistName,  String? artistId,  int? year,  String? description,  String? artworkUrl,  List<YtmDiscoveryItem> tracks)  $default,) {final _that = this;
switch (_that) {
case _YtmAlbumDetails():
return $default(_that.id,_that.playlistId,_that.title,_that.artistName,_that.artistId,_that.year,_that.description,_that.artworkUrl,_that.tracks);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String playlistId,  String title,  String artistName,  String? artistId,  int? year,  String? description,  String? artworkUrl,  List<YtmDiscoveryItem> tracks)?  $default,) {final _that = this;
switch (_that) {
case _YtmAlbumDetails() when $default != null:
return $default(_that.id,_that.playlistId,_that.title,_that.artistName,_that.artistId,_that.year,_that.description,_that.artworkUrl,_that.tracks);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmAlbumDetails implements YtmAlbumDetails {
  const _YtmAlbumDetails({required this.id, required this.playlistId, required this.title, required this.artistName, this.artistId, this.year, this.description, this.artworkUrl, final  List<YtmDiscoveryItem> tracks = const <YtmDiscoveryItem>[]}): _tracks = tracks;
  factory _YtmAlbumDetails.fromJson(Map<String, dynamic> json) => _$YtmAlbumDetailsFromJson(json);

@override final  String id;
@override final  String playlistId;
@override final  String title;
@override final  String artistName;
@override final  String? artistId;
@override final  int? year;
@override final  String? description;
@override final  String? artworkUrl;
 final  List<YtmDiscoveryItem> _tracks;
@override@JsonKey() List<YtmDiscoveryItem> get tracks {
  if (_tracks is EqualUnmodifiableListView) return _tracks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tracks);
}


/// Create a copy of YtmAlbumDetails
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmAlbumDetailsCopyWith<_YtmAlbumDetails> get copyWith => __$YtmAlbumDetailsCopyWithImpl<_YtmAlbumDetails>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmAlbumDetailsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmAlbumDetails&&(identical(other.id, id) || other.id == id)&&(identical(other.playlistId, playlistId) || other.playlistId == playlistId)&&(identical(other.title, title) || other.title == title)&&(identical(other.artistName, artistName) || other.artistName == artistName)&&(identical(other.artistId, artistId) || other.artistId == artistId)&&(identical(other.year, year) || other.year == year)&&(identical(other.description, description) || other.description == description)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&const DeepCollectionEquality().equals(other._tracks, _tracks));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,playlistId,title,artistName,artistId,year,description,artworkUrl,const DeepCollectionEquality().hash(_tracks));

@override
String toString() {
  return 'YtmAlbumDetails(id: $id, playlistId: $playlistId, title: $title, artistName: $artistName, artistId: $artistId, year: $year, description: $description, artworkUrl: $artworkUrl, tracks: $tracks)';
}


}

/// @nodoc
abstract mixin class _$YtmAlbumDetailsCopyWith<$Res> implements $YtmAlbumDetailsCopyWith<$Res> {
  factory _$YtmAlbumDetailsCopyWith(_YtmAlbumDetails value, $Res Function(_YtmAlbumDetails) _then) = __$YtmAlbumDetailsCopyWithImpl;
@override @useResult
$Res call({
 String id, String playlistId, String title, String artistName, String? artistId, int? year, String? description, String? artworkUrl, List<YtmDiscoveryItem> tracks
});




}
/// @nodoc
class __$YtmAlbumDetailsCopyWithImpl<$Res>
    implements _$YtmAlbumDetailsCopyWith<$Res> {
  __$YtmAlbumDetailsCopyWithImpl(this._self, this._then);

  final _YtmAlbumDetails _self;
  final $Res Function(_YtmAlbumDetails) _then;

/// Create a copy of YtmAlbumDetails
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? playlistId = null,Object? title = null,Object? artistName = null,Object? artistId = freezed,Object? year = freezed,Object? description = freezed,Object? artworkUrl = freezed,Object? tracks = null,}) {
  return _then(_YtmAlbumDetails(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,playlistId: null == playlistId ? _self.playlistId : playlistId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,artistName: null == artistName ? _self.artistName : artistName // ignore: cast_nullable_to_non_nullable
as String,artistId: freezed == artistId ? _self.artistId : artistId // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,tracks: null == tracks ? _self._tracks : tracks // ignore: cast_nullable_to_non_nullable
as List<YtmDiscoveryItem>,
  ));
}


}


/// @nodoc
mixin _$YtmPlaylistDetails {

 String get id; String get title; String get authorName; String? get authorId; String? get description; String? get artworkUrl; int get trackCount; bool get isLocal; List<Track> get tracks;
/// Create a copy of YtmPlaylistDetails
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$YtmPlaylistDetailsCopyWith<YtmPlaylistDetails> get copyWith => _$YtmPlaylistDetailsCopyWithImpl<YtmPlaylistDetails>(this as YtmPlaylistDetails, _$identity);

  /// Serializes this YtmPlaylistDetails to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is YtmPlaylistDetails&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.authorName, authorName) || other.authorName == authorName)&&(identical(other.authorId, authorId) || other.authorId == authorId)&&(identical(other.description, description) || other.description == description)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.trackCount, trackCount) || other.trackCount == trackCount)&&(identical(other.isLocal, isLocal) || other.isLocal == isLocal)&&const DeepCollectionEquality().equals(other.tracks, tracks));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,authorName,authorId,description,artworkUrl,trackCount,isLocal,const DeepCollectionEquality().hash(tracks));

@override
String toString() {
  return 'YtmPlaylistDetails(id: $id, title: $title, authorName: $authorName, authorId: $authorId, description: $description, artworkUrl: $artworkUrl, trackCount: $trackCount, isLocal: $isLocal, tracks: $tracks)';
}


}

/// @nodoc
abstract mixin class $YtmPlaylistDetailsCopyWith<$Res>  {
  factory $YtmPlaylistDetailsCopyWith(YtmPlaylistDetails value, $Res Function(YtmPlaylistDetails) _then) = _$YtmPlaylistDetailsCopyWithImpl;
@useResult
$Res call({
 String id, String title, String authorName, String? authorId, String? description, String? artworkUrl, int trackCount, bool isLocal, List<Track> tracks
});




}
/// @nodoc
class _$YtmPlaylistDetailsCopyWithImpl<$Res>
    implements $YtmPlaylistDetailsCopyWith<$Res> {
  _$YtmPlaylistDetailsCopyWithImpl(this._self, this._then);

  final YtmPlaylistDetails _self;
  final $Res Function(YtmPlaylistDetails) _then;

/// Create a copy of YtmPlaylistDetails
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? authorName = null,Object? authorId = freezed,Object? description = freezed,Object? artworkUrl = freezed,Object? trackCount = null,Object? isLocal = null,Object? tracks = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,authorName: null == authorName ? _self.authorName : authorName // ignore: cast_nullable_to_non_nullable
as String,authorId: freezed == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,trackCount: null == trackCount ? _self.trackCount : trackCount // ignore: cast_nullable_to_non_nullable
as int,isLocal: null == isLocal ? _self.isLocal : isLocal // ignore: cast_nullable_to_non_nullable
as bool,tracks: null == tracks ? _self.tracks : tracks // ignore: cast_nullable_to_non_nullable
as List<Track>,
  ));
}

}


/// Adds pattern-matching-related methods to [YtmPlaylistDetails].
extension YtmPlaylistDetailsPatterns on YtmPlaylistDetails {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _YtmPlaylistDetails value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _YtmPlaylistDetails() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _YtmPlaylistDetails value)  $default,){
final _that = this;
switch (_that) {
case _YtmPlaylistDetails():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _YtmPlaylistDetails value)?  $default,){
final _that = this;
switch (_that) {
case _YtmPlaylistDetails() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String authorName,  String? authorId,  String? description,  String? artworkUrl,  int trackCount,  bool isLocal,  List<Track> tracks)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _YtmPlaylistDetails() when $default != null:
return $default(_that.id,_that.title,_that.authorName,_that.authorId,_that.description,_that.artworkUrl,_that.trackCount,_that.isLocal,_that.tracks);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String authorName,  String? authorId,  String? description,  String? artworkUrl,  int trackCount,  bool isLocal,  List<Track> tracks)  $default,) {final _that = this;
switch (_that) {
case _YtmPlaylistDetails():
return $default(_that.id,_that.title,_that.authorName,_that.authorId,_that.description,_that.artworkUrl,_that.trackCount,_that.isLocal,_that.tracks);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String authorName,  String? authorId,  String? description,  String? artworkUrl,  int trackCount,  bool isLocal,  List<Track> tracks)?  $default,) {final _that = this;
switch (_that) {
case _YtmPlaylistDetails() when $default != null:
return $default(_that.id,_that.title,_that.authorName,_that.authorId,_that.description,_that.artworkUrl,_that.trackCount,_that.isLocal,_that.tracks);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _YtmPlaylistDetails implements YtmPlaylistDetails {
  const _YtmPlaylistDetails({required this.id, required this.title, required this.authorName, this.authorId, this.description, this.artworkUrl, this.trackCount = 0, this.isLocal = false, final  List<Track> tracks = const <Track>[]}): _tracks = tracks;
  factory _YtmPlaylistDetails.fromJson(Map<String, dynamic> json) => _$YtmPlaylistDetailsFromJson(json);

@override final  String id;
@override final  String title;
@override final  String authorName;
@override final  String? authorId;
@override final  String? description;
@override final  String? artworkUrl;
@override@JsonKey() final  int trackCount;
@override@JsonKey() final  bool isLocal;
 final  List<Track> _tracks;
@override@JsonKey() List<Track> get tracks {
  if (_tracks is EqualUnmodifiableListView) return _tracks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tracks);
}


/// Create a copy of YtmPlaylistDetails
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$YtmPlaylistDetailsCopyWith<_YtmPlaylistDetails> get copyWith => __$YtmPlaylistDetailsCopyWithImpl<_YtmPlaylistDetails>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$YtmPlaylistDetailsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _YtmPlaylistDetails&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.authorName, authorName) || other.authorName == authorName)&&(identical(other.authorId, authorId) || other.authorId == authorId)&&(identical(other.description, description) || other.description == description)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.trackCount, trackCount) || other.trackCount == trackCount)&&(identical(other.isLocal, isLocal) || other.isLocal == isLocal)&&const DeepCollectionEquality().equals(other._tracks, _tracks));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,authorName,authorId,description,artworkUrl,trackCount,isLocal,const DeepCollectionEquality().hash(_tracks));

@override
String toString() {
  return 'YtmPlaylistDetails(id: $id, title: $title, authorName: $authorName, authorId: $authorId, description: $description, artworkUrl: $artworkUrl, trackCount: $trackCount, isLocal: $isLocal, tracks: $tracks)';
}


}

/// @nodoc
abstract mixin class _$YtmPlaylistDetailsCopyWith<$Res> implements $YtmPlaylistDetailsCopyWith<$Res> {
  factory _$YtmPlaylistDetailsCopyWith(_YtmPlaylistDetails value, $Res Function(_YtmPlaylistDetails) _then) = __$YtmPlaylistDetailsCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String authorName, String? authorId, String? description, String? artworkUrl, int trackCount, bool isLocal, List<Track> tracks
});




}
/// @nodoc
class __$YtmPlaylistDetailsCopyWithImpl<$Res>
    implements _$YtmPlaylistDetailsCopyWith<$Res> {
  __$YtmPlaylistDetailsCopyWithImpl(this._self, this._then);

  final _YtmPlaylistDetails _self;
  final $Res Function(_YtmPlaylistDetails) _then;

/// Create a copy of YtmPlaylistDetails
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? authorName = null,Object? authorId = freezed,Object? description = freezed,Object? artworkUrl = freezed,Object? trackCount = null,Object? isLocal = null,Object? tracks = null,}) {
  return _then(_YtmPlaylistDetails(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,authorName: null == authorName ? _self.authorName : authorName // ignore: cast_nullable_to_non_nullable
as String,authorId: freezed == authorId ? _self.authorId : authorId // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,trackCount: null == trackCount ? _self.trackCount : trackCount // ignore: cast_nullable_to_non_nullable
as int,isLocal: null == isLocal ? _self.isLocal : isLocal // ignore: cast_nullable_to_non_nullable
as bool,tracks: null == tracks ? _self._tracks : tracks // ignore: cast_nullable_to_non_nullable
as List<Track>,
  ));
}


}

// dart format on
