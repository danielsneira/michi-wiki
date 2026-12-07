// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'breeds_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BreedsPage {

 List<Breed> get items; int get page; int get limit; int? get totalCount;
/// Create a copy of BreedsPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BreedsPageCopyWith<BreedsPage> get copyWith => _$BreedsPageCopyWithImpl<BreedsPage>(this as BreedsPage, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BreedsPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BreedsPage&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.page, _this.page) || other.page == _this.page)&&(identical(other.limit, _this.limit) || other.limit == _this.limit)&&(identical(other.totalCount, _this.totalCount) || other.totalCount == _this.totalCount));
}


@override
int get hashCode {
  final _this = this as BreedsPage;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.page,_this.limit,_this.totalCount);
}

@override
String toString() {
  final _this = this as BreedsPage;
  return 'BreedsPage(items: ${_this.items}, page: ${_this.page}, limit: ${_this.limit}, totalCount: ${_this.totalCount})';
}


}

/// @nodoc
abstract mixin class $BreedsPageCopyWith<$Res>  {
  factory $BreedsPageCopyWith(BreedsPage value, $Res Function(BreedsPage) _then) = _$BreedsPageCopyWithImpl;
@useResult
$Res call({
 List<Breed> items, int page, int limit, int? totalCount
});




}
/// @nodoc
class _$BreedsPageCopyWithImpl<$Res>
    implements $BreedsPageCopyWith<$Res> {
  _$BreedsPageCopyWithImpl(this._self, this._then);

  final BreedsPage _self;
  final $Res Function(BreedsPage) _then;

/// Create a copy of BreedsPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? page = null,Object? limit = null,Object? totalCount = freezed,}) {
  return _then(BreedsPage(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<Breed>,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int,totalCount: freezed == totalCount ? _self.totalCount : totalCount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [BreedsPage].
extension BreedsPagePatterns on BreedsPage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BreedsPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BreedsPage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BreedsPage value)  $default,){
final _that = this;
switch (_that) {
case _BreedsPage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BreedsPage value)?  $default,){
final _that = this;
switch (_that) {
case _BreedsPage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Breed> items,  int page,  int limit,  int? totalCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BreedsPage() when $default != null:
return $default(_that.items,_that.page,_that.limit,_that.totalCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Breed> items,  int page,  int limit,  int? totalCount)  $default,) {final _that = this;
switch (_that) {
case _BreedsPage():
return $default(_that.items,_that.page,_that.limit,_that.totalCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Breed> items,  int page,  int limit,  int? totalCount)?  $default,) {final _that = this;
switch (_that) {
case _BreedsPage() when $default != null:
return $default(_that.items,_that.page,_that.limit,_that.totalCount);case _:
  return null;

}
}

}

/// @nodoc


class _BreedsPage implements BreedsPage {
  const _BreedsPage({required  List<Breed> items, required this.page, required this.limit, this.totalCount}): _items = items;
  

 final  List<Breed> _items;
@override List<Breed> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override final  int page;
@override final  int limit;
@override final  int? totalCount;

/// Create a copy of BreedsPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BreedsPageCopyWith<_BreedsPage> get copyWith => __$BreedsPageCopyWithImpl<_BreedsPage>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BreedsPage&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.page, page) || other.page == page)&&(identical(other.limit, limit) || other.limit == limit)&&(identical(other.totalCount, totalCount) || other.totalCount == totalCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),page,limit,totalCount);
}

@override
String toString() {
    return 'BreedsPage(items: $items, page: $page, limit: $limit, totalCount: $totalCount)';
}


}

/// @nodoc
abstract mixin class _$BreedsPageCopyWith<$Res> implements $BreedsPageCopyWith<$Res> {
  factory _$BreedsPageCopyWith(_BreedsPage value, $Res Function(_BreedsPage) _then) = __$BreedsPageCopyWithImpl;
@override @useResult
$Res call({
 List<Breed> items, int page, int limit, int? totalCount
});




}
/// @nodoc
class __$BreedsPageCopyWithImpl<$Res>
    implements _$BreedsPageCopyWith<$Res> {
  __$BreedsPageCopyWithImpl(this._self, this._then);

  final _BreedsPage _self;
  final $Res Function(_BreedsPage) _then;

/// Create a copy of BreedsPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? page = null,Object? limit = null,Object? totalCount = freezed,}) {
  return _then(_BreedsPage(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<Breed>,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,limit: null == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int,totalCount: freezed == totalCount ? _self.totalCount : totalCount // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
