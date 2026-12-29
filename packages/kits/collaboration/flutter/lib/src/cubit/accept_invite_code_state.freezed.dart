// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'accept_invite_code_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AcceptInviteCodeStateData {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AcceptInviteCodeStateData);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AcceptInviteCodeStateData()';
}


}

/// @nodoc
class $AcceptInviteCodeStateDataCopyWith<$Res>  {
$AcceptInviteCodeStateDataCopyWith(AcceptInviteCodeStateData _, $Res Function(AcceptInviteCodeStateData) __);
}


/// Adds pattern-matching-related methods to [AcceptInviteCodeStateData].
extension AcceptInviteCodeStateDataPatterns on AcceptInviteCodeStateData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( AcceptInviteCodeInitialStateData value)?  initial,TResult Function( AcceptInviteCodeLoadingStateData value)?  loading,TResult Function( AcceptInviteCodeWaitingForAcceptStateData value)?  waitingForAccept,TResult Function( AcceptInviteCodeLoadedInviteCodeStateData value)?  loadedInviteCode,TResult Function( AcceptInviteCodeInviteAcceptedStateData value)?  inviteAccepted,required TResult orElse(),}){
final _that = this;
switch (_that) {
case AcceptInviteCodeInitialStateData() when initial != null:
return initial(_that);case AcceptInviteCodeLoadingStateData() when loading != null:
return loading(_that);case AcceptInviteCodeWaitingForAcceptStateData() when waitingForAccept != null:
return waitingForAccept(_that);case AcceptInviteCodeLoadedInviteCodeStateData() when loadedInviteCode != null:
return loadedInviteCode(_that);case AcceptInviteCodeInviteAcceptedStateData() when inviteAccepted != null:
return inviteAccepted(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( AcceptInviteCodeInitialStateData value)  initial,required TResult Function( AcceptInviteCodeLoadingStateData value)  loading,required TResult Function( AcceptInviteCodeWaitingForAcceptStateData value)  waitingForAccept,required TResult Function( AcceptInviteCodeLoadedInviteCodeStateData value)  loadedInviteCode,required TResult Function( AcceptInviteCodeInviteAcceptedStateData value)  inviteAccepted,}){
final _that = this;
switch (_that) {
case AcceptInviteCodeInitialStateData():
return initial(_that);case AcceptInviteCodeLoadingStateData():
return loading(_that);case AcceptInviteCodeWaitingForAcceptStateData():
return waitingForAccept(_that);case AcceptInviteCodeLoadedInviteCodeStateData():
return loadedInviteCode(_that);case AcceptInviteCodeInviteAcceptedStateData():
return inviteAccepted(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( AcceptInviteCodeInitialStateData value)?  initial,TResult? Function( AcceptInviteCodeLoadingStateData value)?  loading,TResult? Function( AcceptInviteCodeWaitingForAcceptStateData value)?  waitingForAccept,TResult? Function( AcceptInviteCodeLoadedInviteCodeStateData value)?  loadedInviteCode,TResult? Function( AcceptInviteCodeInviteAcceptedStateData value)?  inviteAccepted,}){
final _that = this;
switch (_that) {
case AcceptInviteCodeInitialStateData() when initial != null:
return initial(_that);case AcceptInviteCodeLoadingStateData() when loading != null:
return loading(_that);case AcceptInviteCodeWaitingForAcceptStateData() when waitingForAccept != null:
return waitingForAccept(_that);case AcceptInviteCodeLoadedInviteCodeStateData() when loadedInviteCode != null:
return loadedInviteCode(_that);case AcceptInviteCodeInviteAcceptedStateData() when inviteAccepted != null:
return inviteAccepted(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  initial,TResult Function()?  loading,TResult Function()?  waitingForAccept,TResult Function( InviteCode inviteCode)?  loadedInviteCode,TResult Function( InviteAcceptance inviteAcceptance,  CollaborationRole role)?  inviteAccepted,required TResult orElse(),}) {final _that = this;
switch (_that) {
case AcceptInviteCodeInitialStateData() when initial != null:
return initial();case AcceptInviteCodeLoadingStateData() when loading != null:
return loading();case AcceptInviteCodeWaitingForAcceptStateData() when waitingForAccept != null:
return waitingForAccept();case AcceptInviteCodeLoadedInviteCodeStateData() when loadedInviteCode != null:
return loadedInviteCode(_that.inviteCode);case AcceptInviteCodeInviteAcceptedStateData() when inviteAccepted != null:
return inviteAccepted(_that.inviteAcceptance,_that.role);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  initial,required TResult Function()  loading,required TResult Function()  waitingForAccept,required TResult Function( InviteCode inviteCode)  loadedInviteCode,required TResult Function( InviteAcceptance inviteAcceptance,  CollaborationRole role)  inviteAccepted,}) {final _that = this;
switch (_that) {
case AcceptInviteCodeInitialStateData():
return initial();case AcceptInviteCodeLoadingStateData():
return loading();case AcceptInviteCodeWaitingForAcceptStateData():
return waitingForAccept();case AcceptInviteCodeLoadedInviteCodeStateData():
return loadedInviteCode(_that.inviteCode);case AcceptInviteCodeInviteAcceptedStateData():
return inviteAccepted(_that.inviteAcceptance,_that.role);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  initial,TResult? Function()?  loading,TResult? Function()?  waitingForAccept,TResult? Function( InviteCode inviteCode)?  loadedInviteCode,TResult? Function( InviteAcceptance inviteAcceptance,  CollaborationRole role)?  inviteAccepted,}) {final _that = this;
switch (_that) {
case AcceptInviteCodeInitialStateData() when initial != null:
return initial();case AcceptInviteCodeLoadingStateData() when loading != null:
return loading();case AcceptInviteCodeWaitingForAcceptStateData() when waitingForAccept != null:
return waitingForAccept();case AcceptInviteCodeLoadedInviteCodeStateData() when loadedInviteCode != null:
return loadedInviteCode(_that.inviteCode);case AcceptInviteCodeInviteAcceptedStateData() when inviteAccepted != null:
return inviteAccepted(_that.inviteAcceptance,_that.role);case _:
  return null;

}
}

}

/// @nodoc


class AcceptInviteCodeInitialStateData implements AcceptInviteCodeStateData {
   AcceptInviteCodeInitialStateData();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AcceptInviteCodeInitialStateData);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AcceptInviteCodeStateData.initial()';
}


}




/// @nodoc


class AcceptInviteCodeLoadingStateData implements AcceptInviteCodeStateData {
   AcceptInviteCodeLoadingStateData();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AcceptInviteCodeLoadingStateData);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AcceptInviteCodeStateData.loading()';
}


}




/// @nodoc


class AcceptInviteCodeWaitingForAcceptStateData implements AcceptInviteCodeStateData {
   AcceptInviteCodeWaitingForAcceptStateData();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AcceptInviteCodeWaitingForAcceptStateData);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'AcceptInviteCodeStateData.waitingForAccept()';
}


}




/// @nodoc


class AcceptInviteCodeLoadedInviteCodeStateData implements AcceptInviteCodeStateData {
   AcceptInviteCodeLoadedInviteCodeStateData(this.inviteCode);
  

 final  InviteCode inviteCode;

/// Create a copy of AcceptInviteCodeStateData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AcceptInviteCodeLoadedInviteCodeStateDataCopyWith<AcceptInviteCodeLoadedInviteCodeStateData> get copyWith => _$AcceptInviteCodeLoadedInviteCodeStateDataCopyWithImpl<AcceptInviteCodeLoadedInviteCodeStateData>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AcceptInviteCodeLoadedInviteCodeStateData&&(identical(other.inviteCode, inviteCode) || other.inviteCode == inviteCode));
}


@override
int get hashCode => Object.hash(runtimeType,inviteCode);

@override
String toString() {
  return 'AcceptInviteCodeStateData.loadedInviteCode(inviteCode: $inviteCode)';
}


}

/// @nodoc
abstract mixin class $AcceptInviteCodeLoadedInviteCodeStateDataCopyWith<$Res> implements $AcceptInviteCodeStateDataCopyWith<$Res> {
  factory $AcceptInviteCodeLoadedInviteCodeStateDataCopyWith(AcceptInviteCodeLoadedInviteCodeStateData value, $Res Function(AcceptInviteCodeLoadedInviteCodeStateData) _then) = _$AcceptInviteCodeLoadedInviteCodeStateDataCopyWithImpl;
@useResult
$Res call({
 InviteCode inviteCode
});


$InviteCodeCopyWith<$Res> get inviteCode;

}
/// @nodoc
class _$AcceptInviteCodeLoadedInviteCodeStateDataCopyWithImpl<$Res>
    implements $AcceptInviteCodeLoadedInviteCodeStateDataCopyWith<$Res> {
  _$AcceptInviteCodeLoadedInviteCodeStateDataCopyWithImpl(this._self, this._then);

  final AcceptInviteCodeLoadedInviteCodeStateData _self;
  final $Res Function(AcceptInviteCodeLoadedInviteCodeStateData) _then;

/// Create a copy of AcceptInviteCodeStateData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? inviteCode = null,}) {
  return _then(AcceptInviteCodeLoadedInviteCodeStateData(
null == inviteCode ? _self.inviteCode : inviteCode // ignore: cast_nullable_to_non_nullable
as InviteCode,
  ));
}

/// Create a copy of AcceptInviteCodeStateData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InviteCodeCopyWith<$Res> get inviteCode {
  
  return $InviteCodeCopyWith<$Res>(_self.inviteCode, (value) {
    return _then(_self.copyWith(inviteCode: value));
  });
}
}

/// @nodoc


class AcceptInviteCodeInviteAcceptedStateData implements AcceptInviteCodeStateData {
   AcceptInviteCodeInviteAcceptedStateData(this.inviteAcceptance, {required this.role});
  

 final  InviteAcceptance inviteAcceptance;
 final  CollaborationRole role;

/// Create a copy of AcceptInviteCodeStateData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AcceptInviteCodeInviteAcceptedStateDataCopyWith<AcceptInviteCodeInviteAcceptedStateData> get copyWith => _$AcceptInviteCodeInviteAcceptedStateDataCopyWithImpl<AcceptInviteCodeInviteAcceptedStateData>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AcceptInviteCodeInviteAcceptedStateData&&(identical(other.inviteAcceptance, inviteAcceptance) || other.inviteAcceptance == inviteAcceptance)&&(identical(other.role, role) || other.role == role));
}


@override
int get hashCode => Object.hash(runtimeType,inviteAcceptance,role);

@override
String toString() {
  return 'AcceptInviteCodeStateData.inviteAccepted(inviteAcceptance: $inviteAcceptance, role: $role)';
}


}

/// @nodoc
abstract mixin class $AcceptInviteCodeInviteAcceptedStateDataCopyWith<$Res> implements $AcceptInviteCodeStateDataCopyWith<$Res> {
  factory $AcceptInviteCodeInviteAcceptedStateDataCopyWith(AcceptInviteCodeInviteAcceptedStateData value, $Res Function(AcceptInviteCodeInviteAcceptedStateData) _then) = _$AcceptInviteCodeInviteAcceptedStateDataCopyWithImpl;
@useResult
$Res call({
 InviteAcceptance inviteAcceptance, CollaborationRole role
});


$InviteAcceptanceCopyWith<$Res> get inviteAcceptance;

}
/// @nodoc
class _$AcceptInviteCodeInviteAcceptedStateDataCopyWithImpl<$Res>
    implements $AcceptInviteCodeInviteAcceptedStateDataCopyWith<$Res> {
  _$AcceptInviteCodeInviteAcceptedStateDataCopyWithImpl(this._self, this._then);

  final AcceptInviteCodeInviteAcceptedStateData _self;
  final $Res Function(AcceptInviteCodeInviteAcceptedStateData) _then;

/// Create a copy of AcceptInviteCodeStateData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? inviteAcceptance = null,Object? role = null,}) {
  return _then(AcceptInviteCodeInviteAcceptedStateData(
null == inviteAcceptance ? _self.inviteAcceptance : inviteAcceptance // ignore: cast_nullable_to_non_nullable
as InviteAcceptance,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as CollaborationRole,
  ));
}

/// Create a copy of AcceptInviteCodeStateData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InviteAcceptanceCopyWith<$Res> get inviteAcceptance {
  
  return $InviteAcceptanceCopyWith<$Res>(_self.inviteAcceptance, (value) {
    return _then(_self.copyWith(inviteAcceptance: value));
  });
}
}

// dart format on
