// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'invite_code.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InviteCode {

 String get code; String get targetDocId; String get targetCollection; CollaborationRole get permission; PreviewData get previewData; String get createdById;@TimestampConverter() DateTime get expiresAt; bool get isSingleUse; int get usedCount;@TimestampConverter() DateTime get createdAt;@TimestampConverter() DateTime get updatedAt;
/// Create a copy of InviteCode
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InviteCodeCopyWith<InviteCode> get copyWith => _$InviteCodeCopyWithImpl<InviteCode>(this as InviteCode, _$identity);

  /// Serializes this InviteCode to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InviteCode&&(identical(other.code, code) || other.code == code)&&(identical(other.targetDocId, targetDocId) || other.targetDocId == targetDocId)&&(identical(other.targetCollection, targetCollection) || other.targetCollection == targetCollection)&&(identical(other.permission, permission) || other.permission == permission)&&(identical(other.previewData, previewData) || other.previewData == previewData)&&(identical(other.createdById, createdById) || other.createdById == createdById)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.isSingleUse, isSingleUse) || other.isSingleUse == isSingleUse)&&(identical(other.usedCount, usedCount) || other.usedCount == usedCount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,targetDocId,targetCollection,permission,previewData,createdById,expiresAt,isSingleUse,usedCount,createdAt,updatedAt);

@override
String toString() {
  return 'InviteCode(code: $code, targetDocId: $targetDocId, targetCollection: $targetCollection, permission: $permission, previewData: $previewData, createdById: $createdById, expiresAt: $expiresAt, isSingleUse: $isSingleUse, usedCount: $usedCount, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $InviteCodeCopyWith<$Res>  {
  factory $InviteCodeCopyWith(InviteCode value, $Res Function(InviteCode) _then) = _$InviteCodeCopyWithImpl;
@useResult
$Res call({
 String code, String targetDocId, String targetCollection, CollaborationRole permission, PreviewData previewData, String createdById,@TimestampConverter() DateTime expiresAt, bool isSingleUse, int usedCount,@TimestampConverter() DateTime createdAt,@TimestampConverter() DateTime updatedAt
});


$PreviewDataCopyWith<$Res> get previewData;

}
/// @nodoc
class _$InviteCodeCopyWithImpl<$Res>
    implements $InviteCodeCopyWith<$Res> {
  _$InviteCodeCopyWithImpl(this._self, this._then);

  final InviteCode _self;
  final $Res Function(InviteCode) _then;

/// Create a copy of InviteCode
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? targetDocId = null,Object? targetCollection = null,Object? permission = null,Object? previewData = null,Object? createdById = null,Object? expiresAt = null,Object? isSingleUse = null,Object? usedCount = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_self.copyWith(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,targetDocId: null == targetDocId ? _self.targetDocId : targetDocId // ignore: cast_nullable_to_non_nullable
as String,targetCollection: null == targetCollection ? _self.targetCollection : targetCollection // ignore: cast_nullable_to_non_nullable
as String,permission: null == permission ? _self.permission : permission // ignore: cast_nullable_to_non_nullable
as CollaborationRole,previewData: null == previewData ? _self.previewData : previewData // ignore: cast_nullable_to_non_nullable
as PreviewData,createdById: null == createdById ? _self.createdById : createdById // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,isSingleUse: null == isSingleUse ? _self.isSingleUse : isSingleUse // ignore: cast_nullable_to_non_nullable
as bool,usedCount: null == usedCount ? _self.usedCount : usedCount // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}
/// Create a copy of InviteCode
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PreviewDataCopyWith<$Res> get previewData {
  
  return $PreviewDataCopyWith<$Res>(_self.previewData, (value) {
    return _then(_self.copyWith(previewData: value));
  });
}
}


/// Adds pattern-matching-related methods to [InviteCode].
extension InviteCodePatterns on InviteCode {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InviteCode value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InviteCode() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InviteCode value)  $default,){
final _that = this;
switch (_that) {
case _InviteCode():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InviteCode value)?  $default,){
final _that = this;
switch (_that) {
case _InviteCode() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String targetDocId,  String targetCollection,  CollaborationRole permission,  PreviewData previewData,  String createdById, @TimestampConverter()  DateTime expiresAt,  bool isSingleUse,  int usedCount, @TimestampConverter()  DateTime createdAt, @TimestampConverter()  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InviteCode() when $default != null:
return $default(_that.code,_that.targetDocId,_that.targetCollection,_that.permission,_that.previewData,_that.createdById,_that.expiresAt,_that.isSingleUse,_that.usedCount,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String targetDocId,  String targetCollection,  CollaborationRole permission,  PreviewData previewData,  String createdById, @TimestampConverter()  DateTime expiresAt,  bool isSingleUse,  int usedCount, @TimestampConverter()  DateTime createdAt, @TimestampConverter()  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _InviteCode():
return $default(_that.code,_that.targetDocId,_that.targetCollection,_that.permission,_that.previewData,_that.createdById,_that.expiresAt,_that.isSingleUse,_that.usedCount,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String targetDocId,  String targetCollection,  CollaborationRole permission,  PreviewData previewData,  String createdById, @TimestampConverter()  DateTime expiresAt,  bool isSingleUse,  int usedCount, @TimestampConverter()  DateTime createdAt, @TimestampConverter()  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _InviteCode() when $default != null:
return $default(_that.code,_that.targetDocId,_that.targetCollection,_that.permission,_that.previewData,_that.createdById,_that.expiresAt,_that.isSingleUse,_that.usedCount,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InviteCode implements InviteCode {
  const _InviteCode({required this.code, required this.targetDocId, required this.targetCollection, required this.permission, required this.previewData, required this.createdById, @TimestampConverter() required this.expiresAt, required this.isSingleUse, required this.usedCount, @TimestampConverter() required this.createdAt, @TimestampConverter() required this.updatedAt});
  factory _InviteCode.fromJson(Map<String, dynamic> json) => _$InviteCodeFromJson(json);

@override final  String code;
@override final  String targetDocId;
@override final  String targetCollection;
@override final  CollaborationRole permission;
@override final  PreviewData previewData;
@override final  String createdById;
@override@TimestampConverter() final  DateTime expiresAt;
@override final  bool isSingleUse;
@override final  int usedCount;
@override@TimestampConverter() final  DateTime createdAt;
@override@TimestampConverter() final  DateTime updatedAt;

/// Create a copy of InviteCode
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InviteCodeCopyWith<_InviteCode> get copyWith => __$InviteCodeCopyWithImpl<_InviteCode>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InviteCodeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InviteCode&&(identical(other.code, code) || other.code == code)&&(identical(other.targetDocId, targetDocId) || other.targetDocId == targetDocId)&&(identical(other.targetCollection, targetCollection) || other.targetCollection == targetCollection)&&(identical(other.permission, permission) || other.permission == permission)&&(identical(other.previewData, previewData) || other.previewData == previewData)&&(identical(other.createdById, createdById) || other.createdById == createdById)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.isSingleUse, isSingleUse) || other.isSingleUse == isSingleUse)&&(identical(other.usedCount, usedCount) || other.usedCount == usedCount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,targetDocId,targetCollection,permission,previewData,createdById,expiresAt,isSingleUse,usedCount,createdAt,updatedAt);

@override
String toString() {
  return 'InviteCode(code: $code, targetDocId: $targetDocId, targetCollection: $targetCollection, permission: $permission, previewData: $previewData, createdById: $createdById, expiresAt: $expiresAt, isSingleUse: $isSingleUse, usedCount: $usedCount, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$InviteCodeCopyWith<$Res> implements $InviteCodeCopyWith<$Res> {
  factory _$InviteCodeCopyWith(_InviteCode value, $Res Function(_InviteCode) _then) = __$InviteCodeCopyWithImpl;
@override @useResult
$Res call({
 String code, String targetDocId, String targetCollection, CollaborationRole permission, PreviewData previewData, String createdById,@TimestampConverter() DateTime expiresAt, bool isSingleUse, int usedCount,@TimestampConverter() DateTime createdAt,@TimestampConverter() DateTime updatedAt
});


@override $PreviewDataCopyWith<$Res> get previewData;

}
/// @nodoc
class __$InviteCodeCopyWithImpl<$Res>
    implements _$InviteCodeCopyWith<$Res> {
  __$InviteCodeCopyWithImpl(this._self, this._then);

  final _InviteCode _self;
  final $Res Function(_InviteCode) _then;

/// Create a copy of InviteCode
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? targetDocId = null,Object? targetCollection = null,Object? permission = null,Object? previewData = null,Object? createdById = null,Object? expiresAt = null,Object? isSingleUse = null,Object? usedCount = null,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_InviteCode(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,targetDocId: null == targetDocId ? _self.targetDocId : targetDocId // ignore: cast_nullable_to_non_nullable
as String,targetCollection: null == targetCollection ? _self.targetCollection : targetCollection // ignore: cast_nullable_to_non_nullable
as String,permission: null == permission ? _self.permission : permission // ignore: cast_nullable_to_non_nullable
as CollaborationRole,previewData: null == previewData ? _self.previewData : previewData // ignore: cast_nullable_to_non_nullable
as PreviewData,createdById: null == createdById ? _self.createdById : createdById // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,isSingleUse: null == isSingleUse ? _self.isSingleUse : isSingleUse // ignore: cast_nullable_to_non_nullable
as bool,usedCount: null == usedCount ? _self.usedCount : usedCount // ignore: cast_nullable_to_non_nullable
as int,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of InviteCode
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PreviewDataCopyWith<$Res> get previewData {
  
  return $PreviewDataCopyWith<$Res>(_self.previewData, (value) {
    return _then(_self.copyWith(previewData: value));
  });
}
}


/// @nodoc
mixin _$PreviewData {

 String get title; String get description; String get ownerDisplayName;
/// Create a copy of PreviewData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PreviewDataCopyWith<PreviewData> get copyWith => _$PreviewDataCopyWithImpl<PreviewData>(this as PreviewData, _$identity);

  /// Serializes this PreviewData to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PreviewData&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.ownerDisplayName, ownerDisplayName) || other.ownerDisplayName == ownerDisplayName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,title,description,ownerDisplayName);

@override
String toString() {
  return 'PreviewData(title: $title, description: $description, ownerDisplayName: $ownerDisplayName)';
}


}

/// @nodoc
abstract mixin class $PreviewDataCopyWith<$Res>  {
  factory $PreviewDataCopyWith(PreviewData value, $Res Function(PreviewData) _then) = _$PreviewDataCopyWithImpl;
@useResult
$Res call({
 String title, String description, String ownerDisplayName
});




}
/// @nodoc
class _$PreviewDataCopyWithImpl<$Res>
    implements $PreviewDataCopyWith<$Res> {
  _$PreviewDataCopyWithImpl(this._self, this._then);

  final PreviewData _self;
  final $Res Function(PreviewData) _then;

/// Create a copy of PreviewData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = null,Object? description = null,Object? ownerDisplayName = null,}) {
  return _then(_self.copyWith(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,ownerDisplayName: null == ownerDisplayName ? _self.ownerDisplayName : ownerDisplayName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PreviewData].
extension PreviewDataPatterns on PreviewData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PreviewData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PreviewData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PreviewData value)  $default,){
final _that = this;
switch (_that) {
case _PreviewData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PreviewData value)?  $default,){
final _that = this;
switch (_that) {
case _PreviewData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String title,  String description,  String ownerDisplayName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PreviewData() when $default != null:
return $default(_that.title,_that.description,_that.ownerDisplayName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String title,  String description,  String ownerDisplayName)  $default,) {final _that = this;
switch (_that) {
case _PreviewData():
return $default(_that.title,_that.description,_that.ownerDisplayName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String title,  String description,  String ownerDisplayName)?  $default,) {final _that = this;
switch (_that) {
case _PreviewData() when $default != null:
return $default(_that.title,_that.description,_that.ownerDisplayName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PreviewData implements PreviewData {
  const _PreviewData({required this.title, required this.description, required this.ownerDisplayName});
  factory _PreviewData.fromJson(Map<String, dynamic> json) => _$PreviewDataFromJson(json);

@override final  String title;
@override final  String description;
@override final  String ownerDisplayName;

/// Create a copy of PreviewData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PreviewDataCopyWith<_PreviewData> get copyWith => __$PreviewDataCopyWithImpl<_PreviewData>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PreviewDataToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PreviewData&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.ownerDisplayName, ownerDisplayName) || other.ownerDisplayName == ownerDisplayName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,title,description,ownerDisplayName);

@override
String toString() {
  return 'PreviewData(title: $title, description: $description, ownerDisplayName: $ownerDisplayName)';
}


}

/// @nodoc
abstract mixin class _$PreviewDataCopyWith<$Res> implements $PreviewDataCopyWith<$Res> {
  factory _$PreviewDataCopyWith(_PreviewData value, $Res Function(_PreviewData) _then) = __$PreviewDataCopyWithImpl;
@override @useResult
$Res call({
 String title, String description, String ownerDisplayName
});




}
/// @nodoc
class __$PreviewDataCopyWithImpl<$Res>
    implements _$PreviewDataCopyWith<$Res> {
  __$PreviewDataCopyWithImpl(this._self, this._then);

  final _PreviewData _self;
  final $Res Function(_PreviewData) _then;

/// Create a copy of PreviewData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = null,Object? description = null,Object? ownerDisplayName = null,}) {
  return _then(_PreviewData(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,ownerDisplayName: null == ownerDisplayName ? _self.ownerDisplayName : ownerDisplayName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
