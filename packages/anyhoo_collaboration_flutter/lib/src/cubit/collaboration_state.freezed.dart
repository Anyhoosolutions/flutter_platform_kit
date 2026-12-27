// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'collaboration_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CollaborationStateData {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CollaborationStateData);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'CollaborationStateData()';
}


}

/// @nodoc
class $CollaborationStateDataCopyWith<$Res>  {
$CollaborationStateDataCopyWith(CollaborationStateData _, $Res Function(CollaborationStateData) __);
}


/// Adds pattern-matching-related methods to [CollaborationStateData].
extension CollaborationStateDataPatterns on CollaborationStateData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( CollaborationStateDataLoadedItem value)?  loadedItem,TResult Function( CollaborationStateDataCreatingLink value)?  creatingLink,TResult Function( CollaborationStateDataLinkCreated value)?  linkCreated,required TResult orElse(),}){
final _that = this;
switch (_that) {
case CollaborationStateDataLoadedItem() when loadedItem != null:
return loadedItem(_that);case CollaborationStateDataCreatingLink() when creatingLink != null:
return creatingLink(_that);case CollaborationStateDataLinkCreated() when linkCreated != null:
return linkCreated(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( CollaborationStateDataLoadedItem value)  loadedItem,required TResult Function( CollaborationStateDataCreatingLink value)  creatingLink,required TResult Function( CollaborationStateDataLinkCreated value)  linkCreated,}){
final _that = this;
switch (_that) {
case CollaborationStateDataLoadedItem():
return loadedItem(_that);case CollaborationStateDataCreatingLink():
return creatingLink(_that);case CollaborationStateDataLinkCreated():
return linkCreated(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( CollaborationStateDataLoadedItem value)?  loadedItem,TResult? Function( CollaborationStateDataCreatingLink value)?  creatingLink,TResult? Function( CollaborationStateDataLinkCreated value)?  linkCreated,}){
final _that = this;
switch (_that) {
case CollaborationStateDataLoadedItem() when loadedItem != null:
return loadedItem(_that);case CollaborationStateDataCreatingLink() when creatingLink != null:
return creatingLink(_that);case CollaborationStateDataLinkCreated() when linkCreated != null:
return linkCreated(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( CollaborativeDocument document)?  loadedItem,TResult Function( CollaborativeDocument document,  CollaborationRole role)?  creatingLink,TResult Function( String link,  CollaborationAction? action,  CollaborationRole role)?  linkCreated,required TResult orElse(),}) {final _that = this;
switch (_that) {
case CollaborationStateDataLoadedItem() when loadedItem != null:
return loadedItem(_that.document);case CollaborationStateDataCreatingLink() when creatingLink != null:
return creatingLink(_that.document,_that.role);case CollaborationStateDataLinkCreated() when linkCreated != null:
return linkCreated(_that.link,_that.action,_that.role);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( CollaborativeDocument document)  loadedItem,required TResult Function( CollaborativeDocument document,  CollaborationRole role)  creatingLink,required TResult Function( String link,  CollaborationAction? action,  CollaborationRole role)  linkCreated,}) {final _that = this;
switch (_that) {
case CollaborationStateDataLoadedItem():
return loadedItem(_that.document);case CollaborationStateDataCreatingLink():
return creatingLink(_that.document,_that.role);case CollaborationStateDataLinkCreated():
return linkCreated(_that.link,_that.action,_that.role);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( CollaborativeDocument document)?  loadedItem,TResult? Function( CollaborativeDocument document,  CollaborationRole role)?  creatingLink,TResult? Function( String link,  CollaborationAction? action,  CollaborationRole role)?  linkCreated,}) {final _that = this;
switch (_that) {
case CollaborationStateDataLoadedItem() when loadedItem != null:
return loadedItem(_that.document);case CollaborationStateDataCreatingLink() when creatingLink != null:
return creatingLink(_that.document,_that.role);case CollaborationStateDataLinkCreated() when linkCreated != null:
return linkCreated(_that.link,_that.action,_that.role);case _:
  return null;

}
}

}

/// @nodoc


class CollaborationStateDataLoadedItem implements CollaborationStateData {
   CollaborationStateDataLoadedItem(this.document);
  

 final  CollaborativeDocument document;

/// Create a copy of CollaborationStateData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CollaborationStateDataLoadedItemCopyWith<CollaborationStateDataLoadedItem> get copyWith => _$CollaborationStateDataLoadedItemCopyWithImpl<CollaborationStateDataLoadedItem>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CollaborationStateDataLoadedItem&&(identical(other.document, document) || other.document == document));
}


@override
int get hashCode => Object.hash(runtimeType,document);

@override
String toString() {
  return 'CollaborationStateData.loadedItem(document: $document)';
}


}

/// @nodoc
abstract mixin class $CollaborationStateDataLoadedItemCopyWith<$Res> implements $CollaborationStateDataCopyWith<$Res> {
  factory $CollaborationStateDataLoadedItemCopyWith(CollaborationStateDataLoadedItem value, $Res Function(CollaborationStateDataLoadedItem) _then) = _$CollaborationStateDataLoadedItemCopyWithImpl;
@useResult
$Res call({
 CollaborativeDocument document
});




}
/// @nodoc
class _$CollaborationStateDataLoadedItemCopyWithImpl<$Res>
    implements $CollaborationStateDataLoadedItemCopyWith<$Res> {
  _$CollaborationStateDataLoadedItemCopyWithImpl(this._self, this._then);

  final CollaborationStateDataLoadedItem _self;
  final $Res Function(CollaborationStateDataLoadedItem) _then;

/// Create a copy of CollaborationStateData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? document = null,}) {
  return _then(CollaborationStateDataLoadedItem(
null == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as CollaborativeDocument,
  ));
}


}

/// @nodoc


class CollaborationStateDataCreatingLink implements CollaborationStateData {
   CollaborationStateDataCreatingLink(this.document, this.role);
  

 final  CollaborativeDocument document;
 final  CollaborationRole role;

/// Create a copy of CollaborationStateData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CollaborationStateDataCreatingLinkCopyWith<CollaborationStateDataCreatingLink> get copyWith => _$CollaborationStateDataCreatingLinkCopyWithImpl<CollaborationStateDataCreatingLink>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CollaborationStateDataCreatingLink&&(identical(other.document, document) || other.document == document)&&(identical(other.role, role) || other.role == role));
}


@override
int get hashCode => Object.hash(runtimeType,document,role);

@override
String toString() {
  return 'CollaborationStateData.creatingLink(document: $document, role: $role)';
}


}

/// @nodoc
abstract mixin class $CollaborationStateDataCreatingLinkCopyWith<$Res> implements $CollaborationStateDataCopyWith<$Res> {
  factory $CollaborationStateDataCreatingLinkCopyWith(CollaborationStateDataCreatingLink value, $Res Function(CollaborationStateDataCreatingLink) _then) = _$CollaborationStateDataCreatingLinkCopyWithImpl;
@useResult
$Res call({
 CollaborativeDocument document, CollaborationRole role
});




}
/// @nodoc
class _$CollaborationStateDataCreatingLinkCopyWithImpl<$Res>
    implements $CollaborationStateDataCreatingLinkCopyWith<$Res> {
  _$CollaborationStateDataCreatingLinkCopyWithImpl(this._self, this._then);

  final CollaborationStateDataCreatingLink _self;
  final $Res Function(CollaborationStateDataCreatingLink) _then;

/// Create a copy of CollaborationStateData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? document = null,Object? role = null,}) {
  return _then(CollaborationStateDataCreatingLink(
null == document ? _self.document : document // ignore: cast_nullable_to_non_nullable
as CollaborativeDocument,null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as CollaborationRole,
  ));
}


}

/// @nodoc


class CollaborationStateDataLinkCreated implements CollaborationStateData {
   CollaborationStateDataLinkCreated(this.link, this.action, {required this.role});
  

 final  String link;
 final  CollaborationAction? action;
 final  CollaborationRole role;

/// Create a copy of CollaborationStateData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CollaborationStateDataLinkCreatedCopyWith<CollaborationStateDataLinkCreated> get copyWith => _$CollaborationStateDataLinkCreatedCopyWithImpl<CollaborationStateDataLinkCreated>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CollaborationStateDataLinkCreated&&(identical(other.link, link) || other.link == link)&&(identical(other.action, action) || other.action == action)&&(identical(other.role, role) || other.role == role));
}


@override
int get hashCode => Object.hash(runtimeType,link,action,role);

@override
String toString() {
  return 'CollaborationStateData.linkCreated(link: $link, action: $action, role: $role)';
}


}

/// @nodoc
abstract mixin class $CollaborationStateDataLinkCreatedCopyWith<$Res> implements $CollaborationStateDataCopyWith<$Res> {
  factory $CollaborationStateDataLinkCreatedCopyWith(CollaborationStateDataLinkCreated value, $Res Function(CollaborationStateDataLinkCreated) _then) = _$CollaborationStateDataLinkCreatedCopyWithImpl;
@useResult
$Res call({
 String link, CollaborationAction? action, CollaborationRole role
});




}
/// @nodoc
class _$CollaborationStateDataLinkCreatedCopyWithImpl<$Res>
    implements $CollaborationStateDataLinkCreatedCopyWith<$Res> {
  _$CollaborationStateDataLinkCreatedCopyWithImpl(this._self, this._then);

  final CollaborationStateDataLinkCreated _self;
  final $Res Function(CollaborationStateDataLinkCreated) _then;

/// Create a copy of CollaborationStateData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? link = null,Object? action = freezed,Object? role = null,}) {
  return _then(CollaborationStateDataLinkCreated(
null == link ? _self.link : link // ignore: cast_nullable_to_non_nullable
as String,freezed == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as CollaborationAction?,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as CollaborationRole,
  ));
}


}

// dart format on
