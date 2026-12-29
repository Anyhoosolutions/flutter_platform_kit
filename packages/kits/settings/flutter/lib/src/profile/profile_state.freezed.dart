// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'profile_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProfileState {

 bool get isLoading; bool get isSaving; String get displayName; String get photoUrl; String get email; bool get emailVerified; bool get isPrivateRelay; bool get isAnonymous; bool get hasPasswordProvider; List<String> get providerIds; ProfileNotice? get notice; ProfileError? get error;
/// Create a copy of ProfileState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProfileStateCopyWith<ProfileState> get copyWith => _$ProfileStateCopyWithImpl<ProfileState>(this as ProfileState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProfileState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isSaving, isSaving) || other.isSaving == isSaving)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.email, email) || other.email == email)&&(identical(other.emailVerified, emailVerified) || other.emailVerified == emailVerified)&&(identical(other.isPrivateRelay, isPrivateRelay) || other.isPrivateRelay == isPrivateRelay)&&(identical(other.isAnonymous, isAnonymous) || other.isAnonymous == isAnonymous)&&(identical(other.hasPasswordProvider, hasPasswordProvider) || other.hasPasswordProvider == hasPasswordProvider)&&const DeepCollectionEquality().equals(other.providerIds, providerIds)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,isSaving,displayName,photoUrl,email,emailVerified,isPrivateRelay,isAnonymous,hasPasswordProvider,const DeepCollectionEquality().hash(providerIds),notice,error);

@override
String toString() {
  return 'ProfileState(isLoading: $isLoading, isSaving: $isSaving, displayName: $displayName, photoUrl: $photoUrl, email: $email, emailVerified: $emailVerified, isPrivateRelay: $isPrivateRelay, isAnonymous: $isAnonymous, hasPasswordProvider: $hasPasswordProvider, providerIds: $providerIds, notice: $notice, error: $error)';
}


}

/// @nodoc
abstract mixin class $ProfileStateCopyWith<$Res>  {
  factory $ProfileStateCopyWith(ProfileState value, $Res Function(ProfileState) _then) = _$ProfileStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, bool isSaving, String displayName, String photoUrl, String email, bool emailVerified, bool isPrivateRelay, bool isAnonymous, bool hasPasswordProvider, List<String> providerIds, ProfileNotice? notice, ProfileError? error
});




}
/// @nodoc
class _$ProfileStateCopyWithImpl<$Res>
    implements $ProfileStateCopyWith<$Res> {
  _$ProfileStateCopyWithImpl(this._self, this._then);

  final ProfileState _self;
  final $Res Function(ProfileState) _then;

/// Create a copy of ProfileState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? isSaving = null,Object? displayName = null,Object? photoUrl = null,Object? email = null,Object? emailVerified = null,Object? isPrivateRelay = null,Object? isAnonymous = null,Object? hasPasswordProvider = null,Object? providerIds = null,Object? notice = freezed,Object? error = freezed,}) {
  return _then(_self.copyWith(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isSaving: null == isSaving ? _self.isSaving : isSaving // ignore: cast_nullable_to_non_nullable
as bool,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,photoUrl: null == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,emailVerified: null == emailVerified ? _self.emailVerified : emailVerified // ignore: cast_nullable_to_non_nullable
as bool,isPrivateRelay: null == isPrivateRelay ? _self.isPrivateRelay : isPrivateRelay // ignore: cast_nullable_to_non_nullable
as bool,isAnonymous: null == isAnonymous ? _self.isAnonymous : isAnonymous // ignore: cast_nullable_to_non_nullable
as bool,hasPasswordProvider: null == hasPasswordProvider ? _self.hasPasswordProvider : hasPasswordProvider // ignore: cast_nullable_to_non_nullable
as bool,providerIds: null == providerIds ? _self.providerIds : providerIds // ignore: cast_nullable_to_non_nullable
as List<String>,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ProfileNotice?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as ProfileError?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProfileState].
extension ProfileStatePatterns on ProfileState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProfileState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProfileState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProfileState value)  $default,){
final _that = this;
switch (_that) {
case _ProfileState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProfileState value)?  $default,){
final _that = this;
switch (_that) {
case _ProfileState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  bool isSaving,  String displayName,  String photoUrl,  String email,  bool emailVerified,  bool isPrivateRelay,  bool isAnonymous,  bool hasPasswordProvider,  List<String> providerIds,  ProfileNotice? notice,  ProfileError? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProfileState() when $default != null:
return $default(_that.isLoading,_that.isSaving,_that.displayName,_that.photoUrl,_that.email,_that.emailVerified,_that.isPrivateRelay,_that.isAnonymous,_that.hasPasswordProvider,_that.providerIds,_that.notice,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  bool isSaving,  String displayName,  String photoUrl,  String email,  bool emailVerified,  bool isPrivateRelay,  bool isAnonymous,  bool hasPasswordProvider,  List<String> providerIds,  ProfileNotice? notice,  ProfileError? error)  $default,) {final _that = this;
switch (_that) {
case _ProfileState():
return $default(_that.isLoading,_that.isSaving,_that.displayName,_that.photoUrl,_that.email,_that.emailVerified,_that.isPrivateRelay,_that.isAnonymous,_that.hasPasswordProvider,_that.providerIds,_that.notice,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  bool isSaving,  String displayName,  String photoUrl,  String email,  bool emailVerified,  bool isPrivateRelay,  bool isAnonymous,  bool hasPasswordProvider,  List<String> providerIds,  ProfileNotice? notice,  ProfileError? error)?  $default,) {final _that = this;
switch (_that) {
case _ProfileState() when $default != null:
return $default(_that.isLoading,_that.isSaving,_that.displayName,_that.photoUrl,_that.email,_that.emailVerified,_that.isPrivateRelay,_that.isAnonymous,_that.hasPasswordProvider,_that.providerIds,_that.notice,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _ProfileState extends ProfileState {
  const _ProfileState({this.isLoading = true, this.isSaving = false, this.displayName = '', this.photoUrl = '', this.email = '', this.emailVerified = false, this.isPrivateRelay = false, this.isAnonymous = false, this.hasPasswordProvider = false, final  List<String> providerIds = const <String>[], this.notice, this.error}): _providerIds = providerIds,super._();
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  bool isSaving;
@override@JsonKey() final  String displayName;
@override@JsonKey() final  String photoUrl;
@override@JsonKey() final  String email;
@override@JsonKey() final  bool emailVerified;
@override@JsonKey() final  bool isPrivateRelay;
@override@JsonKey() final  bool isAnonymous;
@override@JsonKey() final  bool hasPasswordProvider;
 final  List<String> _providerIds;
@override@JsonKey() List<String> get providerIds {
  if (_providerIds is EqualUnmodifiableListView) return _providerIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_providerIds);
}

@override final  ProfileNotice? notice;
@override final  ProfileError? error;

/// Create a copy of ProfileState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProfileStateCopyWith<_ProfileState> get copyWith => __$ProfileStateCopyWithImpl<_ProfileState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProfileState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.isSaving, isSaving) || other.isSaving == isSaving)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.email, email) || other.email == email)&&(identical(other.emailVerified, emailVerified) || other.emailVerified == emailVerified)&&(identical(other.isPrivateRelay, isPrivateRelay) || other.isPrivateRelay == isPrivateRelay)&&(identical(other.isAnonymous, isAnonymous) || other.isAnonymous == isAnonymous)&&(identical(other.hasPasswordProvider, hasPasswordProvider) || other.hasPasswordProvider == hasPasswordProvider)&&const DeepCollectionEquality().equals(other._providerIds, _providerIds)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,isSaving,displayName,photoUrl,email,emailVerified,isPrivateRelay,isAnonymous,hasPasswordProvider,const DeepCollectionEquality().hash(_providerIds),notice,error);

@override
String toString() {
  return 'ProfileState(isLoading: $isLoading, isSaving: $isSaving, displayName: $displayName, photoUrl: $photoUrl, email: $email, emailVerified: $emailVerified, isPrivateRelay: $isPrivateRelay, isAnonymous: $isAnonymous, hasPasswordProvider: $hasPasswordProvider, providerIds: $providerIds, notice: $notice, error: $error)';
}


}

/// @nodoc
abstract mixin class _$ProfileStateCopyWith<$Res> implements $ProfileStateCopyWith<$Res> {
  factory _$ProfileStateCopyWith(_ProfileState value, $Res Function(_ProfileState) _then) = __$ProfileStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, bool isSaving, String displayName, String photoUrl, String email, bool emailVerified, bool isPrivateRelay, bool isAnonymous, bool hasPasswordProvider, List<String> providerIds, ProfileNotice? notice, ProfileError? error
});




}
/// @nodoc
class __$ProfileStateCopyWithImpl<$Res>
    implements _$ProfileStateCopyWith<$Res> {
  __$ProfileStateCopyWithImpl(this._self, this._then);

  final _ProfileState _self;
  final $Res Function(_ProfileState) _then;

/// Create a copy of ProfileState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? isSaving = null,Object? displayName = null,Object? photoUrl = null,Object? email = null,Object? emailVerified = null,Object? isPrivateRelay = null,Object? isAnonymous = null,Object? hasPasswordProvider = null,Object? providerIds = null,Object? notice = freezed,Object? error = freezed,}) {
  return _then(_ProfileState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,isSaving: null == isSaving ? _self.isSaving : isSaving // ignore: cast_nullable_to_non_nullable
as bool,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,photoUrl: null == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,emailVerified: null == emailVerified ? _self.emailVerified : emailVerified // ignore: cast_nullable_to_non_nullable
as bool,isPrivateRelay: null == isPrivateRelay ? _self.isPrivateRelay : isPrivateRelay // ignore: cast_nullable_to_non_nullable
as bool,isAnonymous: null == isAnonymous ? _self.isAnonymous : isAnonymous // ignore: cast_nullable_to_non_nullable
as bool,hasPasswordProvider: null == hasPasswordProvider ? _self.hasPasswordProvider : hasPasswordProvider // ignore: cast_nullable_to_non_nullable
as bool,providerIds: null == providerIds ? _self._providerIds : providerIds // ignore: cast_nullable_to_non_nullable
as List<String>,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ProfileNotice?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as ProfileError?,
  ));
}


}

// dart format on
