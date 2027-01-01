// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'add_model_provider_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AddModelProviderModel {

 String? get name; String? get modelId; String? get key; String? get url; bool get useOpenRouterOAuth; ModelProviderAuthMode get authMode; bool get isTestingConnection; bool get isConnectionVerified; int get verifiedModelCount;
/// Create a copy of AddModelProviderModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddModelProviderModelCopyWith<AddModelProviderModel> get copyWith => _$AddModelProviderModelCopyWithImpl<AddModelProviderModel>(this as AddModelProviderModel, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AddModelProviderModel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddModelProviderModel&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.modelId, _this.modelId) || other.modelId == _this.modelId)&&(identical(other.key, _this.key) || other.key == _this.key)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.useOpenRouterOAuth, _this.useOpenRouterOAuth) || other.useOpenRouterOAuth == _this.useOpenRouterOAuth)&&(identical(other.authMode, _this.authMode) || other.authMode == _this.authMode)&&(identical(other.isTestingConnection, _this.isTestingConnection) || other.isTestingConnection == _this.isTestingConnection)&&(identical(other.isConnectionVerified, _this.isConnectionVerified) || other.isConnectionVerified == _this.isConnectionVerified)&&(identical(other.verifiedModelCount, _this.verifiedModelCount) || other.verifiedModelCount == _this.verifiedModelCount));
}


@override
int get hashCode {
  final _this = this as AddModelProviderModel;
  return Object.hash(runtimeType,_this.name,_this.modelId,_this.key,_this.url,_this.useOpenRouterOAuth,_this.authMode,_this.isTestingConnection,_this.isConnectionVerified,_this.verifiedModelCount);
}



}

/// @nodoc
abstract mixin class $AddModelProviderModelCopyWith<$Res>  {
  factory $AddModelProviderModelCopyWith(AddModelProviderModel value, $Res Function(AddModelProviderModel) _then) = _$AddModelProviderModelCopyWithImpl;
@useResult
$Res call({
 String? name, String? modelId, String? key, String? url, bool useOpenRouterOAuth, ModelProviderAuthMode authMode, bool isTestingConnection, bool isConnectionVerified, int verifiedModelCount
});




}
/// @nodoc
class _$AddModelProviderModelCopyWithImpl<$Res>
    implements $AddModelProviderModelCopyWith<$Res> {
  _$AddModelProviderModelCopyWithImpl(this._self, this._then);

  final AddModelProviderModel _self;
  final $Res Function(AddModelProviderModel) _then;

/// Create a copy of AddModelProviderModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = freezed,Object? modelId = freezed,Object? key = freezed,Object? url = freezed,Object? useOpenRouterOAuth = null,Object? authMode = null,Object? isTestingConnection = null,Object? isConnectionVerified = null,Object? verifiedModelCount = null,}) {
  return _then(AddModelProviderModel(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,modelId: freezed == modelId ? _self.modelId : modelId // ignore: cast_nullable_to_non_nullable
as String?,key: freezed == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String?,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,useOpenRouterOAuth: null == useOpenRouterOAuth ? _self.useOpenRouterOAuth : useOpenRouterOAuth // ignore: cast_nullable_to_non_nullable
as bool,authMode: null == authMode ? _self.authMode : authMode // ignore: cast_nullable_to_non_nullable
as ModelProviderAuthMode,isTestingConnection: null == isTestingConnection ? _self.isTestingConnection : isTestingConnection // ignore: cast_nullable_to_non_nullable
as bool,isConnectionVerified: null == isConnectionVerified ? _self.isConnectionVerified : isConnectionVerified // ignore: cast_nullable_to_non_nullable
as bool,verifiedModelCount: null == verifiedModelCount ? _self.verifiedModelCount : verifiedModelCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [AddModelProviderModel].
extension AddModelProviderModelPatterns on AddModelProviderModel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddModelProviderModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddModelProviderModel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddModelProviderModel value)  $default,){
final _that = this;
switch (_that) {
case _AddModelProviderModel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddModelProviderModel value)?  $default,){
final _that = this;
switch (_that) {
case _AddModelProviderModel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? name,  String? modelId,  String? key,  String? url,  bool useOpenRouterOAuth,  ModelProviderAuthMode authMode,  bool isTestingConnection,  bool isConnectionVerified,  int verifiedModelCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddModelProviderModel() when $default != null:
return $default(_that.name,_that.modelId,_that.key,_that.url,_that.useOpenRouterOAuth,_that.authMode,_that.isTestingConnection,_that.isConnectionVerified,_that.verifiedModelCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? name,  String? modelId,  String? key,  String? url,  bool useOpenRouterOAuth,  ModelProviderAuthMode authMode,  bool isTestingConnection,  bool isConnectionVerified,  int verifiedModelCount)  $default,) {final _that = this;
switch (_that) {
case _AddModelProviderModel():
return $default(_that.name,_that.modelId,_that.key,_that.url,_that.useOpenRouterOAuth,_that.authMode,_that.isTestingConnection,_that.isConnectionVerified,_that.verifiedModelCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? name,  String? modelId,  String? key,  String? url,  bool useOpenRouterOAuth,  ModelProviderAuthMode authMode,  bool isTestingConnection,  bool isConnectionVerified,  int verifiedModelCount)?  $default,) {final _that = this;
switch (_that) {
case _AddModelProviderModel() when $default != null:
return $default(_that.name,_that.modelId,_that.key,_that.url,_that.useOpenRouterOAuth,_that.authMode,_that.isTestingConnection,_that.isConnectionVerified,_that.verifiedModelCount);case _:
  return null;

}
}

}

/// @nodoc


class _AddModelProviderModel extends AddModelProviderModel {
  const _AddModelProviderModel({this.name, this.modelId, this.key, this.url, this.useOpenRouterOAuth = false, this.authMode = ModelProviderAuthMode.apiKey, this.isTestingConnection = false, this.isConnectionVerified = false, this.verifiedModelCount = 0}): super._();
  

@override final  String? name;
@override final  String? modelId;
@override final  String? key;
@override final  String? url;
@override@JsonKey() final  bool useOpenRouterOAuth;
@override@JsonKey() final  ModelProviderAuthMode authMode;
@override@JsonKey() final  bool isTestingConnection;
@override@JsonKey() final  bool isConnectionVerified;
@override@JsonKey() final  int verifiedModelCount;

/// Create a copy of AddModelProviderModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddModelProviderModelCopyWith<_AddModelProviderModel> get copyWith => __$AddModelProviderModelCopyWithImpl<_AddModelProviderModel>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddModelProviderModel&&(identical(other.name, name) || other.name == name)&&(identical(other.modelId, modelId) || other.modelId == modelId)&&(identical(other.key, key) || other.key == key)&&(identical(other.url, url) || other.url == url)&&(identical(other.useOpenRouterOAuth, useOpenRouterOAuth) || other.useOpenRouterOAuth == useOpenRouterOAuth)&&(identical(other.authMode, authMode) || other.authMode == authMode)&&(identical(other.isTestingConnection, isTestingConnection) || other.isTestingConnection == isTestingConnection)&&(identical(other.isConnectionVerified, isConnectionVerified) || other.isConnectionVerified == isConnectionVerified)&&(identical(other.verifiedModelCount, verifiedModelCount) || other.verifiedModelCount == verifiedModelCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,modelId,key,url,useOpenRouterOAuth,authMode,isTestingConnection,isConnectionVerified,verifiedModelCount);
}



}

/// @nodoc
abstract mixin class _$AddModelProviderModelCopyWith<$Res> implements $AddModelProviderModelCopyWith<$Res> {
  factory _$AddModelProviderModelCopyWith(_AddModelProviderModel value, $Res Function(_AddModelProviderModel) _then) = __$AddModelProviderModelCopyWithImpl;
@override @useResult
$Res call({
 String? name, String? modelId, String? key, String? url, bool useOpenRouterOAuth, ModelProviderAuthMode authMode, bool isTestingConnection, bool isConnectionVerified, int verifiedModelCount
});




}
/// @nodoc
class __$AddModelProviderModelCopyWithImpl<$Res>
    implements _$AddModelProviderModelCopyWith<$Res> {
  __$AddModelProviderModelCopyWithImpl(this._self, this._then);

  final _AddModelProviderModel _self;
  final $Res Function(_AddModelProviderModel) _then;

/// Create a copy of AddModelProviderModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = freezed,Object? modelId = freezed,Object? key = freezed,Object? url = freezed,Object? useOpenRouterOAuth = null,Object? authMode = null,Object? isTestingConnection = null,Object? isConnectionVerified = null,Object? verifiedModelCount = null,}) {
  return _then(_AddModelProviderModel(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,modelId: freezed == modelId ? _self.modelId : modelId // ignore: cast_nullable_to_non_nullable
as String?,key: freezed == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String?,url: freezed == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String?,useOpenRouterOAuth: null == useOpenRouterOAuth ? _self.useOpenRouterOAuth : useOpenRouterOAuth // ignore: cast_nullable_to_non_nullable
as bool,authMode: null == authMode ? _self.authMode : authMode // ignore: cast_nullable_to_non_nullable
as ModelProviderAuthMode,isTestingConnection: null == isTestingConnection ? _self.isTestingConnection : isTestingConnection // ignore: cast_nullable_to_non_nullable
as bool,isConnectionVerified: null == isConnectionVerified ? _self.isConnectionVerified : isConnectionVerified // ignore: cast_nullable_to_non_nullable
as bool,verifiedModelCount: null == verifiedModelCount ? _self.verifiedModelCount : verifiedModelCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
