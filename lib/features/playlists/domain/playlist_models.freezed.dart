// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'playlist_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SmartPlaylistRule {

 SmartPlaylistKind get kind; TrackSourceType? get sourceFilter; int get minPlayCount; int get limit;
/// Create a copy of SmartPlaylistRule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SmartPlaylistRuleCopyWith<SmartPlaylistRule> get copyWith => _$SmartPlaylistRuleCopyWithImpl<SmartPlaylistRule>(this as SmartPlaylistRule, _$identity);

  /// Serializes this SmartPlaylistRule to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SmartPlaylistRule&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.sourceFilter, sourceFilter) || other.sourceFilter == sourceFilter)&&(identical(other.minPlayCount, minPlayCount) || other.minPlayCount == minPlayCount)&&(identical(other.limit, limit) || other.limit == limit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,sourceFilter,minPlayCount,limit);

@override
String toString() {
  return 'SmartPlaylistRule(kind: $kind, sourceFilter: $sourceFilter, minPlayCount: $minPlayCount, limit: $limit)';
}


}

/// @nodoc
abstract mixin class $SmartPlaylistRuleCopyWith<$Res>  {
  factory $SmartPlaylistRuleCopyWith(SmartPlaylistRule value, $Res Function(SmartPlaylistRule) _then) = _$SmartPlaylistRuleCopyWithImpl;
@useResult
$Res call({
 SmartPlaylistKind kind, TrackSourceType? sourceFilter, int minPlayCount, int limit
});




}
/// @nodoc
class _$SmartPlaylistRuleCopyWithImpl<$Res>
    implements $SmartPlaylistRuleCopyWith<$Res> {
  _$SmartPlaylistRuleCopyWithImpl(this._self, this._then);

  final SmartPlaylistRule _self;
  final $Res Function(SmartPlaylistRule) _then;

/// Create a copy of SmartPlaylistRule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? sourceFilter = freezed,Object? minPlayCount = null,Object? limit = null,}) {
  return _then(_self.copyWith(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SmartPlaylistKind,sourceFilter: freezed == sourceFilter ? _self.sourceFilter : sourceFilter // ignore: cast_nullable_to_non_nullable
as TrackSourceType?,minPlayCount: null == minPlayCount ? _self.minPlayCount : minPlayCount // ignore: cast_nullable_to_non_nullable
as int,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [SmartPlaylistRule].
extension SmartPlaylistRulePatterns on SmartPlaylistRule {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SmartPlaylistRule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SmartPlaylistRule() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SmartPlaylistRule value)  $default,){
final _that = this;
switch (_that) {
case _SmartPlaylistRule():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SmartPlaylistRule value)?  $default,){
final _that = this;
switch (_that) {
case _SmartPlaylistRule() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SmartPlaylistKind kind,  TrackSourceType? sourceFilter,  int minPlayCount,  int limit)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SmartPlaylistRule() when $default != null:
return $default(_that.kind,_that.sourceFilter,_that.minPlayCount,_that.limit);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SmartPlaylistKind kind,  TrackSourceType? sourceFilter,  int minPlayCount,  int limit)  $default,) {final _that = this;
switch (_that) {
case _SmartPlaylistRule():
return $default(_that.kind,_that.sourceFilter,_that.minPlayCount,_that.limit);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SmartPlaylistKind kind,  TrackSourceType? sourceFilter,  int minPlayCount,  int limit)?  $default,) {final _that = this;
switch (_that) {
case _SmartPlaylistRule() when $default != null:
return $default(_that.kind,_that.sourceFilter,_that.minPlayCount,_that.limit);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SmartPlaylistRule implements SmartPlaylistRule {
  const _SmartPlaylistRule({required this.kind, this.sourceFilter, this.minPlayCount = 0, this.limit = 50});
  factory _SmartPlaylistRule.fromJson(Map<String, dynamic> json) => _$SmartPlaylistRuleFromJson(json);

@override final  SmartPlaylistKind kind;
@override final  TrackSourceType? sourceFilter;
@override@JsonKey() final  int minPlayCount;
@override@JsonKey() final  int limit;

/// Create a copy of SmartPlaylistRule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SmartPlaylistRuleCopyWith<_SmartPlaylistRule> get copyWith => __$SmartPlaylistRuleCopyWithImpl<_SmartPlaylistRule>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SmartPlaylistRuleToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SmartPlaylistRule&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.sourceFilter, sourceFilter) || other.sourceFilter == sourceFilter)&&(identical(other.minPlayCount, minPlayCount) || other.minPlayCount == minPlayCount)&&(identical(other.limit, limit) || other.limit == limit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,kind,sourceFilter,minPlayCount,limit);

@override
String toString() {
  return 'SmartPlaylistRule(kind: $kind, sourceFilter: $sourceFilter, minPlayCount: $minPlayCount, limit: $limit)';
}


}

/// @nodoc
abstract mixin class _$SmartPlaylistRuleCopyWith<$Res> implements $SmartPlaylistRuleCopyWith<$Res> {
  factory _$SmartPlaylistRuleCopyWith(_SmartPlaylistRule value, $Res Function(_SmartPlaylistRule) _then) = __$SmartPlaylistRuleCopyWithImpl;
@override @useResult
$Res call({
 SmartPlaylistKind kind, TrackSourceType? sourceFilter, int minPlayCount, int limit
});




}
/// @nodoc
class __$SmartPlaylistRuleCopyWithImpl<$Res>
    implements _$SmartPlaylistRuleCopyWith<$Res> {
  __$SmartPlaylistRuleCopyWithImpl(this._self, this._then);

  final _SmartPlaylistRule _self;
  final $Res Function(_SmartPlaylistRule) _then;

/// Create a copy of SmartPlaylistRule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? sourceFilter = freezed,Object? minPlayCount = null,Object? limit = null,}) {
  return _then(_SmartPlaylistRule(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SmartPlaylistKind,sourceFilter: freezed == sourceFilter ? _self.sourceFilter : sourceFilter // ignore: cast_nullable_to_non_nullable
as TrackSourceType?,minPlayCount: null == minPlayCount ? _self.minPlayCount : minPlayCount // ignore: cast_nullable_to_non_nullable
as int,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$PlaylistSummary {

 String get id; String get name; String? get description; String? get artworkPath; bool get isSmart; SmartPlaylistRule? get smartRule; bool get isFavorite; bool get isPinned; String? get collectionTag; int get trackCount; int get totalDurationMs; int get createdAtMs; int get updatedAtMs;
/// Create a copy of PlaylistSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlaylistSummaryCopyWith<PlaylistSummary> get copyWith => _$PlaylistSummaryCopyWithImpl<PlaylistSummary>(this as PlaylistSummary, _$identity);

  /// Serializes this PlaylistSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlaylistSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.artworkPath, artworkPath) || other.artworkPath == artworkPath)&&(identical(other.isSmart, isSmart) || other.isSmart == isSmart)&&(identical(other.smartRule, smartRule) || other.smartRule == smartRule)&&(identical(other.isFavorite, isFavorite) || other.isFavorite == isFavorite)&&(identical(other.isPinned, isPinned) || other.isPinned == isPinned)&&(identical(other.collectionTag, collectionTag) || other.collectionTag == collectionTag)&&(identical(other.trackCount, trackCount) || other.trackCount == trackCount)&&(identical(other.totalDurationMs, totalDurationMs) || other.totalDurationMs == totalDurationMs)&&(identical(other.createdAtMs, createdAtMs) || other.createdAtMs == createdAtMs)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,description,artworkPath,isSmart,smartRule,isFavorite,isPinned,collectionTag,trackCount,totalDurationMs,createdAtMs,updatedAtMs);

@override
String toString() {
  return 'PlaylistSummary(id: $id, name: $name, description: $description, artworkPath: $artworkPath, isSmart: $isSmart, smartRule: $smartRule, isFavorite: $isFavorite, isPinned: $isPinned, collectionTag: $collectionTag, trackCount: $trackCount, totalDurationMs: $totalDurationMs, createdAtMs: $createdAtMs, updatedAtMs: $updatedAtMs)';
}


}

/// @nodoc
abstract mixin class $PlaylistSummaryCopyWith<$Res>  {
  factory $PlaylistSummaryCopyWith(PlaylistSummary value, $Res Function(PlaylistSummary) _then) = _$PlaylistSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? description, String? artworkPath, bool isSmart, SmartPlaylistRule? smartRule, bool isFavorite, bool isPinned, String? collectionTag, int trackCount, int totalDurationMs, int createdAtMs, int updatedAtMs
});


$SmartPlaylistRuleCopyWith<$Res>? get smartRule;

}
/// @nodoc
class _$PlaylistSummaryCopyWithImpl<$Res>
    implements $PlaylistSummaryCopyWith<$Res> {
  _$PlaylistSummaryCopyWithImpl(this._self, this._then);

  final PlaylistSummary _self;
  final $Res Function(PlaylistSummary) _then;

/// Create a copy of PlaylistSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? artworkPath = freezed,Object? isSmart = null,Object? smartRule = freezed,Object? isFavorite = null,Object? isPinned = null,Object? collectionTag = freezed,Object? trackCount = null,Object? totalDurationMs = null,Object? createdAtMs = null,Object? updatedAtMs = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,artworkPath: freezed == artworkPath ? _self.artworkPath : artworkPath // ignore: cast_nullable_to_non_nullable
as String?,isSmart: null == isSmart ? _self.isSmart : isSmart // ignore: cast_nullable_to_non_nullable
as bool,smartRule: freezed == smartRule ? _self.smartRule : smartRule // ignore: cast_nullable_to_non_nullable
as SmartPlaylistRule?,isFavorite: null == isFavorite ? _self.isFavorite : isFavorite // ignore: cast_nullable_to_non_nullable
as bool,isPinned: null == isPinned ? _self.isPinned : isPinned // ignore: cast_nullable_to_non_nullable
as bool,collectionTag: freezed == collectionTag ? _self.collectionTag : collectionTag // ignore: cast_nullable_to_non_nullable
as String?,trackCount: null == trackCount ? _self.trackCount : trackCount // ignore: cast_nullable_to_non_nullable
as int,totalDurationMs: null == totalDurationMs ? _self.totalDurationMs : totalDurationMs // ignore: cast_nullable_to_non_nullable
as int,createdAtMs: null == createdAtMs ? _self.createdAtMs : createdAtMs // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of PlaylistSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SmartPlaylistRuleCopyWith<$Res>? get smartRule {
    if (_self.smartRule == null) {
    return null;
  }

  return $SmartPlaylistRuleCopyWith<$Res>(_self.smartRule!, (value) {
    return _then(_self.copyWith(smartRule: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlaylistSummary].
extension PlaylistSummaryPatterns on PlaylistSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlaylistSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlaylistSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlaylistSummary value)  $default,){
final _that = this;
switch (_that) {
case _PlaylistSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlaylistSummary value)?  $default,){
final _that = this;
switch (_that) {
case _PlaylistSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  String? artworkPath,  bool isSmart,  SmartPlaylistRule? smartRule,  bool isFavorite,  bool isPinned,  String? collectionTag,  int trackCount,  int totalDurationMs,  int createdAtMs,  int updatedAtMs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlaylistSummary() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.artworkPath,_that.isSmart,_that.smartRule,_that.isFavorite,_that.isPinned,_that.collectionTag,_that.trackCount,_that.totalDurationMs,_that.createdAtMs,_that.updatedAtMs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? description,  String? artworkPath,  bool isSmart,  SmartPlaylistRule? smartRule,  bool isFavorite,  bool isPinned,  String? collectionTag,  int trackCount,  int totalDurationMs,  int createdAtMs,  int updatedAtMs)  $default,) {final _that = this;
switch (_that) {
case _PlaylistSummary():
return $default(_that.id,_that.name,_that.description,_that.artworkPath,_that.isSmart,_that.smartRule,_that.isFavorite,_that.isPinned,_that.collectionTag,_that.trackCount,_that.totalDurationMs,_that.createdAtMs,_that.updatedAtMs);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? description,  String? artworkPath,  bool isSmart,  SmartPlaylistRule? smartRule,  bool isFavorite,  bool isPinned,  String? collectionTag,  int trackCount,  int totalDurationMs,  int createdAtMs,  int updatedAtMs)?  $default,) {final _that = this;
switch (_that) {
case _PlaylistSummary() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.artworkPath,_that.isSmart,_that.smartRule,_that.isFavorite,_that.isPinned,_that.collectionTag,_that.trackCount,_that.totalDurationMs,_that.createdAtMs,_that.updatedAtMs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlaylistSummary implements PlaylistSummary {
  const _PlaylistSummary({required this.id, required this.name, this.description, this.artworkPath, this.isSmart = false, this.smartRule, this.isFavorite = false, this.isPinned = false, this.collectionTag, this.trackCount = 0, this.totalDurationMs = 0, required this.createdAtMs, required this.updatedAtMs});
  factory _PlaylistSummary.fromJson(Map<String, dynamic> json) => _$PlaylistSummaryFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? description;
@override final  String? artworkPath;
@override@JsonKey() final  bool isSmart;
@override final  SmartPlaylistRule? smartRule;
@override@JsonKey() final  bool isFavorite;
@override@JsonKey() final  bool isPinned;
@override final  String? collectionTag;
@override@JsonKey() final  int trackCount;
@override@JsonKey() final  int totalDurationMs;
@override final  int createdAtMs;
@override final  int updatedAtMs;

/// Create a copy of PlaylistSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlaylistSummaryCopyWith<_PlaylistSummary> get copyWith => __$PlaylistSummaryCopyWithImpl<_PlaylistSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlaylistSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlaylistSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.artworkPath, artworkPath) || other.artworkPath == artworkPath)&&(identical(other.isSmart, isSmart) || other.isSmart == isSmart)&&(identical(other.smartRule, smartRule) || other.smartRule == smartRule)&&(identical(other.isFavorite, isFavorite) || other.isFavorite == isFavorite)&&(identical(other.isPinned, isPinned) || other.isPinned == isPinned)&&(identical(other.collectionTag, collectionTag) || other.collectionTag == collectionTag)&&(identical(other.trackCount, trackCount) || other.trackCount == trackCount)&&(identical(other.totalDurationMs, totalDurationMs) || other.totalDurationMs == totalDurationMs)&&(identical(other.createdAtMs, createdAtMs) || other.createdAtMs == createdAtMs)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,description,artworkPath,isSmart,smartRule,isFavorite,isPinned,collectionTag,trackCount,totalDurationMs,createdAtMs,updatedAtMs);

@override
String toString() {
  return 'PlaylistSummary(id: $id, name: $name, description: $description, artworkPath: $artworkPath, isSmart: $isSmart, smartRule: $smartRule, isFavorite: $isFavorite, isPinned: $isPinned, collectionTag: $collectionTag, trackCount: $trackCount, totalDurationMs: $totalDurationMs, createdAtMs: $createdAtMs, updatedAtMs: $updatedAtMs)';
}


}

/// @nodoc
abstract mixin class _$PlaylistSummaryCopyWith<$Res> implements $PlaylistSummaryCopyWith<$Res> {
  factory _$PlaylistSummaryCopyWith(_PlaylistSummary value, $Res Function(_PlaylistSummary) _then) = __$PlaylistSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? description, String? artworkPath, bool isSmart, SmartPlaylistRule? smartRule, bool isFavorite, bool isPinned, String? collectionTag, int trackCount, int totalDurationMs, int createdAtMs, int updatedAtMs
});


@override $SmartPlaylistRuleCopyWith<$Res>? get smartRule;

}
/// @nodoc
class __$PlaylistSummaryCopyWithImpl<$Res>
    implements _$PlaylistSummaryCopyWith<$Res> {
  __$PlaylistSummaryCopyWithImpl(this._self, this._then);

  final _PlaylistSummary _self;
  final $Res Function(_PlaylistSummary) _then;

/// Create a copy of PlaylistSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? artworkPath = freezed,Object? isSmart = null,Object? smartRule = freezed,Object? isFavorite = null,Object? isPinned = null,Object? collectionTag = freezed,Object? trackCount = null,Object? totalDurationMs = null,Object? createdAtMs = null,Object? updatedAtMs = null,}) {
  return _then(_PlaylistSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,artworkPath: freezed == artworkPath ? _self.artworkPath : artworkPath // ignore: cast_nullable_to_non_nullable
as String?,isSmart: null == isSmart ? _self.isSmart : isSmart // ignore: cast_nullable_to_non_nullable
as bool,smartRule: freezed == smartRule ? _self.smartRule : smartRule // ignore: cast_nullable_to_non_nullable
as SmartPlaylistRule?,isFavorite: null == isFavorite ? _self.isFavorite : isFavorite // ignore: cast_nullable_to_non_nullable
as bool,isPinned: null == isPinned ? _self.isPinned : isPinned // ignore: cast_nullable_to_non_nullable
as bool,collectionTag: freezed == collectionTag ? _self.collectionTag : collectionTag // ignore: cast_nullable_to_non_nullable
as String?,trackCount: null == trackCount ? _self.trackCount : trackCount // ignore: cast_nullable_to_non_nullable
as int,totalDurationMs: null == totalDurationMs ? _self.totalDurationMs : totalDurationMs // ignore: cast_nullable_to_non_nullable
as int,createdAtMs: null == createdAtMs ? _self.createdAtMs : createdAtMs // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of PlaylistSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SmartPlaylistRuleCopyWith<$Res>? get smartRule {
    if (_self.smartRule == null) {
    return null;
  }

  return $SmartPlaylistRuleCopyWith<$Res>(_self.smartRule!, (value) {
    return _then(_self.copyWith(smartRule: value));
  });
}
}

// dart format on
