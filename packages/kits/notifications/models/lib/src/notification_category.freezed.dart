// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_category.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NotificationCategory {

/// Stable id, stored in preferences and sent with every notification.
/// Never rename one that has shipped.
 String get id;/// Used until the user makes a choice, so adding a category in a later
/// release needs no migration.
 bool get defaultEnabled;/// Android notification channel for this category. Channels cannot be changed
/// after creation, so the app owns the ids.
 String? get channelId;
/// Create a copy of NotificationCategory
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationCategoryCopyWith<NotificationCategory> get copyWith => _$NotificationCategoryCopyWithImpl<NotificationCategory>(this as NotificationCategory, _$identity);

  /// Serializes this NotificationCategory to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationCategory&&(identical(other.id, id) || other.id == id)&&(identical(other.defaultEnabled, defaultEnabled) || other.defaultEnabled == defaultEnabled)&&(identical(other.channelId, channelId) || other.channelId == channelId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,defaultEnabled,channelId);

@override
String toString() {
  return 'NotificationCategory(id: $id, defaultEnabled: $defaultEnabled, channelId: $channelId)';
}


}

/// @nodoc
abstract mixin class $NotificationCategoryCopyWith<$Res>  {
  factory $NotificationCategoryCopyWith(NotificationCategory value, $Res Function(NotificationCategory) _then) = _$NotificationCategoryCopyWithImpl;
@useResult
$Res call({
 String id, bool defaultEnabled, String? channelId
});




}
/// @nodoc
class _$NotificationCategoryCopyWithImpl<$Res>
    implements $NotificationCategoryCopyWith<$Res> {
  _$NotificationCategoryCopyWithImpl(this._self, this._then);

  final NotificationCategory _self;
  final $Res Function(NotificationCategory) _then;

/// Create a copy of NotificationCategory
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? defaultEnabled = null,Object? channelId = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,defaultEnabled: null == defaultEnabled ? _self.defaultEnabled : defaultEnabled // ignore: cast_nullable_to_non_nullable
as bool,channelId: freezed == channelId ? _self.channelId : channelId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [NotificationCategory].
extension NotificationCategoryPatterns on NotificationCategory {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NotificationCategory value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NotificationCategory() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NotificationCategory value)  $default,){
final _that = this;
switch (_that) {
case _NotificationCategory():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NotificationCategory value)?  $default,){
final _that = this;
switch (_that) {
case _NotificationCategory() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  bool defaultEnabled,  String? channelId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NotificationCategory() when $default != null:
return $default(_that.id,_that.defaultEnabled,_that.channelId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  bool defaultEnabled,  String? channelId)  $default,) {final _that = this;
switch (_that) {
case _NotificationCategory():
return $default(_that.id,_that.defaultEnabled,_that.channelId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  bool defaultEnabled,  String? channelId)?  $default,) {final _that = this;
switch (_that) {
case _NotificationCategory() when $default != null:
return $default(_that.id,_that.defaultEnabled,_that.channelId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NotificationCategory implements NotificationCategory {
  const _NotificationCategory({required this.id, this.defaultEnabled = true, this.channelId});
  factory _NotificationCategory.fromJson(Map<String, dynamic> json) => _$NotificationCategoryFromJson(json);

/// Stable id, stored in preferences and sent with every notification.
/// Never rename one that has shipped.
@override final  String id;
/// Used until the user makes a choice, so adding a category in a later
/// release needs no migration.
@override@JsonKey() final  bool defaultEnabled;
/// Android notification channel for this category. Channels cannot be changed
/// after creation, so the app owns the ids.
@override final  String? channelId;

/// Create a copy of NotificationCategory
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificationCategoryCopyWith<_NotificationCategory> get copyWith => __$NotificationCategoryCopyWithImpl<_NotificationCategory>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NotificationCategoryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotificationCategory&&(identical(other.id, id) || other.id == id)&&(identical(other.defaultEnabled, defaultEnabled) || other.defaultEnabled == defaultEnabled)&&(identical(other.channelId, channelId) || other.channelId == channelId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,defaultEnabled,channelId);

@override
String toString() {
  return 'NotificationCategory(id: $id, defaultEnabled: $defaultEnabled, channelId: $channelId)';
}


}

/// @nodoc
abstract mixin class _$NotificationCategoryCopyWith<$Res> implements $NotificationCategoryCopyWith<$Res> {
  factory _$NotificationCategoryCopyWith(_NotificationCategory value, $Res Function(_NotificationCategory) _then) = __$NotificationCategoryCopyWithImpl;
@override @useResult
$Res call({
 String id, bool defaultEnabled, String? channelId
});




}
/// @nodoc
class __$NotificationCategoryCopyWithImpl<$Res>
    implements _$NotificationCategoryCopyWith<$Res> {
  __$NotificationCategoryCopyWithImpl(this._self, this._then);

  final _NotificationCategory _self;
  final $Res Function(_NotificationCategory) _then;

/// Create a copy of NotificationCategory
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? defaultEnabled = null,Object? channelId = freezed,}) {
  return _then(_NotificationCategory(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,defaultEnabled: null == defaultEnabled ? _self.defaultEnabled : defaultEnabled // ignore: cast_nullable_to_non_nullable
as bool,channelId: freezed == channelId ? _self.channelId : channelId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
