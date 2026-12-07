// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'breeds_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BreedsState {

 List<Breed> get items; int get page; bool get hasMore; bool get isLoadingMore; String get query; AppException? get loadMoreError;
/// Create a copy of BreedsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BreedsStateCopyWith<BreedsState> get copyWith => _$BreedsStateCopyWithImpl<BreedsState>(this as BreedsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BreedsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BreedsState&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.page, _this.page) || other.page == _this.page)&&(identical(other.hasMore, _this.hasMore) || other.hasMore == _this.hasMore)&&(identical(other.isLoadingMore, _this.isLoadingMore) || other.isLoadingMore == _this.isLoadingMore)&&(identical(other.query, _this.query) || other.query == _this.query)&&(identical(other.loadMoreError, _this.loadMoreError) || other.loadMoreError == _this.loadMoreError));
}


@override
int get hashCode {
  final _this = this as BreedsState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.page,_this.hasMore,_this.isLoadingMore,_this.query,_this.loadMoreError);
}

@override
String toString() {
  final _this = this as BreedsState;
  return 'BreedsState(items: ${_this.items}, page: ${_this.page}, hasMore: ${_this.hasMore}, isLoadingMore: ${_this.isLoadingMore}, query: ${_this.query}, loadMoreError: ${_this.loadMoreError})';
}


}

/// @nodoc
abstract mixin class $BreedsStateCopyWith<$Res>  {
  factory $BreedsStateCopyWith(BreedsState value, $Res Function(BreedsState) _then) = _$BreedsStateCopyWithImpl;
@useResult
$Res call({
 List<Breed> items, int page, bool hasMore, bool isLoadingMore, String query, AppException? loadMoreError
});




}
/// @nodoc
class _$BreedsStateCopyWithImpl<$Res>
    implements $BreedsStateCopyWith<$Res> {
  _$BreedsStateCopyWithImpl(this._self, this._then);

  final BreedsState _self;
  final $Res Function(BreedsState) _then;

/// Create a copy of BreedsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? page = null,Object? hasMore = null,Object? isLoadingMore = null,Object? query = null,Object? loadMoreError = freezed,}) {
  return _then(BreedsState(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<Breed>,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,isLoadingMore: null == isLoadingMore ? _self.isLoadingMore : isLoadingMore // ignore: cast_nullable_to_non_nullable
as bool,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,loadMoreError: freezed == loadMoreError ? _self.loadMoreError : loadMoreError // ignore: cast_nullable_to_non_nullable
as AppException?,
  ));
}

}


/// Adds pattern-matching-related methods to [BreedsState].
extension BreedsStatePatterns on BreedsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BreedsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BreedsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BreedsState value)  $default,){
final _that = this;
switch (_that) {
case _BreedsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BreedsState value)?  $default,){
final _that = this;
switch (_that) {
case _BreedsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<Breed> items,  int page,  bool hasMore,  bool isLoadingMore,  String query,  AppException? loadMoreError)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BreedsState() when $default != null:
return $default(_that.items,_that.page,_that.hasMore,_that.isLoadingMore,_that.query,_that.loadMoreError);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<Breed> items,  int page,  bool hasMore,  bool isLoadingMore,  String query,  AppException? loadMoreError)  $default,) {final _that = this;
switch (_that) {
case _BreedsState():
return $default(_that.items,_that.page,_that.hasMore,_that.isLoadingMore,_that.query,_that.loadMoreError);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<Breed> items,  int page,  bool hasMore,  bool isLoadingMore,  String query,  AppException? loadMoreError)?  $default,) {final _that = this;
switch (_that) {
case _BreedsState() when $default != null:
return $default(_that.items,_that.page,_that.hasMore,_that.isLoadingMore,_that.query,_that.loadMoreError);case _:
  return null;

}
}

}

/// @nodoc


class _BreedsState implements BreedsState {
  const _BreedsState({ List<Breed> items = const <Breed>[], this.page = 0, this.hasMore = true, this.isLoadingMore = false, this.query = '', this.loadMoreError}): _items = items;
  

 final  List<Breed> _items;
@override@JsonKey() List<Breed> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override@JsonKey() final  int page;
@override@JsonKey() final  bool hasMore;
@override@JsonKey() final  bool isLoadingMore;
@override@JsonKey() final  String query;
@override final  AppException? loadMoreError;

/// Create a copy of BreedsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BreedsStateCopyWith<_BreedsState> get copyWith => __$BreedsStateCopyWithImpl<_BreedsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BreedsState&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.page, page) || other.page == page)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore)&&(identical(other.isLoadingMore, isLoadingMore) || other.isLoadingMore == isLoadingMore)&&(identical(other.query, query) || other.query == query)&&(identical(other.loadMoreError, loadMoreError) || other.loadMoreError == loadMoreError));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),page,hasMore,isLoadingMore,query,loadMoreError);
}

@override
String toString() {
    return 'BreedsState(items: $items, page: $page, hasMore: $hasMore, isLoadingMore: $isLoadingMore, query: $query, loadMoreError: $loadMoreError)';
}


}

/// @nodoc
abstract mixin class _$BreedsStateCopyWith<$Res> implements $BreedsStateCopyWith<$Res> {
  factory _$BreedsStateCopyWith(_BreedsState value, $Res Function(_BreedsState) _then) = __$BreedsStateCopyWithImpl;
@override @useResult
$Res call({
 List<Breed> items, int page, bool hasMore, bool isLoadingMore, String query, AppException? loadMoreError
});




}
/// @nodoc
class __$BreedsStateCopyWithImpl<$Res>
    implements _$BreedsStateCopyWith<$Res> {
  __$BreedsStateCopyWithImpl(this._self, this._then);

  final _BreedsState _self;
  final $Res Function(_BreedsState) _then;

/// Create a copy of BreedsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? page = null,Object? hasMore = null,Object? isLoadingMore = null,Object? query = null,Object? loadMoreError = freezed,}) {
  return _then(_BreedsState(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<Breed>,page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as int,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,isLoadingMore: null == isLoadingMore ? _self.isLoadingMore : isLoadingMore // ignore: cast_nullable_to_non_nullable
as bool,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,loadMoreError: freezed == loadMoreError ? _self.loadMoreError : loadMoreError // ignore: cast_nullable_to_non_nullable
as AppException?,
  ));
}


}

// dart format on
