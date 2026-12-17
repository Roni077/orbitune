// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'download_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DownloadTaskRecord {

 String get id; String get trackId; String get title; String get artist; String? get album; String? get artworkUrl; String get sourceUrl; String get localPath; DownloadStatus get status; int get bytesReceived; int get totalBytes; String? get sha256; String? get errorMessage; int get createdAtMs; int get updatedAtMs;
/// Create a copy of DownloadTaskRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DownloadTaskRecordCopyWith<DownloadTaskRecord> get copyWith => _$DownloadTaskRecordCopyWithImpl<DownloadTaskRecord>(this as DownloadTaskRecord, _$identity);

  /// Serializes this DownloadTaskRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DownloadTaskRecord&&(identical(other.id, id) || other.id == id)&&(identical(other.trackId, trackId) || other.trackId == trackId)&&(identical(other.title, title) || other.title == title)&&(identical(other.artist, artist) || other.artist == artist)&&(identical(other.album, album) || other.album == album)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.sourceUrl, sourceUrl) || other.sourceUrl == sourceUrl)&&(identical(other.localPath, localPath) || other.localPath == localPath)&&(identical(other.status, status) || other.status == status)&&(identical(other.bytesReceived, bytesReceived) || other.bytesReceived == bytesReceived)&&(identical(other.totalBytes, totalBytes) || other.totalBytes == totalBytes)&&(identical(other.sha256, sha256) || other.sha256 == sha256)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.createdAtMs, createdAtMs) || other.createdAtMs == createdAtMs)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,trackId,title,artist,album,artworkUrl,sourceUrl,localPath,status,bytesReceived,totalBytes,sha256,errorMessage,createdAtMs,updatedAtMs);

@override
String toString() {
  return 'DownloadTaskRecord(id: $id, trackId: $trackId, title: $title, artist: $artist, album: $album, artworkUrl: $artworkUrl, sourceUrl: $sourceUrl, localPath: $localPath, status: $status, bytesReceived: $bytesReceived, totalBytes: $totalBytes, sha256: $sha256, errorMessage: $errorMessage, createdAtMs: $createdAtMs, updatedAtMs: $updatedAtMs)';
}


}

/// @nodoc
abstract mixin class $DownloadTaskRecordCopyWith<$Res>  {
  factory $DownloadTaskRecordCopyWith(DownloadTaskRecord value, $Res Function(DownloadTaskRecord) _then) = _$DownloadTaskRecordCopyWithImpl;
@useResult
$Res call({
 String id, String trackId, String title, String artist, String? album, String? artworkUrl, String sourceUrl, String localPath, DownloadStatus status, int bytesReceived, int totalBytes, String? sha256, String? errorMessage, int createdAtMs, int updatedAtMs
});




}
/// @nodoc
class _$DownloadTaskRecordCopyWithImpl<$Res>
    implements $DownloadTaskRecordCopyWith<$Res> {
  _$DownloadTaskRecordCopyWithImpl(this._self, this._then);

  final DownloadTaskRecord _self;
  final $Res Function(DownloadTaskRecord) _then;

/// Create a copy of DownloadTaskRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? trackId = null,Object? title = null,Object? artist = null,Object? album = freezed,Object? artworkUrl = freezed,Object? sourceUrl = null,Object? localPath = null,Object? status = null,Object? bytesReceived = null,Object? totalBytes = null,Object? sha256 = freezed,Object? errorMessage = freezed,Object? createdAtMs = null,Object? updatedAtMs = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,trackId: null == trackId ? _self.trackId : trackId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,artist: null == artist ? _self.artist : artist // ignore: cast_nullable_to_non_nullable
as String,album: freezed == album ? _self.album : album // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,sourceUrl: null == sourceUrl ? _self.sourceUrl : sourceUrl // ignore: cast_nullable_to_non_nullable
as String,localPath: null == localPath ? _self.localPath : localPath // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DownloadStatus,bytesReceived: null == bytesReceived ? _self.bytesReceived : bytesReceived // ignore: cast_nullable_to_non_nullable
as int,totalBytes: null == totalBytes ? _self.totalBytes : totalBytes // ignore: cast_nullable_to_non_nullable
as int,sha256: freezed == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String?,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,createdAtMs: null == createdAtMs ? _self.createdAtMs : createdAtMs // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DownloadTaskRecord].
extension DownloadTaskRecordPatterns on DownloadTaskRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DownloadTaskRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DownloadTaskRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DownloadTaskRecord value)  $default,){
final _that = this;
switch (_that) {
case _DownloadTaskRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DownloadTaskRecord value)?  $default,){
final _that = this;
switch (_that) {
case _DownloadTaskRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String trackId,  String title,  String artist,  String? album,  String? artworkUrl,  String sourceUrl,  String localPath,  DownloadStatus status,  int bytesReceived,  int totalBytes,  String? sha256,  String? errorMessage,  int createdAtMs,  int updatedAtMs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DownloadTaskRecord() when $default != null:
return $default(_that.id,_that.trackId,_that.title,_that.artist,_that.album,_that.artworkUrl,_that.sourceUrl,_that.localPath,_that.status,_that.bytesReceived,_that.totalBytes,_that.sha256,_that.errorMessage,_that.createdAtMs,_that.updatedAtMs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String trackId,  String title,  String artist,  String? album,  String? artworkUrl,  String sourceUrl,  String localPath,  DownloadStatus status,  int bytesReceived,  int totalBytes,  String? sha256,  String? errorMessage,  int createdAtMs,  int updatedAtMs)  $default,) {final _that = this;
switch (_that) {
case _DownloadTaskRecord():
return $default(_that.id,_that.trackId,_that.title,_that.artist,_that.album,_that.artworkUrl,_that.sourceUrl,_that.localPath,_that.status,_that.bytesReceived,_that.totalBytes,_that.sha256,_that.errorMessage,_that.createdAtMs,_that.updatedAtMs);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String trackId,  String title,  String artist,  String? album,  String? artworkUrl,  String sourceUrl,  String localPath,  DownloadStatus status,  int bytesReceived,  int totalBytes,  String? sha256,  String? errorMessage,  int createdAtMs,  int updatedAtMs)?  $default,) {final _that = this;
switch (_that) {
case _DownloadTaskRecord() when $default != null:
return $default(_that.id,_that.trackId,_that.title,_that.artist,_that.album,_that.artworkUrl,_that.sourceUrl,_that.localPath,_that.status,_that.bytesReceived,_that.totalBytes,_that.sha256,_that.errorMessage,_that.createdAtMs,_that.updatedAtMs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DownloadTaskRecord extends DownloadTaskRecord {
  const _DownloadTaskRecord({required this.id, required this.trackId, required this.title, required this.artist, this.album, this.artworkUrl, required this.sourceUrl, required this.localPath, required this.status, this.bytesReceived = 0, this.totalBytes = 0, this.sha256, this.errorMessage, required this.createdAtMs, required this.updatedAtMs}): super._();
  factory _DownloadTaskRecord.fromJson(Map<String, dynamic> json) => _$DownloadTaskRecordFromJson(json);

@override final  String id;
@override final  String trackId;
@override final  String title;
@override final  String artist;
@override final  String? album;
@override final  String? artworkUrl;
@override final  String sourceUrl;
@override final  String localPath;
@override final  DownloadStatus status;
@override@JsonKey() final  int bytesReceived;
@override@JsonKey() final  int totalBytes;
@override final  String? sha256;
@override final  String? errorMessage;
@override final  int createdAtMs;
@override final  int updatedAtMs;

/// Create a copy of DownloadTaskRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DownloadTaskRecordCopyWith<_DownloadTaskRecord> get copyWith => __$DownloadTaskRecordCopyWithImpl<_DownloadTaskRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DownloadTaskRecordToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DownloadTaskRecord&&(identical(other.id, id) || other.id == id)&&(identical(other.trackId, trackId) || other.trackId == trackId)&&(identical(other.title, title) || other.title == title)&&(identical(other.artist, artist) || other.artist == artist)&&(identical(other.album, album) || other.album == album)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.sourceUrl, sourceUrl) || other.sourceUrl == sourceUrl)&&(identical(other.localPath, localPath) || other.localPath == localPath)&&(identical(other.status, status) || other.status == status)&&(identical(other.bytesReceived, bytesReceived) || other.bytesReceived == bytesReceived)&&(identical(other.totalBytes, totalBytes) || other.totalBytes == totalBytes)&&(identical(other.sha256, sha256) || other.sha256 == sha256)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.createdAtMs, createdAtMs) || other.createdAtMs == createdAtMs)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,trackId,title,artist,album,artworkUrl,sourceUrl,localPath,status,bytesReceived,totalBytes,sha256,errorMessage,createdAtMs,updatedAtMs);

@override
String toString() {
  return 'DownloadTaskRecord(id: $id, trackId: $trackId, title: $title, artist: $artist, album: $album, artworkUrl: $artworkUrl, sourceUrl: $sourceUrl, localPath: $localPath, status: $status, bytesReceived: $bytesReceived, totalBytes: $totalBytes, sha256: $sha256, errorMessage: $errorMessage, createdAtMs: $createdAtMs, updatedAtMs: $updatedAtMs)';
}


}

/// @nodoc
abstract mixin class _$DownloadTaskRecordCopyWith<$Res> implements $DownloadTaskRecordCopyWith<$Res> {
  factory _$DownloadTaskRecordCopyWith(_DownloadTaskRecord value, $Res Function(_DownloadTaskRecord) _then) = __$DownloadTaskRecordCopyWithImpl;
@override @useResult
$Res call({
 String id, String trackId, String title, String artist, String? album, String? artworkUrl, String sourceUrl, String localPath, DownloadStatus status, int bytesReceived, int totalBytes, String? sha256, String? errorMessage, int createdAtMs, int updatedAtMs
});




}
/// @nodoc
class __$DownloadTaskRecordCopyWithImpl<$Res>
    implements _$DownloadTaskRecordCopyWith<$Res> {
  __$DownloadTaskRecordCopyWithImpl(this._self, this._then);

  final _DownloadTaskRecord _self;
  final $Res Function(_DownloadTaskRecord) _then;

/// Create a copy of DownloadTaskRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? trackId = null,Object? title = null,Object? artist = null,Object? album = freezed,Object? artworkUrl = freezed,Object? sourceUrl = null,Object? localPath = null,Object? status = null,Object? bytesReceived = null,Object? totalBytes = null,Object? sha256 = freezed,Object? errorMessage = freezed,Object? createdAtMs = null,Object? updatedAtMs = null,}) {
  return _then(_DownloadTaskRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,trackId: null == trackId ? _self.trackId : trackId // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,artist: null == artist ? _self.artist : artist // ignore: cast_nullable_to_non_nullable
as String,album: freezed == album ? _self.album : album // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,sourceUrl: null == sourceUrl ? _self.sourceUrl : sourceUrl // ignore: cast_nullable_to_non_nullable
as String,localPath: null == localPath ? _self.localPath : localPath // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DownloadStatus,bytesReceived: null == bytesReceived ? _self.bytesReceived : bytesReceived // ignore: cast_nullable_to_non_nullable
as int,totalBytes: null == totalBytes ? _self.totalBytes : totalBytes // ignore: cast_nullable_to_non_nullable
as int,sha256: freezed == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String?,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,createdAtMs: null == createdAtMs ? _self.createdAtMs : createdAtMs // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
