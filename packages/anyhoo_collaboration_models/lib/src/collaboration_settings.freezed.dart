// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'collaboration_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CollaborationSettings {

/// Older ClubStack data called this `isShared`; both names are read, `isCollaborative` is written.
@JsonKey(readValue: _readIsCollaborative) bool get isCollaborative; Map<UserId, CollaborationRole> get roles; List<UserId> get blockedUserIds;/// People who can read this document through another document, by that
/// document's id. For example, members of a club or event that includes it:
/// `{'event-1': ['carol', 'dave']}`.
///
/// Read-only: nobody listed here gets edit rights (see [roles]).
/// Written only by Cloud Functions, so access can be removed again when the link
/// ends (this document leaves the other one, or the person leaves it).
/// Counts even when [isCollaborative] is false.
/// Apps without this idea can ignore it; it defaults to empty.
/// An earlier name for this field was `grantedByEvents`; both are read, `grantedBy` is written.
@JsonKey(readValue: _readGrantedBy) Map<String, List<UserId>> get grantedBy;
/// Create a copy of CollaborationSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CollaborationSettingsCopyWith<CollaborationSettings> get copyWith => _$CollaborationSettingsCopyWithImpl<CollaborationSettings>(this as CollaborationSettings, _$identity);

  /// Serializes this CollaborationSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CollaborationSettings&&(identical(other.isCollaborative, isCollaborative) || other.isCollaborative == isCollaborative)&&const DeepCollectionEquality().equals(other.roles, roles)&&const DeepCollectionEquality().equals(other.blockedUserIds, blockedUserIds)&&const DeepCollectionEquality().equals(other.grantedBy, grantedBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,isCollaborative,const DeepCollectionEquality().hash(roles),const DeepCollectionEquality().hash(blockedUserIds),const DeepCollectionEquality().hash(grantedBy));

@override
String toString() {
  return 'CollaborationSettings(isCollaborative: $isCollaborative, roles: $roles, blockedUserIds: $blockedUserIds, grantedBy: $grantedBy)';
}


}

/// @nodoc
abstract mixin class $CollaborationSettingsCopyWith<$Res>  {
  factory $CollaborationSettingsCopyWith(CollaborationSettings value, $Res Function(CollaborationSettings) _then) = _$CollaborationSettingsCopyWithImpl;
@useResult
$Res call({
@JsonKey(readValue: _readIsCollaborative) bool isCollaborative, Map<UserId, CollaborationRole> roles, List<UserId> blockedUserIds,@JsonKey(readValue: _readGrantedBy) Map<String, List<UserId>> grantedBy
});




}
/// @nodoc
class _$CollaborationSettingsCopyWithImpl<$Res>
    implements $CollaborationSettingsCopyWith<$Res> {
  _$CollaborationSettingsCopyWithImpl(this._self, this._then);

  final CollaborationSettings _self;
  final $Res Function(CollaborationSettings) _then;

/// Create a copy of CollaborationSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isCollaborative = null,Object? roles = null,Object? blockedUserIds = null,Object? grantedBy = null,}) {
  return _then(_self.copyWith(
isCollaborative: null == isCollaborative ? _self.isCollaborative : isCollaborative // ignore: cast_nullable_to_non_nullable
as bool,roles: null == roles ? _self.roles : roles // ignore: cast_nullable_to_non_nullable
as Map<UserId, CollaborationRole>,blockedUserIds: null == blockedUserIds ? _self.blockedUserIds : blockedUserIds // ignore: cast_nullable_to_non_nullable
as List<UserId>,grantedBy: null == grantedBy ? _self.grantedBy : grantedBy // ignore: cast_nullable_to_non_nullable
as Map<String, List<UserId>>,
  ));
}

}


/// Adds pattern-matching-related methods to [CollaborationSettings].
extension CollaborationSettingsPatterns on CollaborationSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CollaborationSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CollaborationSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CollaborationSettings value)  $default,){
final _that = this;
switch (_that) {
case _CollaborationSettings():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CollaborationSettings value)?  $default,){
final _that = this;
switch (_that) {
case _CollaborationSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(readValue: _readIsCollaborative)  bool isCollaborative,  Map<UserId, CollaborationRole> roles,  List<UserId> blockedUserIds, @JsonKey(readValue: _readGrantedBy)  Map<String, List<UserId>> grantedBy)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CollaborationSettings() when $default != null:
return $default(_that.isCollaborative,_that.roles,_that.blockedUserIds,_that.grantedBy);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(readValue: _readIsCollaborative)  bool isCollaborative,  Map<UserId, CollaborationRole> roles,  List<UserId> blockedUserIds, @JsonKey(readValue: _readGrantedBy)  Map<String, List<UserId>> grantedBy)  $default,) {final _that = this;
switch (_that) {
case _CollaborationSettings():
return $default(_that.isCollaborative,_that.roles,_that.blockedUserIds,_that.grantedBy);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(readValue: _readIsCollaborative)  bool isCollaborative,  Map<UserId, CollaborationRole> roles,  List<UserId> blockedUserIds, @JsonKey(readValue: _readGrantedBy)  Map<String, List<UserId>> grantedBy)?  $default,) {final _that = this;
switch (_that) {
case _CollaborationSettings() when $default != null:
return $default(_that.isCollaborative,_that.roles,_that.blockedUserIds,_that.grantedBy);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CollaborationSettings extends CollaborationSettings {
  const _CollaborationSettings({@JsonKey(readValue: _readIsCollaborative) required this.isCollaborative, required final  Map<UserId, CollaborationRole> roles, final  List<UserId> blockedUserIds = const [], @JsonKey(readValue: _readGrantedBy) final  Map<String, List<UserId>> grantedBy = const {}}): _roles = roles,_blockedUserIds = blockedUserIds,_grantedBy = grantedBy,super._();
  factory _CollaborationSettings.fromJson(Map<String, dynamic> json) => _$CollaborationSettingsFromJson(json);

/// Older ClubStack data called this `isShared`; both names are read, `isCollaborative` is written.
@override@JsonKey(readValue: _readIsCollaborative) final  bool isCollaborative;
 final  Map<UserId, CollaborationRole> _roles;
@override Map<UserId, CollaborationRole> get roles {
  if (_roles is EqualUnmodifiableMapView) return _roles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_roles);
}

 final  List<UserId> _blockedUserIds;
@override@JsonKey() List<UserId> get blockedUserIds {
  if (_blockedUserIds is EqualUnmodifiableListView) return _blockedUserIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_blockedUserIds);
}

/// People who can read this document through another document, by that
/// document's id. For example, members of a club or event that includes it:
/// `{'event-1': ['carol', 'dave']}`.
///
/// Read-only: nobody listed here gets edit rights (see [roles]).
/// Written only by Cloud Functions, so access can be removed again when the link
/// ends (this document leaves the other one, or the person leaves it).
/// Counts even when [isCollaborative] is false.
/// Apps without this idea can ignore it; it defaults to empty.
/// An earlier name for this field was `grantedByEvents`; both are read, `grantedBy` is written.
 final  Map<String, List<UserId>> _grantedBy;
/// People who can read this document through another document, by that
/// document's id. For example, members of a club or event that includes it:
/// `{'event-1': ['carol', 'dave']}`.
///
/// Read-only: nobody listed here gets edit rights (see [roles]).
/// Written only by Cloud Functions, so access can be removed again when the link
/// ends (this document leaves the other one, or the person leaves it).
/// Counts even when [isCollaborative] is false.
/// Apps without this idea can ignore it; it defaults to empty.
/// An earlier name for this field was `grantedByEvents`; both are read, `grantedBy` is written.
@override@JsonKey(readValue: _readGrantedBy) Map<String, List<UserId>> get grantedBy {
  if (_grantedBy is EqualUnmodifiableMapView) return _grantedBy;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_grantedBy);
}


/// Create a copy of CollaborationSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CollaborationSettingsCopyWith<_CollaborationSettings> get copyWith => __$CollaborationSettingsCopyWithImpl<_CollaborationSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CollaborationSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CollaborationSettings&&(identical(other.isCollaborative, isCollaborative) || other.isCollaborative == isCollaborative)&&const DeepCollectionEquality().equals(other._roles, _roles)&&const DeepCollectionEquality().equals(other._blockedUserIds, _blockedUserIds)&&const DeepCollectionEquality().equals(other._grantedBy, _grantedBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,isCollaborative,const DeepCollectionEquality().hash(_roles),const DeepCollectionEquality().hash(_blockedUserIds),const DeepCollectionEquality().hash(_grantedBy));

@override
String toString() {
  return 'CollaborationSettings(isCollaborative: $isCollaborative, roles: $roles, blockedUserIds: $blockedUserIds, grantedBy: $grantedBy)';
}


}

/// @nodoc
abstract mixin class _$CollaborationSettingsCopyWith<$Res> implements $CollaborationSettingsCopyWith<$Res> {
  factory _$CollaborationSettingsCopyWith(_CollaborationSettings value, $Res Function(_CollaborationSettings) _then) = __$CollaborationSettingsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(readValue: _readIsCollaborative) bool isCollaborative, Map<UserId, CollaborationRole> roles, List<UserId> blockedUserIds,@JsonKey(readValue: _readGrantedBy) Map<String, List<UserId>> grantedBy
});




}
/// @nodoc
class __$CollaborationSettingsCopyWithImpl<$Res>
    implements _$CollaborationSettingsCopyWith<$Res> {
  __$CollaborationSettingsCopyWithImpl(this._self, this._then);

  final _CollaborationSettings _self;
  final $Res Function(_CollaborationSettings) _then;

/// Create a copy of CollaborationSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isCollaborative = null,Object? roles = null,Object? blockedUserIds = null,Object? grantedBy = null,}) {
  return _then(_CollaborationSettings(
isCollaborative: null == isCollaborative ? _self.isCollaborative : isCollaborative // ignore: cast_nullable_to_non_nullable
as bool,roles: null == roles ? _self._roles : roles // ignore: cast_nullable_to_non_nullable
as Map<UserId, CollaborationRole>,blockedUserIds: null == blockedUserIds ? _self._blockedUserIds : blockedUserIds // ignore: cast_nullable_to_non_nullable
as List<UserId>,grantedBy: null == grantedBy ? _self._grantedBy : grantedBy // ignore: cast_nullable_to_non_nullable
as Map<String, List<UserId>>,
  ));
}


}

// dart format on
