// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'breed.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Breed {

 String get id; String get name; String get description; String get temperament; String get lifeSpan; String? get origin; int? get intelligence; int? get adaptability; String? get imageUrl; int? get imageWidth; int? get imageHeight;
/// Create a copy of Breed
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BreedCopyWith<Breed> get copyWith => _$BreedCopyWithImpl<Breed>(this as Breed, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Breed;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Breed&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.temperament, _this.temperament) || other.temperament == _this.temperament)&&(identical(other.lifeSpan, _this.lifeSpan) || other.lifeSpan == _this.lifeSpan)&&(identical(other.origin, _this.origin) || other.origin == _this.origin)&&(identical(other.intelligence, _this.intelligence) || other.intelligence == _this.intelligence)&&(identical(other.adaptability, _this.adaptability) || other.adaptability == _this.adaptability)&&(identical(other.imageUrl, _this.imageUrl) || other.imageUrl == _this.imageUrl)&&(identical(other.imageWidth, _this.imageWidth) || other.imageWidth == _this.imageWidth)&&(identical(other.imageHeight, _this.imageHeight) || other.imageHeight == _this.imageHeight));
}


@override
int get hashCode {
  final _this = this as Breed;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.temperament,_this.lifeSpan,_this.origin,_this.intelligence,_this.adaptability,_this.imageUrl,_this.imageWidth,_this.imageHeight);
}

@override
String toString() {
  final _this = this as Breed;
  return 'Breed(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, temperament: ${_this.temperament}, lifeSpan: ${_this.lifeSpan}, origin: ${_this.origin}, intelligence: ${_this.intelligence}, adaptability: ${_this.adaptability}, imageUrl: ${_this.imageUrl}, imageWidth: ${_this.imageWidth}, imageHeight: ${_this.imageHeight})';
}


}

/// @nodoc
abstract mixin class $BreedCopyWith<$Res>  {
  factory $BreedCopyWith(Breed value, $Res Function(Breed) _then) = _$BreedCopyWithImpl;
@useResult
$Res call({
 String id, String name, String description, String temperament, String lifeSpan, String? origin, int? intelligence, int? adaptability, String? imageUrl, int? imageWidth, int? imageHeight
});




}
/// @nodoc
class _$BreedCopyWithImpl<$Res>
    implements $BreedCopyWith<$Res> {
  _$BreedCopyWithImpl(this._self, this._then);

  final Breed _self;
  final $Res Function(Breed) _then;

/// Create a copy of Breed
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = null,Object? temperament = null,Object? lifeSpan = null,Object? origin = freezed,Object? intelligence = freezed,Object? adaptability = freezed,Object? imageUrl = freezed,Object? imageWidth = freezed,Object? imageHeight = freezed,}) {
  return _then(Breed(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,temperament: null == temperament ? _self.temperament : temperament // ignore: cast_nullable_to_non_nullable
as String,lifeSpan: null == lifeSpan ? _self.lifeSpan : lifeSpan // ignore: cast_nullable_to_non_nullable
as String,origin: freezed == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as String?,intelligence: freezed == intelligence ? _self.intelligence : intelligence // ignore: cast_nullable_to_non_nullable
as int?,adaptability: freezed == adaptability ? _self.adaptability : adaptability // ignore: cast_nullable_to_non_nullable
as int?,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,imageWidth: freezed == imageWidth ? _self.imageWidth : imageWidth // ignore: cast_nullable_to_non_nullable
as int?,imageHeight: freezed == imageHeight ? _self.imageHeight : imageHeight // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [Breed].
extension BreedPatterns on Breed {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Breed value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Breed() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Breed value)  $default,){
final _that = this;
switch (_that) {
case _Breed():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Breed value)?  $default,){
final _that = this;
switch (_that) {
case _Breed() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String description,  String temperament,  String lifeSpan,  String? origin,  int? intelligence,  int? adaptability,  String? imageUrl,  int? imageWidth,  int? imageHeight)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Breed() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.temperament,_that.lifeSpan,_that.origin,_that.intelligence,_that.adaptability,_that.imageUrl,_that.imageWidth,_that.imageHeight);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String description,  String temperament,  String lifeSpan,  String? origin,  int? intelligence,  int? adaptability,  String? imageUrl,  int? imageWidth,  int? imageHeight)  $default,) {final _that = this;
switch (_that) {
case _Breed():
return $default(_that.id,_that.name,_that.description,_that.temperament,_that.lifeSpan,_that.origin,_that.intelligence,_that.adaptability,_that.imageUrl,_that.imageWidth,_that.imageHeight);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String description,  String temperament,  String lifeSpan,  String? origin,  int? intelligence,  int? adaptability,  String? imageUrl,  int? imageWidth,  int? imageHeight)?  $default,) {final _that = this;
switch (_that) {
case _Breed() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.temperament,_that.lifeSpan,_that.origin,_that.intelligence,_that.adaptability,_that.imageUrl,_that.imageWidth,_that.imageHeight);case _:
  return null;

}
}

}

/// @nodoc


class _Breed implements Breed {
  const _Breed({required this.id, required this.name, required this.description, required this.temperament, required this.lifeSpan, this.origin, this.intelligence, this.adaptability, this.imageUrl, this.imageWidth, this.imageHeight});
  

@override final  String id;
@override final  String name;
@override final  String description;
@override final  String temperament;
@override final  String lifeSpan;
@override final  String? origin;
@override final  int? intelligence;
@override final  int? adaptability;
@override final  String? imageUrl;
@override final  int? imageWidth;
@override final  int? imageHeight;

/// Create a copy of Breed
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BreedCopyWith<_Breed> get copyWith => __$BreedCopyWithImpl<_Breed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Breed&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.temperament, temperament) || other.temperament == temperament)&&(identical(other.lifeSpan, lifeSpan) || other.lifeSpan == lifeSpan)&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.intelligence, intelligence) || other.intelligence == intelligence)&&(identical(other.adaptability, adaptability) || other.adaptability == adaptability)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.imageWidth, imageWidth) || other.imageWidth == imageWidth)&&(identical(other.imageHeight, imageHeight) || other.imageHeight == imageHeight));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,description,temperament,lifeSpan,origin,intelligence,adaptability,imageUrl,imageWidth,imageHeight);
}

@override
String toString() {
    return 'Breed(id: $id, name: $name, description: $description, temperament: $temperament, lifeSpan: $lifeSpan, origin: $origin, intelligence: $intelligence, adaptability: $adaptability, imageUrl: $imageUrl, imageWidth: $imageWidth, imageHeight: $imageHeight)';
}


}

/// @nodoc
abstract mixin class _$BreedCopyWith<$Res> implements $BreedCopyWith<$Res> {
  factory _$BreedCopyWith(_Breed value, $Res Function(_Breed) _then) = __$BreedCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String description, String temperament, String lifeSpan, String? origin, int? intelligence, int? adaptability, String? imageUrl, int? imageWidth, int? imageHeight
});




}
/// @nodoc
class __$BreedCopyWithImpl<$Res>
    implements _$BreedCopyWith<$Res> {
  __$BreedCopyWithImpl(this._self, this._then);

  final _Breed _self;
  final $Res Function(_Breed) _then;

/// Create a copy of Breed
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = null,Object? temperament = null,Object? lifeSpan = null,Object? origin = freezed,Object? intelligence = freezed,Object? adaptability = freezed,Object? imageUrl = freezed,Object? imageWidth = freezed,Object? imageHeight = freezed,}) {
  return _then(_Breed(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,temperament: null == temperament ? _self.temperament : temperament // ignore: cast_nullable_to_non_nullable
as String,lifeSpan: null == lifeSpan ? _self.lifeSpan : lifeSpan // ignore: cast_nullable_to_non_nullable
as String,origin: freezed == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as String?,intelligence: freezed == intelligence ? _self.intelligence : intelligence // ignore: cast_nullable_to_non_nullable
as int?,adaptability: freezed == adaptability ? _self.adaptability : adaptability // ignore: cast_nullable_to_non_nullable
as int?,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,imageWidth: freezed == imageWidth ? _self.imageWidth : imageWidth // ignore: cast_nullable_to_non_nullable
as int?,imageHeight: freezed == imageHeight ? _self.imageHeight : imageHeight // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
