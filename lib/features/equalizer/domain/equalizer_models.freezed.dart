// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'equalizer_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AudioEffectsCapabilities {

 bool get supportsDynamicsProcessing; bool get supportsBassBoost; bool get supportsVirtualizer; bool get supportsBalance; List<int> get bandFrequenciesHz;
/// Create a copy of AudioEffectsCapabilities
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AudioEffectsCapabilitiesCopyWith<AudioEffectsCapabilities> get copyWith => _$AudioEffectsCapabilitiesCopyWithImpl<AudioEffectsCapabilities>(this as AudioEffectsCapabilities, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AudioEffectsCapabilities&&(identical(other.supportsDynamicsProcessing, supportsDynamicsProcessing) || other.supportsDynamicsProcessing == supportsDynamicsProcessing)&&(identical(other.supportsBassBoost, supportsBassBoost) || other.supportsBassBoost == supportsBassBoost)&&(identical(other.supportsVirtualizer, supportsVirtualizer) || other.supportsVirtualizer == supportsVirtualizer)&&(identical(other.supportsBalance, supportsBalance) || other.supportsBalance == supportsBalance)&&const DeepCollectionEquality().equals(other.bandFrequenciesHz, bandFrequenciesHz));
}


@override
int get hashCode => Object.hash(runtimeType,supportsDynamicsProcessing,supportsBassBoost,supportsVirtualizer,supportsBalance,const DeepCollectionEquality().hash(bandFrequenciesHz));

@override
String toString() {
  return 'AudioEffectsCapabilities(supportsDynamicsProcessing: $supportsDynamicsProcessing, supportsBassBoost: $supportsBassBoost, supportsVirtualizer: $supportsVirtualizer, supportsBalance: $supportsBalance, bandFrequenciesHz: $bandFrequenciesHz)';
}


}

/// @nodoc
abstract mixin class $AudioEffectsCapabilitiesCopyWith<$Res>  {
  factory $AudioEffectsCapabilitiesCopyWith(AudioEffectsCapabilities value, $Res Function(AudioEffectsCapabilities) _then) = _$AudioEffectsCapabilitiesCopyWithImpl;
@useResult
$Res call({
 bool supportsDynamicsProcessing, bool supportsBassBoost, bool supportsVirtualizer, bool supportsBalance, List<int> bandFrequenciesHz
});




}
/// @nodoc
class _$AudioEffectsCapabilitiesCopyWithImpl<$Res>
    implements $AudioEffectsCapabilitiesCopyWith<$Res> {
  _$AudioEffectsCapabilitiesCopyWithImpl(this._self, this._then);

  final AudioEffectsCapabilities _self;
  final $Res Function(AudioEffectsCapabilities) _then;

/// Create a copy of AudioEffectsCapabilities
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? supportsDynamicsProcessing = null,Object? supportsBassBoost = null,Object? supportsVirtualizer = null,Object? supportsBalance = null,Object? bandFrequenciesHz = null,}) {
  return _then(_self.copyWith(
supportsDynamicsProcessing: null == supportsDynamicsProcessing ? _self.supportsDynamicsProcessing : supportsDynamicsProcessing // ignore: cast_nullable_to_non_nullable
as bool,supportsBassBoost: null == supportsBassBoost ? _self.supportsBassBoost : supportsBassBoost // ignore: cast_nullable_to_non_nullable
as bool,supportsVirtualizer: null == supportsVirtualizer ? _self.supportsVirtualizer : supportsVirtualizer // ignore: cast_nullable_to_non_nullable
as bool,supportsBalance: null == supportsBalance ? _self.supportsBalance : supportsBalance // ignore: cast_nullable_to_non_nullable
as bool,bandFrequenciesHz: null == bandFrequenciesHz ? _self.bandFrequenciesHz : bandFrequenciesHz // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}

}


/// Adds pattern-matching-related methods to [AudioEffectsCapabilities].
extension AudioEffectsCapabilitiesPatterns on AudioEffectsCapabilities {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AudioEffectsCapabilities value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AudioEffectsCapabilities() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AudioEffectsCapabilities value)  $default,){
final _that = this;
switch (_that) {
case _AudioEffectsCapabilities():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AudioEffectsCapabilities value)?  $default,){
final _that = this;
switch (_that) {
case _AudioEffectsCapabilities() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool supportsDynamicsProcessing,  bool supportsBassBoost,  bool supportsVirtualizer,  bool supportsBalance,  List<int> bandFrequenciesHz)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AudioEffectsCapabilities() when $default != null:
return $default(_that.supportsDynamicsProcessing,_that.supportsBassBoost,_that.supportsVirtualizer,_that.supportsBalance,_that.bandFrequenciesHz);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool supportsDynamicsProcessing,  bool supportsBassBoost,  bool supportsVirtualizer,  bool supportsBalance,  List<int> bandFrequenciesHz)  $default,) {final _that = this;
switch (_that) {
case _AudioEffectsCapabilities():
return $default(_that.supportsDynamicsProcessing,_that.supportsBassBoost,_that.supportsVirtualizer,_that.supportsBalance,_that.bandFrequenciesHz);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool supportsDynamicsProcessing,  bool supportsBassBoost,  bool supportsVirtualizer,  bool supportsBalance,  List<int> bandFrequenciesHz)?  $default,) {final _that = this;
switch (_that) {
case _AudioEffectsCapabilities() when $default != null:
return $default(_that.supportsDynamicsProcessing,_that.supportsBassBoost,_that.supportsVirtualizer,_that.supportsBalance,_that.bandFrequenciesHz);case _:
  return null;

}
}

}

/// @nodoc


class _AudioEffectsCapabilities implements AudioEffectsCapabilities {
  const _AudioEffectsCapabilities({this.supportsDynamicsProcessing = false, this.supportsBassBoost = true, this.supportsVirtualizer = true, this.supportsBalance = false, final  List<int> bandFrequenciesHz = AppConstants.eqBandFrequenciesHz}): _bandFrequenciesHz = bandFrequenciesHz;
  

@override@JsonKey() final  bool supportsDynamicsProcessing;
@override@JsonKey() final  bool supportsBassBoost;
@override@JsonKey() final  bool supportsVirtualizer;
@override@JsonKey() final  bool supportsBalance;
 final  List<int> _bandFrequenciesHz;
@override@JsonKey() List<int> get bandFrequenciesHz {
  if (_bandFrequenciesHz is EqualUnmodifiableListView) return _bandFrequenciesHz;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_bandFrequenciesHz);
}


/// Create a copy of AudioEffectsCapabilities
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AudioEffectsCapabilitiesCopyWith<_AudioEffectsCapabilities> get copyWith => __$AudioEffectsCapabilitiesCopyWithImpl<_AudioEffectsCapabilities>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AudioEffectsCapabilities&&(identical(other.supportsDynamicsProcessing, supportsDynamicsProcessing) || other.supportsDynamicsProcessing == supportsDynamicsProcessing)&&(identical(other.supportsBassBoost, supportsBassBoost) || other.supportsBassBoost == supportsBassBoost)&&(identical(other.supportsVirtualizer, supportsVirtualizer) || other.supportsVirtualizer == supportsVirtualizer)&&(identical(other.supportsBalance, supportsBalance) || other.supportsBalance == supportsBalance)&&const DeepCollectionEquality().equals(other._bandFrequenciesHz, _bandFrequenciesHz));
}


@override
int get hashCode => Object.hash(runtimeType,supportsDynamicsProcessing,supportsBassBoost,supportsVirtualizer,supportsBalance,const DeepCollectionEquality().hash(_bandFrequenciesHz));

@override
String toString() {
  return 'AudioEffectsCapabilities(supportsDynamicsProcessing: $supportsDynamicsProcessing, supportsBassBoost: $supportsBassBoost, supportsVirtualizer: $supportsVirtualizer, supportsBalance: $supportsBalance, bandFrequenciesHz: $bandFrequenciesHz)';
}


}

/// @nodoc
abstract mixin class _$AudioEffectsCapabilitiesCopyWith<$Res> implements $AudioEffectsCapabilitiesCopyWith<$Res> {
  factory _$AudioEffectsCapabilitiesCopyWith(_AudioEffectsCapabilities value, $Res Function(_AudioEffectsCapabilities) _then) = __$AudioEffectsCapabilitiesCopyWithImpl;
@override @useResult
$Res call({
 bool supportsDynamicsProcessing, bool supportsBassBoost, bool supportsVirtualizer, bool supportsBalance, List<int> bandFrequenciesHz
});




}
/// @nodoc
class __$AudioEffectsCapabilitiesCopyWithImpl<$Res>
    implements _$AudioEffectsCapabilitiesCopyWith<$Res> {
  __$AudioEffectsCapabilitiesCopyWithImpl(this._self, this._then);

  final _AudioEffectsCapabilities _self;
  final $Res Function(_AudioEffectsCapabilities) _then;

/// Create a copy of AudioEffectsCapabilities
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? supportsDynamicsProcessing = null,Object? supportsBassBoost = null,Object? supportsVirtualizer = null,Object? supportsBalance = null,Object? bandFrequenciesHz = null,}) {
  return _then(_AudioEffectsCapabilities(
supportsDynamicsProcessing: null == supportsDynamicsProcessing ? _self.supportsDynamicsProcessing : supportsDynamicsProcessing // ignore: cast_nullable_to_non_nullable
as bool,supportsBassBoost: null == supportsBassBoost ? _self.supportsBassBoost : supportsBassBoost // ignore: cast_nullable_to_non_nullable
as bool,supportsVirtualizer: null == supportsVirtualizer ? _self.supportsVirtualizer : supportsVirtualizer // ignore: cast_nullable_to_non_nullable
as bool,supportsBalance: null == supportsBalance ? _self.supportsBalance : supportsBalance // ignore: cast_nullable_to_non_nullable
as bool,bandFrequenciesHz: null == bandFrequenciesHz ? _self._bandFrequenciesHz : bandFrequenciesHz // ignore: cast_nullable_to_non_nullable
as List<int>,
  ));
}


}


/// @nodoc
mixin _$EqualizerProfile {

 String get id; String get name; bool get isPreset; List<double> get bandGainsDb; int get bassBoost; int get virtualizer; double get trebleDb; double get balance; int get loudnessGainMb; int get updatedAtMs;
/// Create a copy of EqualizerProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EqualizerProfileCopyWith<EqualizerProfile> get copyWith => _$EqualizerProfileCopyWithImpl<EqualizerProfile>(this as EqualizerProfile, _$identity);

  /// Serializes this EqualizerProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EqualizerProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.isPreset, isPreset) || other.isPreset == isPreset)&&const DeepCollectionEquality().equals(other.bandGainsDb, bandGainsDb)&&(identical(other.bassBoost, bassBoost) || other.bassBoost == bassBoost)&&(identical(other.virtualizer, virtualizer) || other.virtualizer == virtualizer)&&(identical(other.trebleDb, trebleDb) || other.trebleDb == trebleDb)&&(identical(other.balance, balance) || other.balance == balance)&&(identical(other.loudnessGainMb, loudnessGainMb) || other.loudnessGainMb == loudnessGainMb)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,isPreset,const DeepCollectionEquality().hash(bandGainsDb),bassBoost,virtualizer,trebleDb,balance,loudnessGainMb,updatedAtMs);

@override
String toString() {
  return 'EqualizerProfile(id: $id, name: $name, isPreset: $isPreset, bandGainsDb: $bandGainsDb, bassBoost: $bassBoost, virtualizer: $virtualizer, trebleDb: $trebleDb, balance: $balance, loudnessGainMb: $loudnessGainMb, updatedAtMs: $updatedAtMs)';
}


}

/// @nodoc
abstract mixin class $EqualizerProfileCopyWith<$Res>  {
  factory $EqualizerProfileCopyWith(EqualizerProfile value, $Res Function(EqualizerProfile) _then) = _$EqualizerProfileCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool isPreset, List<double> bandGainsDb, int bassBoost, int virtualizer, double trebleDb, double balance, int loudnessGainMb, int updatedAtMs
});




}
/// @nodoc
class _$EqualizerProfileCopyWithImpl<$Res>
    implements $EqualizerProfileCopyWith<$Res> {
  _$EqualizerProfileCopyWithImpl(this._self, this._then);

  final EqualizerProfile _self;
  final $Res Function(EqualizerProfile) _then;

/// Create a copy of EqualizerProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? isPreset = null,Object? bandGainsDb = null,Object? bassBoost = null,Object? virtualizer = null,Object? trebleDb = null,Object? balance = null,Object? loudnessGainMb = null,Object? updatedAtMs = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isPreset: null == isPreset ? _self.isPreset : isPreset // ignore: cast_nullable_to_non_nullable
as bool,bandGainsDb: null == bandGainsDb ? _self.bandGainsDb : bandGainsDb // ignore: cast_nullable_to_non_nullable
as List<double>,bassBoost: null == bassBoost ? _self.bassBoost : bassBoost // ignore: cast_nullable_to_non_nullable
as int,virtualizer: null == virtualizer ? _self.virtualizer : virtualizer // ignore: cast_nullable_to_non_nullable
as int,trebleDb: null == trebleDb ? _self.trebleDb : trebleDb // ignore: cast_nullable_to_non_nullable
as double,balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as double,loudnessGainMb: null == loudnessGainMb ? _self.loudnessGainMb : loudnessGainMb // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [EqualizerProfile].
extension EqualizerProfilePatterns on EqualizerProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EqualizerProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EqualizerProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EqualizerProfile value)  $default,){
final _that = this;
switch (_that) {
case _EqualizerProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EqualizerProfile value)?  $default,){
final _that = this;
switch (_that) {
case _EqualizerProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool isPreset,  List<double> bandGainsDb,  int bassBoost,  int virtualizer,  double trebleDb,  double balance,  int loudnessGainMb,  int updatedAtMs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EqualizerProfile() when $default != null:
return $default(_that.id,_that.name,_that.isPreset,_that.bandGainsDb,_that.bassBoost,_that.virtualizer,_that.trebleDb,_that.balance,_that.loudnessGainMb,_that.updatedAtMs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool isPreset,  List<double> bandGainsDb,  int bassBoost,  int virtualizer,  double trebleDb,  double balance,  int loudnessGainMb,  int updatedAtMs)  $default,) {final _that = this;
switch (_that) {
case _EqualizerProfile():
return $default(_that.id,_that.name,_that.isPreset,_that.bandGainsDb,_that.bassBoost,_that.virtualizer,_that.trebleDb,_that.balance,_that.loudnessGainMb,_that.updatedAtMs);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool isPreset,  List<double> bandGainsDb,  int bassBoost,  int virtualizer,  double trebleDb,  double balance,  int loudnessGainMb,  int updatedAtMs)?  $default,) {final _that = this;
switch (_that) {
case _EqualizerProfile() when $default != null:
return $default(_that.id,_that.name,_that.isPreset,_that.bandGainsDb,_that.bassBoost,_that.virtualizer,_that.trebleDb,_that.balance,_that.loudnessGainMb,_that.updatedAtMs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EqualizerProfile extends EqualizerProfile {
  const _EqualizerProfile({required this.id, required this.name, this.isPreset = false, required final  List<double> bandGainsDb, this.bassBoost = 0, this.virtualizer = 0, this.trebleDb = 0.0, this.balance = 0.0, this.loudnessGainMb = 0, this.updatedAtMs = 0}): _bandGainsDb = bandGainsDb,super._();
  factory _EqualizerProfile.fromJson(Map<String, dynamic> json) => _$EqualizerProfileFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  bool isPreset;
 final  List<double> _bandGainsDb;
@override List<double> get bandGainsDb {
  if (_bandGainsDb is EqualUnmodifiableListView) return _bandGainsDb;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_bandGainsDb);
}

@override@JsonKey() final  int bassBoost;
@override@JsonKey() final  int virtualizer;
@override@JsonKey() final  double trebleDb;
@override@JsonKey() final  double balance;
@override@JsonKey() final  int loudnessGainMb;
@override@JsonKey() final  int updatedAtMs;

/// Create a copy of EqualizerProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EqualizerProfileCopyWith<_EqualizerProfile> get copyWith => __$EqualizerProfileCopyWithImpl<_EqualizerProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EqualizerProfileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EqualizerProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.isPreset, isPreset) || other.isPreset == isPreset)&&const DeepCollectionEquality().equals(other._bandGainsDb, _bandGainsDb)&&(identical(other.bassBoost, bassBoost) || other.bassBoost == bassBoost)&&(identical(other.virtualizer, virtualizer) || other.virtualizer == virtualizer)&&(identical(other.trebleDb, trebleDb) || other.trebleDb == trebleDb)&&(identical(other.balance, balance) || other.balance == balance)&&(identical(other.loudnessGainMb, loudnessGainMb) || other.loudnessGainMb == loudnessGainMb)&&(identical(other.updatedAtMs, updatedAtMs) || other.updatedAtMs == updatedAtMs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,isPreset,const DeepCollectionEquality().hash(_bandGainsDb),bassBoost,virtualizer,trebleDb,balance,loudnessGainMb,updatedAtMs);

@override
String toString() {
  return 'EqualizerProfile(id: $id, name: $name, isPreset: $isPreset, bandGainsDb: $bandGainsDb, bassBoost: $bassBoost, virtualizer: $virtualizer, trebleDb: $trebleDb, balance: $balance, loudnessGainMb: $loudnessGainMb, updatedAtMs: $updatedAtMs)';
}


}

/// @nodoc
abstract mixin class _$EqualizerProfileCopyWith<$Res> implements $EqualizerProfileCopyWith<$Res> {
  factory _$EqualizerProfileCopyWith(_EqualizerProfile value, $Res Function(_EqualizerProfile) _then) = __$EqualizerProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool isPreset, List<double> bandGainsDb, int bassBoost, int virtualizer, double trebleDb, double balance, int loudnessGainMb, int updatedAtMs
});




}
/// @nodoc
class __$EqualizerProfileCopyWithImpl<$Res>
    implements _$EqualizerProfileCopyWith<$Res> {
  __$EqualizerProfileCopyWithImpl(this._self, this._then);

  final _EqualizerProfile _self;
  final $Res Function(_EqualizerProfile) _then;

/// Create a copy of EqualizerProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? isPreset = null,Object? bandGainsDb = null,Object? bassBoost = null,Object? virtualizer = null,Object? trebleDb = null,Object? balance = null,Object? loudnessGainMb = null,Object? updatedAtMs = null,}) {
  return _then(_EqualizerProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,isPreset: null == isPreset ? _self.isPreset : isPreset // ignore: cast_nullable_to_non_nullable
as bool,bandGainsDb: null == bandGainsDb ? _self._bandGainsDb : bandGainsDb // ignore: cast_nullable_to_non_nullable
as List<double>,bassBoost: null == bassBoost ? _self.bassBoost : bassBoost // ignore: cast_nullable_to_non_nullable
as int,virtualizer: null == virtualizer ? _self.virtualizer : virtualizer // ignore: cast_nullable_to_non_nullable
as int,trebleDb: null == trebleDb ? _self.trebleDb : trebleDb // ignore: cast_nullable_to_non_nullable
as double,balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as double,loudnessGainMb: null == loudnessGainMb ? _self.loudnessGainMb : loudnessGainMb // ignore: cast_nullable_to_non_nullable
as int,updatedAtMs: null == updatedAtMs ? _self.updatedAtMs : updatedAtMs // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$EqualizerState {

 EqualizerProfile get activeProfile; List<EqualizerProfile> get profiles; AudioEffectsCapabilities get capabilities; double get appliedLoudnessDb; double? get activeTrackReplayGainDb; int? get audioSessionId;
/// Create a copy of EqualizerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EqualizerStateCopyWith<EqualizerState> get copyWith => _$EqualizerStateCopyWithImpl<EqualizerState>(this as EqualizerState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EqualizerState&&(identical(other.activeProfile, activeProfile) || other.activeProfile == activeProfile)&&const DeepCollectionEquality().equals(other.profiles, profiles)&&(identical(other.capabilities, capabilities) || other.capabilities == capabilities)&&(identical(other.appliedLoudnessDb, appliedLoudnessDb) || other.appliedLoudnessDb == appliedLoudnessDb)&&(identical(other.activeTrackReplayGainDb, activeTrackReplayGainDb) || other.activeTrackReplayGainDb == activeTrackReplayGainDb)&&(identical(other.audioSessionId, audioSessionId) || other.audioSessionId == audioSessionId));
}


@override
int get hashCode => Object.hash(runtimeType,activeProfile,const DeepCollectionEquality().hash(profiles),capabilities,appliedLoudnessDb,activeTrackReplayGainDb,audioSessionId);

@override
String toString() {
  return 'EqualizerState(activeProfile: $activeProfile, profiles: $profiles, capabilities: $capabilities, appliedLoudnessDb: $appliedLoudnessDb, activeTrackReplayGainDb: $activeTrackReplayGainDb, audioSessionId: $audioSessionId)';
}


}

/// @nodoc
abstract mixin class $EqualizerStateCopyWith<$Res>  {
  factory $EqualizerStateCopyWith(EqualizerState value, $Res Function(EqualizerState) _then) = _$EqualizerStateCopyWithImpl;
@useResult
$Res call({
 EqualizerProfile activeProfile, List<EqualizerProfile> profiles, AudioEffectsCapabilities capabilities, double appliedLoudnessDb, double? activeTrackReplayGainDb, int? audioSessionId
});


$EqualizerProfileCopyWith<$Res> get activeProfile;$AudioEffectsCapabilitiesCopyWith<$Res> get capabilities;

}
/// @nodoc
class _$EqualizerStateCopyWithImpl<$Res>
    implements $EqualizerStateCopyWith<$Res> {
  _$EqualizerStateCopyWithImpl(this._self, this._then);

  final EqualizerState _self;
  final $Res Function(EqualizerState) _then;

/// Create a copy of EqualizerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activeProfile = null,Object? profiles = null,Object? capabilities = null,Object? appliedLoudnessDb = null,Object? activeTrackReplayGainDb = freezed,Object? audioSessionId = freezed,}) {
  return _then(_self.copyWith(
activeProfile: null == activeProfile ? _self.activeProfile : activeProfile // ignore: cast_nullable_to_non_nullable
as EqualizerProfile,profiles: null == profiles ? _self.profiles : profiles // ignore: cast_nullable_to_non_nullable
as List<EqualizerProfile>,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as AudioEffectsCapabilities,appliedLoudnessDb: null == appliedLoudnessDb ? _self.appliedLoudnessDb : appliedLoudnessDb // ignore: cast_nullable_to_non_nullable
as double,activeTrackReplayGainDb: freezed == activeTrackReplayGainDb ? _self.activeTrackReplayGainDb : activeTrackReplayGainDb // ignore: cast_nullable_to_non_nullable
as double?,audioSessionId: freezed == audioSessionId ? _self.audioSessionId : audioSessionId // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of EqualizerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EqualizerProfileCopyWith<$Res> get activeProfile {
  
  return $EqualizerProfileCopyWith<$Res>(_self.activeProfile, (value) {
    return _then(_self.copyWith(activeProfile: value));
  });
}/// Create a copy of EqualizerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AudioEffectsCapabilitiesCopyWith<$Res> get capabilities {
  
  return $AudioEffectsCapabilitiesCopyWith<$Res>(_self.capabilities, (value) {
    return _then(_self.copyWith(capabilities: value));
  });
}
}


/// Adds pattern-matching-related methods to [EqualizerState].
extension EqualizerStatePatterns on EqualizerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EqualizerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EqualizerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EqualizerState value)  $default,){
final _that = this;
switch (_that) {
case _EqualizerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EqualizerState value)?  $default,){
final _that = this;
switch (_that) {
case _EqualizerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( EqualizerProfile activeProfile,  List<EqualizerProfile> profiles,  AudioEffectsCapabilities capabilities,  double appliedLoudnessDb,  double? activeTrackReplayGainDb,  int? audioSessionId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EqualizerState() when $default != null:
return $default(_that.activeProfile,_that.profiles,_that.capabilities,_that.appliedLoudnessDb,_that.activeTrackReplayGainDb,_that.audioSessionId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( EqualizerProfile activeProfile,  List<EqualizerProfile> profiles,  AudioEffectsCapabilities capabilities,  double appliedLoudnessDb,  double? activeTrackReplayGainDb,  int? audioSessionId)  $default,) {final _that = this;
switch (_that) {
case _EqualizerState():
return $default(_that.activeProfile,_that.profiles,_that.capabilities,_that.appliedLoudnessDb,_that.activeTrackReplayGainDb,_that.audioSessionId);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( EqualizerProfile activeProfile,  List<EqualizerProfile> profiles,  AudioEffectsCapabilities capabilities,  double appliedLoudnessDb,  double? activeTrackReplayGainDb,  int? audioSessionId)?  $default,) {final _that = this;
switch (_that) {
case _EqualizerState() when $default != null:
return $default(_that.activeProfile,_that.profiles,_that.capabilities,_that.appliedLoudnessDb,_that.activeTrackReplayGainDb,_that.audioSessionId);case _:
  return null;

}
}

}

/// @nodoc


class _EqualizerState implements EqualizerState {
  const _EqualizerState({required this.activeProfile, final  List<EqualizerProfile> profiles = const <EqualizerProfile>[], this.capabilities = const AudioEffectsCapabilities(), this.appliedLoudnessDb = 0.0, this.activeTrackReplayGainDb, this.audioSessionId}): _profiles = profiles;
  

@override final  EqualizerProfile activeProfile;
 final  List<EqualizerProfile> _profiles;
@override@JsonKey() List<EqualizerProfile> get profiles {
  if (_profiles is EqualUnmodifiableListView) return _profiles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_profiles);
}

@override@JsonKey() final  AudioEffectsCapabilities capabilities;
@override@JsonKey() final  double appliedLoudnessDb;
@override final  double? activeTrackReplayGainDb;
@override final  int? audioSessionId;

/// Create a copy of EqualizerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EqualizerStateCopyWith<_EqualizerState> get copyWith => __$EqualizerStateCopyWithImpl<_EqualizerState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EqualizerState&&(identical(other.activeProfile, activeProfile) || other.activeProfile == activeProfile)&&const DeepCollectionEquality().equals(other._profiles, _profiles)&&(identical(other.capabilities, capabilities) || other.capabilities == capabilities)&&(identical(other.appliedLoudnessDb, appliedLoudnessDb) || other.appliedLoudnessDb == appliedLoudnessDb)&&(identical(other.activeTrackReplayGainDb, activeTrackReplayGainDb) || other.activeTrackReplayGainDb == activeTrackReplayGainDb)&&(identical(other.audioSessionId, audioSessionId) || other.audioSessionId == audioSessionId));
}


@override
int get hashCode => Object.hash(runtimeType,activeProfile,const DeepCollectionEquality().hash(_profiles),capabilities,appliedLoudnessDb,activeTrackReplayGainDb,audioSessionId);

@override
String toString() {
  return 'EqualizerState(activeProfile: $activeProfile, profiles: $profiles, capabilities: $capabilities, appliedLoudnessDb: $appliedLoudnessDb, activeTrackReplayGainDb: $activeTrackReplayGainDb, audioSessionId: $audioSessionId)';
}


}

/// @nodoc
abstract mixin class _$EqualizerStateCopyWith<$Res> implements $EqualizerStateCopyWith<$Res> {
  factory _$EqualizerStateCopyWith(_EqualizerState value, $Res Function(_EqualizerState) _then) = __$EqualizerStateCopyWithImpl;
@override @useResult
$Res call({
 EqualizerProfile activeProfile, List<EqualizerProfile> profiles, AudioEffectsCapabilities capabilities, double appliedLoudnessDb, double? activeTrackReplayGainDb, int? audioSessionId
});


@override $EqualizerProfileCopyWith<$Res> get activeProfile;@override $AudioEffectsCapabilitiesCopyWith<$Res> get capabilities;

}
/// @nodoc
class __$EqualizerStateCopyWithImpl<$Res>
    implements _$EqualizerStateCopyWith<$Res> {
  __$EqualizerStateCopyWithImpl(this._self, this._then);

  final _EqualizerState _self;
  final $Res Function(_EqualizerState) _then;

/// Create a copy of EqualizerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activeProfile = null,Object? profiles = null,Object? capabilities = null,Object? appliedLoudnessDb = null,Object? activeTrackReplayGainDb = freezed,Object? audioSessionId = freezed,}) {
  return _then(_EqualizerState(
activeProfile: null == activeProfile ? _self.activeProfile : activeProfile // ignore: cast_nullable_to_non_nullable
as EqualizerProfile,profiles: null == profiles ? _self._profiles : profiles // ignore: cast_nullable_to_non_nullable
as List<EqualizerProfile>,capabilities: null == capabilities ? _self.capabilities : capabilities // ignore: cast_nullable_to_non_nullable
as AudioEffectsCapabilities,appliedLoudnessDb: null == appliedLoudnessDb ? _self.appliedLoudnessDb : appliedLoudnessDb // ignore: cast_nullable_to_non_nullable
as double,activeTrackReplayGainDb: freezed == activeTrackReplayGainDb ? _self.activeTrackReplayGainDb : activeTrackReplayGainDb // ignore: cast_nullable_to_non_nullable
as double?,audioSessionId: freezed == audioSessionId ? _self.audioSessionId : audioSessionId // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of EqualizerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$EqualizerProfileCopyWith<$Res> get activeProfile {
  
  return $EqualizerProfileCopyWith<$Res>(_self.activeProfile, (value) {
    return _then(_self.copyWith(activeProfile: value));
  });
}/// Create a copy of EqualizerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AudioEffectsCapabilitiesCopyWith<$Res> get capabilities {
  
  return $AudioEffectsCapabilitiesCopyWith<$Res>(_self.capabilities, (value) {
    return _then(_self.copyWith(capabilities: value));
  });
}
}

// dart format on
