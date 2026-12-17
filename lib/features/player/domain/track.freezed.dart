// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'track.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Track {

 String get id; TrackSourceType get sourceType; String? get externalId; String get title; String get artist; String? get album; String? get albumId; String? get artistId; int get durationMs; String? get artworkUrl; String? get localPath; int? get fileSizeBytes; AudioCodec get codec; int? get bitrateKbps; double? get replayGainDb; bool get isDownloadable; int get playCount; int? get lastPlayedAtMs; int get createdAtMs; int get updatedAtMs; String? get streamUri; Map<String, String>? get headers; bool get isLiveStream;
/// Create a copy of Track
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TrackCopyWith<Track> get copyWith => _$TrackCopyWithImpl<Track>(this as Track, _$identity);

  /// Serializes this Track to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Track&&(identical(other.id, id) || other.id == id)&&(identical(other.sourceType, sourceType) || other.sourceType == sourceType)&&(identical(other.externalId, externalId) || other.externalId == externalId)&&(identical(other.title, title) || other.title == title)&&(identical(other.artist, artist) || other.artist == artist)&&(identical(other.album, album) || other.album == album)&&(identical(other.albumId, albumId) || other.albumId == albumId)&&(identical(other.artistId, artistId) || other.artistId == artistId)&&(identical(other.durationMs, durationMs) || other.durationMs == durationMs)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.localPath, localPath) || other.localPath == localPath)&&(identical(other.fileSizeBytes, fileSizeBytes) || other.fileSizeBytes == fileSizeBytes)&&(identical(other.codec, codec) || other.codec == codec)&&(identical(other.bitrateKbps, bitrateKbps) || other.bitrateKbps == bitrateKbps)&&(identical(other.replayGainDb, replayGainDb) || other.replayGainDb == replayGainDb)&&(identical(other.isDownloadable, isDownloadable) || other.isDownloadable == isDownloadable)&&(identical(other.playCount, playCount) || other.playCount == playCount)&&(identical(other.lastPlayedAtMs, lastPlayedAtMs) || other.lastPlayedAtMs == lastPlayedAtMs)&&(identical(other.createdAtMs, createdAtMs) || other.createdAtMs == createdAtMs)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs)&&(identical(other.streamUri, streamUri) || other.streamUri == streamUri)&&const DeepCollectionEquality().equals(other.headers, headers)&&(identical(other.isLiveStream, isLiveStream) || other.isLiveStream == isLiveStream));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,sourceType,externalId,title,artist,album,albumId,artistId,durationMs,artworkUrl,localPath,fileSizeBytes,codec,bitrateKbps,replayGainDb,isDownloadable,playCount,lastPlayedAtMs,createdAtMs,updatedAtMs,streamUri,const DeepCollectionEquality().hash(headers),isLiveStream]);

@override
String toString() {
  return 'Track(id: $id, sourceType: $sourceType, externalId: $externalId, title: $title, artist: $artist, album: $album, albumId: $albumId, artistId: $artistId, durationMs: $durationMs, artworkUrl: $artworkUrl, localPath: $localPath, fileSizeBytes: $fileSizeBytes, codec: $codec, bitrateKbps: $bitrateKbps, replayGainDb: $replayGainDb, isDownloadable: $isDownloadable, playCount: $playCount, lastPlayedAtMs: $lastPlayedAtMs, createdAtMs: $createdAtMs, updatedAtMs: $updatedAtMs, streamUri: $streamUri, headers: $headers, isLiveStream: $isLiveStream)';
}


}

/// @nodoc
abstract mixin class $TrackCopyWith<$Res>  {
  factory $TrackCopyWith(Track value, $Res Function(Track) _then) = _$TrackCopyWithImpl;
@useResult
$Res call({
 String id, TrackSourceType sourceType, String? externalId, String title, String artist, String? album, String? albumId, String? artistId, int durationMs, String? artworkUrl, String? localPath, int? fileSizeBytes, AudioCodec codec, int? bitrateKbps, double? replayGainDb, bool isDownloadable, int playCount, int? lastPlayedAtMs, int createdAtMs, int updatedAtMs, String? streamUri, Map<String, String>? headers, bool isLiveStream
});




}
/// @nodoc
class _$TrackCopyWithImpl<$Res>
    implements $TrackCopyWith<$Res> {
  _$TrackCopyWithImpl(this._self, this._then);

  final Track _self;
  final $Res Function(Track) _then;

/// Create a copy of Track
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? sourceType = null,Object? externalId = freezed,Object? title = null,Object? artist = null,Object? album = freezed,Object? albumId = freezed,Object? artistId = freezed,Object? durationMs = null,Object? artworkUrl = freezed,Object? localPath = freezed,Object? fileSizeBytes = freezed,Object? codec = null,Object? bitrateKbps = freezed,Object? replayGainDb = freezed,Object? isDownloadable = null,Object? playCount = null,Object? lastPlayedAtMs = freezed,Object? createdAtMs = null,Object? updatedAtMs = null,Object? streamUri = freezed,Object? headers = freezed,Object? isLiveStream = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,sourceType: null == sourceType ? _self.sourceType : sourceType // ignore: cast_nullable_to_non_nullable
as TrackSourceType,externalId: freezed == externalId ? _self.externalId : externalId // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,artist: null == artist ? _self.artist : artist // ignore: cast_nullable_to_non_nullable
as String,album: freezed == album ? _self.album : album // ignore: cast_nullable_to_non_nullable
as String?,albumId: freezed == albumId ? _self.albumId : albumId // ignore: cast_nullable_to_non_nullable
as String?,artistId: freezed == artistId ? _self.artistId : artistId // ignore: cast_nullable_to_non_nullable
as String?,durationMs: null == durationMs ? _self.durationMs : durationMs // ignore: cast_nullable_to_non_nullable
as int,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,localPath: freezed == localPath ? _self.localPath : localPath // ignore: cast_nullable_to_non_nullable
as String?,fileSizeBytes: freezed == fileSizeBytes ? _self.fileSizeBytes : fileSizeBytes // ignore: cast_nullable_to_non_nullable
as int?,codec: null == codec ? _self.codec : codec // ignore: cast_nullable_to_non_nullable
as AudioCodec,bitrateKbps: freezed == bitrateKbps ? _self.bitrateKbps : bitrateKbps // ignore: cast_nullable_to_non_nullable
as int?,replayGainDb: freezed == replayGainDb ? _self.replayGainDb : replayGainDb // ignore: cast_nullable_to_non_nullable
as double?,isDownloadable: null == isDownloadable ? _self.isDownloadable : isDownloadable // ignore: cast_nullable_to_non_nullable
as bool,playCount: null == playCount ? _self.playCount : playCount // ignore: cast_nullable_to_non_nullable
as int,lastPlayedAtMs: freezed == lastPlayedAtMs ? _self.lastPlayedAtMs : lastPlayedAtMs // ignore: cast_nullable_to_non_nullable
as int?,createdAtMs: null == createdAtMs ? _self.createdAtMs : createdAtMs // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,streamUri: freezed == streamUri ? _self.streamUri : streamUri // ignore: cast_nullable_to_non_nullable
as String?,headers: freezed == headers ? _self.headers : headers // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,isLiveStream: null == isLiveStream ? _self.isLiveStream : isLiveStream // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Track].
extension TrackPatterns on Track {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Track value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Track() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Track value)  $default,){
final _that = this;
switch (_that) {
case _Track():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Track value)?  $default,){
final _that = this;
switch (_that) {
case _Track() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  TrackSourceType sourceType,  String? externalId,  String title,  String artist,  String? album,  String? albumId,  String? artistId,  int durationMs,  String? artworkUrl,  String? localPath,  int? fileSizeBytes,  AudioCodec codec,  int? bitrateKbps,  double? replayGainDb,  bool isDownloadable,  int playCount,  int? lastPlayedAtMs,  int createdAtMs,  int updatedAtMs,  String? streamUri,  Map<String, String>? headers,  bool isLiveStream)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Track() when $default != null:
return $default(_that.id,_that.sourceType,_that.externalId,_that.title,_that.artist,_that.album,_that.albumId,_that.artistId,_that.durationMs,_that.artworkUrl,_that.localPath,_that.fileSizeBytes,_that.codec,_that.bitrateKbps,_that.replayGainDb,_that.isDownloadable,_that.playCount,_that.lastPlayedAtMs,_that.createdAtMs,_that.updatedAtMs,_that.streamUri,_that.headers,_that.isLiveStream);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  TrackSourceType sourceType,  String? externalId,  String title,  String artist,  String? album,  String? albumId,  String? artistId,  int durationMs,  String? artworkUrl,  String? localPath,  int? fileSizeBytes,  AudioCodec codec,  int? bitrateKbps,  double? replayGainDb,  bool isDownloadable,  int playCount,  int? lastPlayedAtMs,  int createdAtMs,  int updatedAtMs,  String? streamUri,  Map<String, String>? headers,  bool isLiveStream)  $default,) {final _that = this;
switch (_that) {
case _Track():
return $default(_that.id,_that.sourceType,_that.externalId,_that.title,_that.artist,_that.album,_that.albumId,_that.artistId,_that.durationMs,_that.artworkUrl,_that.localPath,_that.fileSizeBytes,_that.codec,_that.bitrateKbps,_that.replayGainDb,_that.isDownloadable,_that.playCount,_that.lastPlayedAtMs,_that.createdAtMs,_that.updatedAtMs,_that.streamUri,_that.headers,_that.isLiveStream);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  TrackSourceType sourceType,  String? externalId,  String title,  String artist,  String? album,  String? albumId,  String? artistId,  int durationMs,  String? artworkUrl,  String? localPath,  int? fileSizeBytes,  AudioCodec codec,  int? bitrateKbps,  double? replayGainDb,  bool isDownloadable,  int playCount,  int? lastPlayedAtMs,  int createdAtMs,  int updatedAtMs,  String? streamUri,  Map<String, String>? headers,  bool isLiveStream)?  $default,) {final _that = this;
switch (_that) {
case _Track() when $default != null:
return $default(_that.id,_that.sourceType,_that.externalId,_that.title,_that.artist,_that.album,_that.albumId,_that.artistId,_that.durationMs,_that.artworkUrl,_that.localPath,_that.fileSizeBytes,_that.codec,_that.bitrateKbps,_that.replayGainDb,_that.isDownloadable,_that.playCount,_that.lastPlayedAtMs,_that.createdAtMs,_that.updatedAtMs,_that.streamUri,_that.headers,_that.isLiveStream);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Track extends Track {
  const _Track({required this.id, required this.sourceType, this.externalId, required this.title, required this.artist, this.album, this.albumId, this.artistId, this.durationMs = 0, this.artworkUrl, this.localPath, this.fileSizeBytes, this.codec = AudioCodec.unknown, this.bitrateKbps, this.replayGainDb, this.isDownloadable = false, this.playCount = 0, this.lastPlayedAtMs, this.createdAtMs = 0, this.updatedAtMs = 0, this.streamUri, final  Map<String, String>? headers, this.isLiveStream = false}): _headers = headers,super._();
  factory _Track.fromJson(Map<String, dynamic> json) => _$TrackFromJson(json);

@override final  String id;
@override final  TrackSourceType sourceType;
@override final  String? externalId;
@override final  String title;
@override final  String artist;
@override final  String? album;
@override final  String? albumId;
@override final  String? artistId;
@override@JsonKey() final  int durationMs;
@override final  String? artworkUrl;
@override final  String? localPath;
@override final  int? fileSizeBytes;
@override@JsonKey() final  AudioCodec codec;
@override final  int? bitrateKbps;
@override final  double? replayGainDb;
@override@JsonKey() final  bool isDownloadable;
@override@JsonKey() final  int playCount;
@override final  int? lastPlayedAtMs;
@override@JsonKey() final  int createdAtMs;
@override@JsonKey() final  int updatedAtMs;
@override final  String? streamUri;
 final  Map<String, String>? _headers;
@override Map<String, String>? get headers {
  final value = _headers;
  if (value == null) return null;
  if (_headers is EqualUnmodifiableMapView) return _headers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

@override@JsonKey() final  bool isLiveStream;

/// Create a copy of Track
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TrackCopyWith<_Track> get copyWith => __$TrackCopyWithImpl<_Track>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TrackToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Track&&(identical(other.id, id) || other.id == id)&&(identical(other.sourceType, sourceType) || other.sourceType == sourceType)&&(identical(other.externalId, externalId) || other.externalId == externalId)&&(identical(other.title, title) || other.title == title)&&(identical(other.artist, artist) || other.artist == artist)&&(identical(other.album, album) || other.album == album)&&(identical(other.albumId, albumId) || other.albumId == albumId)&&(identical(other.artistId, artistId) || other.artistId == artistId)&&(identical(other.durationMs, durationMs) || other.durationMs == durationMs)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.localPath, localPath) || other.localPath == localPath)&&(identical(other.fileSizeBytes, fileSizeBytes) || other.fileSizeBytes == fileSizeBytes)&&(identical(other.codec, codec) || other.codec == codec)&&(identical(other.bitrateKbps, bitrateKbps) || other.bitrateKbps == bitrateKbps)&&(identical(other.replayGainDb, replayGainDb) || other.replayGainDb == replayGainDb)&&(identical(other.isDownloadable, isDownloadable) || other.isDownloadable == isDownloadable)&&(identical(other.playCount, playCount) || other.playCount == playCount)&&(identical(other.lastPlayedAtMs, lastPlayedAtMs) || other.lastPlayedAtMs == lastPlayedAtMs)&&(identical(other.createdAtMs, createdAtMs) || other.createdAtMs == createdAtMs)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs)&&(identical(other.streamUri, streamUri) || other.streamUri == streamUri)&&const DeepCollectionEquality().equals(other._headers, _headers)&&(identical(other.isLiveStream, isLiveStream) || other.isLiveStream == isLiveStream));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,id,sourceType,externalId,title,artist,album,albumId,artistId,durationMs,artworkUrl,localPath,fileSizeBytes,codec,bitrateKbps,replayGainDb,isDownloadable,playCount,lastPlayedAtMs,createdAtMs,updatedAtMs,streamUri,const DeepCollectionEquality().hash(_headers),isLiveStream]);

@override
String toString() {
  return 'Track(id: $id, sourceType: $sourceType, externalId: $externalId, title: $title, artist: $artist, album: $album, albumId: $albumId, artistId: $artistId, durationMs: $durationMs, artworkUrl: $artworkUrl, localPath: $localPath, fileSizeBytes: $fileSizeBytes, codec: $codec, bitrateKbps: $bitrateKbps, replayGainDb: $replayGainDb, isDownloadable: $isDownloadable, playCount: $playCount, lastPlayedAtMs: $lastPlayedAtMs, createdAtMs: $createdAtMs, updatedAtMs: $updatedAtMs, streamUri: $streamUri, headers: $headers, isLiveStream: $isLiveStream)';
}


}

/// @nodoc
abstract mixin class _$TrackCopyWith<$Res> implements $TrackCopyWith<$Res> {
  factory _$TrackCopyWith(_Track value, $Res Function(_Track) _then) = __$TrackCopyWithImpl;
@override @useResult
$Res call({
 String id, TrackSourceType sourceType, String? externalId, String title, String artist, String? album, String? albumId, String? artistId, int durationMs, String? artworkUrl, String? localPath, int? fileSizeBytes, AudioCodec codec, int? bitrateKbps, double? replayGainDb, bool isDownloadable, int playCount, int? lastPlayedAtMs, int createdAtMs, int updatedAtMs, String? streamUri, Map<String, String>? headers, bool isLiveStream
});




}
/// @nodoc
class __$TrackCopyWithImpl<$Res>
    implements _$TrackCopyWith<$Res> {
  __$TrackCopyWithImpl(this._self, this._then);

  final _Track _self;
  final $Res Function(_Track) _then;

/// Create a copy of Track
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? sourceType = null,Object? externalId = freezed,Object? title = null,Object? artist = null,Object? album = freezed,Object? albumId = freezed,Object? artistId = freezed,Object? durationMs = null,Object? artworkUrl = freezed,Object? localPath = freezed,Object? fileSizeBytes = freezed,Object? codec = null,Object? bitrateKbps = freezed,Object? replayGainDb = freezed,Object? isDownloadable = null,Object? playCount = null,Object? lastPlayedAtMs = freezed,Object? createdAtMs = null,Object? updatedAtMs = null,Object? streamUri = freezed,Object? headers = freezed,Object? isLiveStream = null,}) {
  return _then(_Track(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,sourceType: null == sourceType ? _self.sourceType : sourceType // ignore: cast_nullable_to_non_nullable
as TrackSourceType,externalId: freezed == externalId ? _self.externalId : externalId // ignore: cast_nullable_to_non_nullable
as String?,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,artist: null == artist ? _self.artist : artist // ignore: cast_nullable_to_non_nullable
as String,album: freezed == album ? _self.album : album // ignore: cast_nullable_to_non_nullable
as String?,albumId: freezed == albumId ? _self.albumId : albumId // ignore: cast_nullable_to_non_nullable
as String?,artistId: freezed == artistId ? _self.artistId : artistId // ignore: cast_nullable_to_non_nullable
as String?,durationMs: null == durationMs ? _self.durationMs : durationMs // ignore: cast_nullable_to_non_nullable
as int,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,localPath: freezed == localPath ? _self.localPath : localPath // ignore: cast_nullable_to_non_nullable
as String?,fileSizeBytes: freezed == fileSizeBytes ? _self.fileSizeBytes : fileSizeBytes // ignore: cast_nullable_to_non_nullable
as int?,codec: null == codec ? _self.codec : codec // ignore: cast_nullable_to_non_nullable
as AudioCodec,bitrateKbps: freezed == bitrateKbps ? _self.bitrateKbps : bitrateKbps // ignore: cast_nullable_to_non_nullable
as int?,replayGainDb: freezed == replayGainDb ? _self.replayGainDb : replayGainDb // ignore: cast_nullable_to_non_nullable
as double?,isDownloadable: null == isDownloadable ? _self.isDownloadable : isDownloadable // ignore: cast_nullable_to_non_nullable
as bool,playCount: null == playCount ? _self.playCount : playCount // ignore: cast_nullable_to_non_nullable
as int,lastPlayedAtMs: freezed == lastPlayedAtMs ? _self.lastPlayedAtMs : lastPlayedAtMs // ignore: cast_nullable_to_non_nullable
as int?,createdAtMs: null == createdAtMs ? _self.createdAtMs : createdAtMs // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,streamUri: freezed == streamUri ? _self.streamUri : streamUri // ignore: cast_nullable_to_non_nullable
as String?,headers: freezed == headers ? _self._headers : headers // ignore: cast_nullable_to_non_nullable
as Map<String, String>?,isLiveStream: null == isLiveStream ? _self.isLiveStream : isLiveStream // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
