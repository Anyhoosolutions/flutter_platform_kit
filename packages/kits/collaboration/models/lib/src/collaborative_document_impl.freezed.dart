// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'collaborative_document_impl.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CollaborativeDocumentImpl {

 String get id; UserId get ownerId; String get title; String? get description; String get ownerName; String get collection; List<UserId> get accessIds;
/// Create a copy of CollaborativeDocumentImpl
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CollaborativeDocumentImplCopyWith<CollaborativeDocumentImpl> get copyWith => _$CollaborativeDocumentImplCopyWithImpl<CollaborativeDocumentImpl>(this as CollaborativeDocumentImpl, _$identity);

  /// Serializes this CollaborativeDocumentImpl to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CollaborativeDocumentImpl&&(identical(other.id, id) || other.id == id)&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.ownerName, ownerName) || other.ownerName == ownerName)&&(identical(other.collection, collection) || other.collection == collection)&&const DeepCollectionEquality().equals(other.accessIds, accessIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,ownerId,title,description,ownerName,collection,const DeepCollectionEquality().hash(accessIds));

@override
String toString() {
  return 'CollaborativeDocumentImpl(id: $id, ownerId: $ownerId, title: $title, description: $description, ownerName: $ownerName, collection: $collection, accessIds: $accessIds)';
}


}

/// @nodoc
abstract mixin class $CollaborativeDocumentImplCopyWith<$Res>  {
  factory $CollaborativeDocumentImplCopyWith(CollaborativeDocumentImpl value, $Res Function(CollaborativeDocumentImpl) _then) = _$CollaborativeDocumentImplCopyWithImpl;
@useResult
$Res call({
 String id, UserId ownerId, String title, String? description, String ownerName, String collection, List<UserId> accessIds
});




}
/// @nodoc
class _$CollaborativeDocumentImplCopyWithImpl<$Res>
    implements $CollaborativeDocumentImplCopyWith<$Res> {
  _$CollaborativeDocumentImplCopyWithImpl(this._self, this._then);

  final CollaborativeDocumentImpl _self;
  final $Res Function(CollaborativeDocumentImpl) _then;

/// Create a copy of CollaborativeDocumentImpl
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? ownerId = null,Object? title = null,Object? description = freezed,Object? ownerName = null,Object? collection = null,Object? accessIds = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,ownerId: null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UserId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,ownerName: null == ownerName ? _self.ownerName : ownerName // ignore: cast_nullable_to_non_nullable
as String,collection: null == collection ? _self.collection : collection // ignore: cast_nullable_to_non_nullable
as String,accessIds: null == accessIds ? _self.accessIds : accessIds // ignore: cast_nullable_to_non_nullable
as List<UserId>,
  ));
}

}


/// Adds pattern-matching-related methods to [CollaborativeDocumentImpl].
extension CollaborativeDocumentImplPatterns on CollaborativeDocumentImpl {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CollaborativeDocumentImpl value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CollaborativeDocumentImpl() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CollaborativeDocumentImpl value)  $default,){
final _that = this;
switch (_that) {
case _CollaborativeDocumentImpl():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CollaborativeDocumentImpl value)?  $default,){
final _that = this;
switch (_that) {
case _CollaborativeDocumentImpl() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  UserId ownerId,  String title,  String? description,  String ownerName,  String collection,  List<UserId> accessIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CollaborativeDocumentImpl() when $default != null:
return $default(_that.id,_that.ownerId,_that.title,_that.description,_that.ownerName,_that.collection,_that.accessIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  UserId ownerId,  String title,  String? description,  String ownerName,  String collection,  List<UserId> accessIds)  $default,) {final _that = this;
switch (_that) {
case _CollaborativeDocumentImpl():
return $default(_that.id,_that.ownerId,_that.title,_that.description,_that.ownerName,_that.collection,_that.accessIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  UserId ownerId,  String title,  String? description,  String ownerName,  String collection,  List<UserId> accessIds)?  $default,) {final _that = this;
switch (_that) {
case _CollaborativeDocumentImpl() when $default != null:
return $default(_that.id,_that.ownerId,_that.title,_that.description,_that.ownerName,_that.collection,_that.accessIds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CollaborativeDocumentImpl implements CollaborativeDocumentImpl {
  const _CollaborativeDocumentImpl({required this.id, required this.ownerId, required this.title, this.description = null, required this.ownerName, required this.collection, required final  List<UserId> accessIds}): _accessIds = accessIds;
  factory _CollaborativeDocumentImpl.fromJson(Map<String, dynamic> json) => _$CollaborativeDocumentImplFromJson(json);

@override final  String id;
@override final  UserId ownerId;
@override final  String title;
@override@JsonKey() final  String? description;
@override final  String ownerName;
@override final  String collection;
 final  List<UserId> _accessIds;
@override List<UserId> get accessIds {
  if (_accessIds is EqualUnmodifiableListView) return _accessIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_accessIds);
}


/// Create a copy of CollaborativeDocumentImpl
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CollaborativeDocumentImplCopyWith<_CollaborativeDocumentImpl> get copyWith => __$CollaborativeDocumentImplCopyWithImpl<_CollaborativeDocumentImpl>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CollaborativeDocumentImplToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CollaborativeDocumentImpl&&(identical(other.id, id) || other.id == id)&&(identical(other.ownerId, ownerId) || other.ownerId == ownerId)&&(identical(other.title, title) || other.title == title)&&(identical(other.description, description) || other.description == description)&&(identical(other.ownerName, ownerName) || other.ownerName == ownerName)&&(identical(other.collection, collection) || other.collection == collection)&&const DeepCollectionEquality().equals(other._accessIds, _accessIds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,ownerId,title,description,ownerName,collection,const DeepCollectionEquality().hash(_accessIds));

@override
String toString() {
  return 'CollaborativeDocumentImpl(id: $id, ownerId: $ownerId, title: $title, description: $description, ownerName: $ownerName, collection: $collection, accessIds: $accessIds)';
}


}

/// @nodoc
abstract mixin class _$CollaborativeDocumentImplCopyWith<$Res> implements $CollaborativeDocumentImplCopyWith<$Res> {
  factory _$CollaborativeDocumentImplCopyWith(_CollaborativeDocumentImpl value, $Res Function(_CollaborativeDocumentImpl) _then) = __$CollaborativeDocumentImplCopyWithImpl;
@override @useResult
$Res call({
 String id, UserId ownerId, String title, String? description, String ownerName, String collection, List<UserId> accessIds
});




}
/// @nodoc
class __$CollaborativeDocumentImplCopyWithImpl<$Res>
    implements _$CollaborativeDocumentImplCopyWith<$Res> {
  __$CollaborativeDocumentImplCopyWithImpl(this._self, this._then);

  final _CollaborativeDocumentImpl _self;
  final $Res Function(_CollaborativeDocumentImpl) _then;

/// Create a copy of CollaborativeDocumentImpl
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? ownerId = null,Object? title = null,Object? description = freezed,Object? ownerName = null,Object? collection = null,Object? accessIds = null,}) {
  return _then(_CollaborativeDocumentImpl(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,ownerId: null == ownerId ? _self.ownerId : ownerId // ignore: cast_nullable_to_non_nullable
as UserId,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,ownerName: null == ownerName ? _self.ownerName : ownerName // ignore: cast_nullable_to_non_nullable
as String,collection: null == collection ? _self.collection : collection // ignore: cast_nullable_to_non_nullable
as String,accessIds: null == accessIds ? _self._accessIds : accessIds // ignore: cast_nullable_to_non_nullable
as List<UserId>,
  ));
}


}

// dart format on
