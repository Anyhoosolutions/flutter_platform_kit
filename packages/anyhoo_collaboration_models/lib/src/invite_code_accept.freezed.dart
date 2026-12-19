// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'invite_code_accept.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InviteAcceptance {

 String? get id; String get code; String get userId; InviteAcceptanceStatus get status;@TimestampConverter() DateTime get createdAt;@TimestampConverter() DateTime get updatedAt; String? get errorMessage;// Populated on failure (e.g., "Expired")
 String? get collectionType;// Populated by Cloud Function on success
 String? get itemId;
/// Create a copy of InviteAcceptance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InviteAcceptanceCopyWith<InviteAcceptance> get copyWith => _$InviteAcceptanceCopyWithImpl<InviteAcceptance>(this as InviteAcceptance, _$identity);

  /// Serializes this InviteAcceptance to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InviteAcceptance&&(identical(other.id, id) || other.id == id)&&(identical(other.code, code) || other.code == code)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.collectionType, collectionType) || other.collectionType == collectionType)&&(identical(other.itemId, itemId) || other.itemId == itemId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,code,userId,status,createdAt,updatedAt,errorMessage,collectionType,itemId);

@override
String toString() {
  return 'InviteAcceptance(id: $id, code: $code, userId: $userId, status: $status, createdAt: $createdAt, updatedAt: $updatedAt, errorMessage: $errorMessage, collectionType: $collectionType, itemId: $itemId)';
}


}

/// @nodoc
abstract mixin class $InviteAcceptanceCopyWith<$Res>  {
  factory $InviteAcceptanceCopyWith(InviteAcceptance value, $Res Function(InviteAcceptance) _then) = _$InviteAcceptanceCopyWithImpl;
@useResult
$Res call({
 String? id, String code, String userId, InviteAcceptanceStatus status,@TimestampConverter() DateTime createdAt,@TimestampConverter() DateTime updatedAt, String? errorMessage, String? collectionType, String? itemId
});




}
/// @nodoc
class _$InviteAcceptanceCopyWithImpl<$Res>
    implements $InviteAcceptanceCopyWith<$Res> {
  _$InviteAcceptanceCopyWithImpl(this._self, this._then);

  final InviteAcceptance _self;
  final $Res Function(InviteAcceptance) _then;

/// Create a copy of InviteAcceptance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? code = null,Object? userId = null,Object? status = null,Object? createdAt = null,Object? updatedAt = null,Object? errorMessage = freezed,Object? collectionType = freezed,Object? itemId = freezed,}) {
  return _then(_self.copyWith(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InviteAcceptanceStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,collectionType: freezed == collectionType ? _self.collectionType : collectionType // ignore: cast_nullable_to_non_nullable
as String?,itemId: freezed == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [InviteAcceptance].
extension InviteAcceptancePatterns on InviteAcceptance {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InviteAcceptance value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InviteAcceptance() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InviteAcceptance value)  $default,){
final _that = this;
switch (_that) {
case _InviteAcceptance():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InviteAcceptance value)?  $default,){
final _that = this;
switch (_that) {
case _InviteAcceptance() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String code,  String userId,  InviteAcceptanceStatus status, @TimestampConverter()  DateTime createdAt, @TimestampConverter()  DateTime updatedAt,  String? errorMessage,  String? collectionType,  String? itemId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InviteAcceptance() when $default != null:
return $default(_that.id,_that.code,_that.userId,_that.status,_that.createdAt,_that.updatedAt,_that.errorMessage,_that.collectionType,_that.itemId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String code,  String userId,  InviteAcceptanceStatus status, @TimestampConverter()  DateTime createdAt, @TimestampConverter()  DateTime updatedAt,  String? errorMessage,  String? collectionType,  String? itemId)  $default,) {final _that = this;
switch (_that) {
case _InviteAcceptance():
return $default(_that.id,_that.code,_that.userId,_that.status,_that.createdAt,_that.updatedAt,_that.errorMessage,_that.collectionType,_that.itemId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String code,  String userId,  InviteAcceptanceStatus status, @TimestampConverter()  DateTime createdAt, @TimestampConverter()  DateTime updatedAt,  String? errorMessage,  String? collectionType,  String? itemId)?  $default,) {final _that = this;
switch (_that) {
case _InviteAcceptance() when $default != null:
return $default(_that.id,_that.code,_that.userId,_that.status,_that.createdAt,_that.updatedAt,_that.errorMessage,_that.collectionType,_that.itemId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InviteAcceptance implements InviteAcceptance {
  const _InviteAcceptance({required this.id, required this.code, required this.userId, required this.status, @TimestampConverter() required this.createdAt, @TimestampConverter() required this.updatedAt, this.errorMessage, this.collectionType, this.itemId});
  factory _InviteAcceptance.fromJson(Map<String, dynamic> json) => _$InviteAcceptanceFromJson(json);

@override final  String? id;
@override final  String code;
@override final  String userId;
@override final  InviteAcceptanceStatus status;
@override@TimestampConverter() final  DateTime createdAt;
@override@TimestampConverter() final  DateTime updatedAt;
@override final  String? errorMessage;
// Populated on failure (e.g., "Expired")
@override final  String? collectionType;
// Populated by Cloud Function on success
@override final  String? itemId;

/// Create a copy of InviteAcceptance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InviteAcceptanceCopyWith<_InviteAcceptance> get copyWith => __$InviteAcceptanceCopyWithImpl<_InviteAcceptance>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InviteAcceptanceToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InviteAcceptance&&(identical(other.id, id) || other.id == id)&&(identical(other.code, code) || other.code == code)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.collectionType, collectionType) || other.collectionType == collectionType)&&(identical(other.itemId, itemId) || other.itemId == itemId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,code,userId,status,createdAt,updatedAt,errorMessage,collectionType,itemId);

@override
String toString() {
  return 'InviteAcceptance(id: $id, code: $code, userId: $userId, status: $status, createdAt: $createdAt, updatedAt: $updatedAt, errorMessage: $errorMessage, collectionType: $collectionType, itemId: $itemId)';
}


}

/// @nodoc
abstract mixin class _$InviteAcceptanceCopyWith<$Res> implements $InviteAcceptanceCopyWith<$Res> {
  factory _$InviteAcceptanceCopyWith(_InviteAcceptance value, $Res Function(_InviteAcceptance) _then) = __$InviteAcceptanceCopyWithImpl;
@override @useResult
$Res call({
 String? id, String code, String userId, InviteAcceptanceStatus status,@TimestampConverter() DateTime createdAt,@TimestampConverter() DateTime updatedAt, String? errorMessage, String? collectionType, String? itemId
});




}
/// @nodoc
class __$InviteAcceptanceCopyWithImpl<$Res>
    implements _$InviteAcceptanceCopyWith<$Res> {
  __$InviteAcceptanceCopyWithImpl(this._self, this._then);

  final _InviteAcceptance _self;
  final $Res Function(_InviteAcceptance) _then;

/// Create a copy of InviteAcceptance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? code = null,Object? userId = null,Object? status = null,Object? createdAt = null,Object? updatedAt = null,Object? errorMessage = freezed,Object? collectionType = freezed,Object? itemId = freezed,}) {
  return _then(_InviteAcceptance(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InviteAcceptanceStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,collectionType: freezed == collectionType ? _self.collectionType : collectionType // ignore: cast_nullable_to_non_nullable
as String?,itemId: freezed == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
