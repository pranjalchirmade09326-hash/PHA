// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'health_record_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ExtractedBiomarker {

 String get id; String get name; String get value; String get unit; String get code; String get codeSystem; BiomarkerFlag get flag; String? get referenceRange; double? get mgDlBaseline; String? get conversionKind;
/// Create a copy of ExtractedBiomarker
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExtractedBiomarkerCopyWith<ExtractedBiomarker> get copyWith => _$ExtractedBiomarkerCopyWithImpl<ExtractedBiomarker>(this as ExtractedBiomarker, _$identity);

  /// Serializes this ExtractedBiomarker to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ExtractedBiomarker;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExtractedBiomarker&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.value, _this.value) || other.value == _this.value)&&(identical(other.unit, _this.unit) || other.unit == _this.unit)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.codeSystem, _this.codeSystem) || other.codeSystem == _this.codeSystem)&&(identical(other.flag, _this.flag) || other.flag == _this.flag)&&(identical(other.referenceRange, _this.referenceRange) || other.referenceRange == _this.referenceRange)&&(identical(other.mgDlBaseline, _this.mgDlBaseline) || other.mgDlBaseline == _this.mgDlBaseline)&&(identical(other.conversionKind, _this.conversionKind) || other.conversionKind == _this.conversionKind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ExtractedBiomarker;
  return Object.hash(runtimeType,_this.id,_this.name,_this.value,_this.unit,_this.code,_this.codeSystem,_this.flag,_this.referenceRange,_this.mgDlBaseline,_this.conversionKind);
}

@override
String toString() {
  final _this = this as ExtractedBiomarker;
  return 'ExtractedBiomarker(id: ${_this.id}, name: ${_this.name}, value: ${_this.value}, unit: ${_this.unit}, code: ${_this.code}, codeSystem: ${_this.codeSystem}, flag: ${_this.flag}, referenceRange: ${_this.referenceRange}, mgDlBaseline: ${_this.mgDlBaseline}, conversionKind: ${_this.conversionKind})';
}


}

/// @nodoc
abstract mixin class $ExtractedBiomarkerCopyWith<$Res>  {
  factory $ExtractedBiomarkerCopyWith(ExtractedBiomarker value, $Res Function(ExtractedBiomarker) _then) = _$ExtractedBiomarkerCopyWithImpl;
@useResult
$Res call({
 String id, String name, String value, String unit, String code, String codeSystem, BiomarkerFlag flag, String? referenceRange, double? mgDlBaseline, String? conversionKind
});




}
/// @nodoc
class _$ExtractedBiomarkerCopyWithImpl<$Res>
    implements $ExtractedBiomarkerCopyWith<$Res> {
  _$ExtractedBiomarkerCopyWithImpl(this._self, this._then);

  final ExtractedBiomarker _self;
  final $Res Function(ExtractedBiomarker) _then;

/// Create a copy of ExtractedBiomarker
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? value = null,Object? unit = null,Object? code = null,Object? codeSystem = null,Object? flag = null,Object? referenceRange = freezed,Object? mgDlBaseline = freezed,Object? conversionKind = freezed,}) {
  return _then(ExtractedBiomarker(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,codeSystem: null == codeSystem ? _self.codeSystem : codeSystem // ignore: cast_nullable_to_non_nullable
as String,flag: null == flag ? _self.flag : flag // ignore: cast_nullable_to_non_nullable
as BiomarkerFlag,referenceRange: freezed == referenceRange ? _self.referenceRange : referenceRange // ignore: cast_nullable_to_non_nullable
as String?,mgDlBaseline: freezed == mgDlBaseline ? _self.mgDlBaseline : mgDlBaseline // ignore: cast_nullable_to_non_nullable
as double?,conversionKind: freezed == conversionKind ? _self.conversionKind : conversionKind // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ExtractedBiomarker].
extension ExtractedBiomarkerPatterns on ExtractedBiomarker {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExtractedBiomarker value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExtractedBiomarker() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExtractedBiomarker value)  $default,){
final _that = this;
switch (_that) {
case _ExtractedBiomarker():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExtractedBiomarker value)?  $default,){
final _that = this;
switch (_that) {
case _ExtractedBiomarker() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String value,  String unit,  String code,  String codeSystem,  BiomarkerFlag flag,  String? referenceRange,  double? mgDlBaseline,  String? conversionKind)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExtractedBiomarker() when $default != null:
return $default(_that.id,_that.name,_that.value,_that.unit,_that.code,_that.codeSystem,_that.flag,_that.referenceRange,_that.mgDlBaseline,_that.conversionKind);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String value,  String unit,  String code,  String codeSystem,  BiomarkerFlag flag,  String? referenceRange,  double? mgDlBaseline,  String? conversionKind)  $default,) {final _that = this;
switch (_that) {
case _ExtractedBiomarker():
return $default(_that.id,_that.name,_that.value,_that.unit,_that.code,_that.codeSystem,_that.flag,_that.referenceRange,_that.mgDlBaseline,_that.conversionKind);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String value,  String unit,  String code,  String codeSystem,  BiomarkerFlag flag,  String? referenceRange,  double? mgDlBaseline,  String? conversionKind)?  $default,) {final _that = this;
switch (_that) {
case _ExtractedBiomarker() when $default != null:
return $default(_that.id,_that.name,_that.value,_that.unit,_that.code,_that.codeSystem,_that.flag,_that.referenceRange,_that.mgDlBaseline,_that.conversionKind);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ExtractedBiomarker implements ExtractedBiomarker {
  const _ExtractedBiomarker({required this.id, required this.name, required this.value, required this.unit, required this.code, this.codeSystem = 'LOINC', this.flag = BiomarkerFlag.normal, this.referenceRange, this.mgDlBaseline, this.conversionKind});
  factory _ExtractedBiomarker.fromJson(Map<String, dynamic> json) => _$ExtractedBiomarkerFromJson(json);

@override final  String id;
@override final  String name;
@override final  String value;
@override final  String unit;
@override final  String code;
@override@JsonKey() final  String codeSystem;
@override@JsonKey() final  BiomarkerFlag flag;
@override final  String? referenceRange;
@override final  double? mgDlBaseline;
@override final  String? conversionKind;

/// Create a copy of ExtractedBiomarker
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExtractedBiomarkerCopyWith<_ExtractedBiomarker> get copyWith => __$ExtractedBiomarkerCopyWithImpl<_ExtractedBiomarker>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExtractedBiomarkerToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExtractedBiomarker&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.value, value) || other.value == value)&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.code, code) || other.code == code)&&(identical(other.codeSystem, codeSystem) || other.codeSystem == codeSystem)&&(identical(other.flag, flag) || other.flag == flag)&&(identical(other.referenceRange, referenceRange) || other.referenceRange == referenceRange)&&(identical(other.mgDlBaseline, mgDlBaseline) || other.mgDlBaseline == mgDlBaseline)&&(identical(other.conversionKind, conversionKind) || other.conversionKind == conversionKind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,value,unit,code,codeSystem,flag,referenceRange,mgDlBaseline,conversionKind);
}

@override
String toString() {
    return 'ExtractedBiomarker(id: $id, name: $name, value: $value, unit: $unit, code: $code, codeSystem: $codeSystem, flag: $flag, referenceRange: $referenceRange, mgDlBaseline: $mgDlBaseline, conversionKind: $conversionKind)';
}


}

/// @nodoc
abstract mixin class _$ExtractedBiomarkerCopyWith<$Res> implements $ExtractedBiomarkerCopyWith<$Res> {
  factory _$ExtractedBiomarkerCopyWith(_ExtractedBiomarker value, $Res Function(_ExtractedBiomarker) _then) = __$ExtractedBiomarkerCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String value, String unit, String code, String codeSystem, BiomarkerFlag flag, String? referenceRange, double? mgDlBaseline, String? conversionKind
});




}
/// @nodoc
class __$ExtractedBiomarkerCopyWithImpl<$Res>
    implements _$ExtractedBiomarkerCopyWith<$Res> {
  __$ExtractedBiomarkerCopyWithImpl(this._self, this._then);

  final _ExtractedBiomarker _self;
  final $Res Function(_ExtractedBiomarker) _then;

/// Create a copy of ExtractedBiomarker
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? value = null,Object? unit = null,Object? code = null,Object? codeSystem = null,Object? flag = null,Object? referenceRange = freezed,Object? mgDlBaseline = freezed,Object? conversionKind = freezed,}) {
  return _then(_ExtractedBiomarker(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,codeSystem: null == codeSystem ? _self.codeSystem : codeSystem // ignore: cast_nullable_to_non_nullable
as String,flag: null == flag ? _self.flag : flag // ignore: cast_nullable_to_non_nullable
as BiomarkerFlag,referenceRange: freezed == referenceRange ? _self.referenceRange : referenceRange // ignore: cast_nullable_to_non_nullable
as String?,mgDlBaseline: freezed == mgDlBaseline ? _self.mgDlBaseline : mgDlBaseline // ignore: cast_nullable_to_non_nullable
as double?,conversionKind: freezed == conversionKind ? _self.conversionKind : conversionKind // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ExtractedFhirDraft {

 String get draftId; String get documentTitle; HealthRecordCategory get documentType; String get reportDate; String get facilityName; FhirResourceType get primaryResource; RecordIngestionStatus get status; String get sourceLabel; String? get fileName; List<ExtractedBiomarker> get items;
/// Create a copy of ExtractedFhirDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExtractedFhirDraftCopyWith<ExtractedFhirDraft> get copyWith => _$ExtractedFhirDraftCopyWithImpl<ExtractedFhirDraft>(this as ExtractedFhirDraft, _$identity);

  /// Serializes this ExtractedFhirDraft to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ExtractedFhirDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExtractedFhirDraft&&(identical(other.draftId, _this.draftId) || other.draftId == _this.draftId)&&(identical(other.documentTitle, _this.documentTitle) || other.documentTitle == _this.documentTitle)&&(identical(other.documentType, _this.documentType) || other.documentType == _this.documentType)&&(identical(other.reportDate, _this.reportDate) || other.reportDate == _this.reportDate)&&(identical(other.facilityName, _this.facilityName) || other.facilityName == _this.facilityName)&&(identical(other.primaryResource, _this.primaryResource) || other.primaryResource == _this.primaryResource)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.sourceLabel, _this.sourceLabel) || other.sourceLabel == _this.sourceLabel)&&(identical(other.fileName, _this.fileName) || other.fileName == _this.fileName)&&const DeepCollectionEquality().equals(other.items, _this.items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ExtractedFhirDraft;
  return Object.hash(runtimeType,_this.draftId,_this.documentTitle,_this.documentType,_this.reportDate,_this.facilityName,_this.primaryResource,_this.status,_this.sourceLabel,_this.fileName,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as ExtractedFhirDraft;
  return 'ExtractedFhirDraft(draftId: ${_this.draftId}, documentTitle: ${_this.documentTitle}, documentType: ${_this.documentType}, reportDate: ${_this.reportDate}, facilityName: ${_this.facilityName}, primaryResource: ${_this.primaryResource}, status: ${_this.status}, sourceLabel: ${_this.sourceLabel}, fileName: ${_this.fileName}, items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $ExtractedFhirDraftCopyWith<$Res>  {
  factory $ExtractedFhirDraftCopyWith(ExtractedFhirDraft value, $Res Function(ExtractedFhirDraft) _then) = _$ExtractedFhirDraftCopyWithImpl;
@useResult
$Res call({
 String draftId, String documentTitle, HealthRecordCategory documentType, String reportDate, String facilityName, FhirResourceType primaryResource, RecordIngestionStatus status, String sourceLabel, String? fileName, List<ExtractedBiomarker> items
});




}
/// @nodoc
class _$ExtractedFhirDraftCopyWithImpl<$Res>
    implements $ExtractedFhirDraftCopyWith<$Res> {
  _$ExtractedFhirDraftCopyWithImpl(this._self, this._then);

  final ExtractedFhirDraft _self;
  final $Res Function(ExtractedFhirDraft) _then;

/// Create a copy of ExtractedFhirDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? draftId = null,Object? documentTitle = null,Object? documentType = null,Object? reportDate = null,Object? facilityName = null,Object? primaryResource = null,Object? status = null,Object? sourceLabel = null,Object? fileName = freezed,Object? items = null,}) {
  return _then(ExtractedFhirDraft(
draftId: null == draftId ? _self.draftId : draftId // ignore: cast_nullable_to_non_nullable
as String,documentTitle: null == documentTitle ? _self.documentTitle : documentTitle // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as HealthRecordCategory,reportDate: null == reportDate ? _self.reportDate : reportDate // ignore: cast_nullable_to_non_nullable
as String,facilityName: null == facilityName ? _self.facilityName : facilityName // ignore: cast_nullable_to_non_nullable
as String,primaryResource: null == primaryResource ? _self.primaryResource : primaryResource // ignore: cast_nullable_to_non_nullable
as FhirResourceType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RecordIngestionStatus,sourceLabel: null == sourceLabel ? _self.sourceLabel : sourceLabel // ignore: cast_nullable_to_non_nullable
as String,fileName: freezed == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<ExtractedBiomarker>,
  ));
}

}


/// Adds pattern-matching-related methods to [ExtractedFhirDraft].
extension ExtractedFhirDraftPatterns on ExtractedFhirDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExtractedFhirDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExtractedFhirDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExtractedFhirDraft value)  $default,){
final _that = this;
switch (_that) {
case _ExtractedFhirDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExtractedFhirDraft value)?  $default,){
final _that = this;
switch (_that) {
case _ExtractedFhirDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String draftId,  String documentTitle,  HealthRecordCategory documentType,  String reportDate,  String facilityName,  FhirResourceType primaryResource,  RecordIngestionStatus status,  String sourceLabel,  String? fileName,  List<ExtractedBiomarker> items)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExtractedFhirDraft() when $default != null:
return $default(_that.draftId,_that.documentTitle,_that.documentType,_that.reportDate,_that.facilityName,_that.primaryResource,_that.status,_that.sourceLabel,_that.fileName,_that.items);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String draftId,  String documentTitle,  HealthRecordCategory documentType,  String reportDate,  String facilityName,  FhirResourceType primaryResource,  RecordIngestionStatus status,  String sourceLabel,  String? fileName,  List<ExtractedBiomarker> items)  $default,) {final _that = this;
switch (_that) {
case _ExtractedFhirDraft():
return $default(_that.draftId,_that.documentTitle,_that.documentType,_that.reportDate,_that.facilityName,_that.primaryResource,_that.status,_that.sourceLabel,_that.fileName,_that.items);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String draftId,  String documentTitle,  HealthRecordCategory documentType,  String reportDate,  String facilityName,  FhirResourceType primaryResource,  RecordIngestionStatus status,  String sourceLabel,  String? fileName,  List<ExtractedBiomarker> items)?  $default,) {final _that = this;
switch (_that) {
case _ExtractedFhirDraft() when $default != null:
return $default(_that.draftId,_that.documentTitle,_that.documentType,_that.reportDate,_that.facilityName,_that.primaryResource,_that.status,_that.sourceLabel,_that.fileName,_that.items);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ExtractedFhirDraft implements ExtractedFhirDraft {
  const _ExtractedFhirDraft({required this.draftId, required this.documentTitle, required this.documentType, required this.reportDate, required this.facilityName, required this.primaryResource, this.status = RecordIngestionStatus.uploading, required this.sourceLabel, this.fileName,  List<ExtractedBiomarker> items = const <ExtractedBiomarker>[]}): _items = items;
  factory _ExtractedFhirDraft.fromJson(Map<String, dynamic> json) => _$ExtractedFhirDraftFromJson(json);

@override final  String draftId;
@override final  String documentTitle;
@override final  HealthRecordCategory documentType;
@override final  String reportDate;
@override final  String facilityName;
@override final  FhirResourceType primaryResource;
@override@JsonKey() final  RecordIngestionStatus status;
@override final  String sourceLabel;
@override final  String? fileName;
 final  List<ExtractedBiomarker> _items;
@override@JsonKey() List<ExtractedBiomarker> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of ExtractedFhirDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExtractedFhirDraftCopyWith<_ExtractedFhirDraft> get copyWith => __$ExtractedFhirDraftCopyWithImpl<_ExtractedFhirDraft>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExtractedFhirDraftToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExtractedFhirDraft&&(identical(other.draftId, draftId) || other.draftId == draftId)&&(identical(other.documentTitle, documentTitle) || other.documentTitle == documentTitle)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.reportDate, reportDate) || other.reportDate == reportDate)&&(identical(other.facilityName, facilityName) || other.facilityName == facilityName)&&(identical(other.primaryResource, primaryResource) || other.primaryResource == primaryResource)&&(identical(other.status, status) || other.status == status)&&(identical(other.sourceLabel, sourceLabel) || other.sourceLabel == sourceLabel)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,draftId,documentTitle,documentType,reportDate,facilityName,primaryResource,status,sourceLabel,fileName,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'ExtractedFhirDraft(draftId: $draftId, documentTitle: $documentTitle, documentType: $documentType, reportDate: $reportDate, facilityName: $facilityName, primaryResource: $primaryResource, status: $status, sourceLabel: $sourceLabel, fileName: $fileName, items: $items)';
}


}

/// @nodoc
abstract mixin class _$ExtractedFhirDraftCopyWith<$Res> implements $ExtractedFhirDraftCopyWith<$Res> {
  factory _$ExtractedFhirDraftCopyWith(_ExtractedFhirDraft value, $Res Function(_ExtractedFhirDraft) _then) = __$ExtractedFhirDraftCopyWithImpl;
@override @useResult
$Res call({
 String draftId, String documentTitle, HealthRecordCategory documentType, String reportDate, String facilityName, FhirResourceType primaryResource, RecordIngestionStatus status, String sourceLabel, String? fileName, List<ExtractedBiomarker> items
});




}
/// @nodoc
class __$ExtractedFhirDraftCopyWithImpl<$Res>
    implements _$ExtractedFhirDraftCopyWith<$Res> {
  __$ExtractedFhirDraftCopyWithImpl(this._self, this._then);

  final _ExtractedFhirDraft _self;
  final $Res Function(_ExtractedFhirDraft) _then;

/// Create a copy of ExtractedFhirDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? draftId = null,Object? documentTitle = null,Object? documentType = null,Object? reportDate = null,Object? facilityName = null,Object? primaryResource = null,Object? status = null,Object? sourceLabel = null,Object? fileName = freezed,Object? items = null,}) {
  return _then(_ExtractedFhirDraft(
draftId: null == draftId ? _self.draftId : draftId // ignore: cast_nullable_to_non_nullable
as String,documentTitle: null == documentTitle ? _self.documentTitle : documentTitle // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as HealthRecordCategory,reportDate: null == reportDate ? _self.reportDate : reportDate // ignore: cast_nullable_to_non_nullable
as String,facilityName: null == facilityName ? _self.facilityName : facilityName // ignore: cast_nullable_to_non_nullable
as String,primaryResource: null == primaryResource ? _self.primaryResource : primaryResource // ignore: cast_nullable_to_non_nullable
as FhirResourceType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RecordIngestionStatus,sourceLabel: null == sourceLabel ? _self.sourceLabel : sourceLabel // ignore: cast_nullable_to_non_nullable
as String,fileName: freezed == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<ExtractedBiomarker>,
  ));
}


}


/// @nodoc
mixin _$HealthRecord {

 String get id; String get title; HealthRecordCategory get category; String get reportDate; String get facilityName; FhirResourceType get primaryResource; String get fhirSummaryBadge; RecordIngestionStatus get status; String get sourceLabel; String? get fileName; List<ExtractedBiomarker> get items; String? get notes;
/// Create a copy of HealthRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HealthRecordCopyWith<HealthRecord> get copyWith => _$HealthRecordCopyWithImpl<HealthRecord>(this as HealthRecord, _$identity);

  /// Serializes this HealthRecord to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HealthRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HealthRecord&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.reportDate, _this.reportDate) || other.reportDate == _this.reportDate)&&(identical(other.facilityName, _this.facilityName) || other.facilityName == _this.facilityName)&&(identical(other.primaryResource, _this.primaryResource) || other.primaryResource == _this.primaryResource)&&(identical(other.fhirSummaryBadge, _this.fhirSummaryBadge) || other.fhirSummaryBadge == _this.fhirSummaryBadge)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.sourceLabel, _this.sourceLabel) || other.sourceLabel == _this.sourceLabel)&&(identical(other.fileName, _this.fileName) || other.fileName == _this.fileName)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.notes, _this.notes) || other.notes == _this.notes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HealthRecord;
  return Object.hash(runtimeType,_this.id,_this.title,_this.category,_this.reportDate,_this.facilityName,_this.primaryResource,_this.fhirSummaryBadge,_this.status,_this.sourceLabel,_this.fileName,const DeepCollectionEquality().hash(_this.items),_this.notes);
}

@override
String toString() {
  final _this = this as HealthRecord;
  return 'HealthRecord(id: ${_this.id}, title: ${_this.title}, category: ${_this.category}, reportDate: ${_this.reportDate}, facilityName: ${_this.facilityName}, primaryResource: ${_this.primaryResource}, fhirSummaryBadge: ${_this.fhirSummaryBadge}, status: ${_this.status}, sourceLabel: ${_this.sourceLabel}, fileName: ${_this.fileName}, items: ${_this.items}, notes: ${_this.notes})';
}


}

/// @nodoc
abstract mixin class $HealthRecordCopyWith<$Res>  {
  factory $HealthRecordCopyWith(HealthRecord value, $Res Function(HealthRecord) _then) = _$HealthRecordCopyWithImpl;
@useResult
$Res call({
 String id, String title, HealthRecordCategory category, String reportDate, String facilityName, FhirResourceType primaryResource, String fhirSummaryBadge, RecordIngestionStatus status, String sourceLabel, String? fileName, List<ExtractedBiomarker> items, String? notes
});




}
/// @nodoc
class _$HealthRecordCopyWithImpl<$Res>
    implements $HealthRecordCopyWith<$Res> {
  _$HealthRecordCopyWithImpl(this._self, this._then);

  final HealthRecord _self;
  final $Res Function(HealthRecord) _then;

/// Create a copy of HealthRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? category = null,Object? reportDate = null,Object? facilityName = null,Object? primaryResource = null,Object? fhirSummaryBadge = null,Object? status = null,Object? sourceLabel = null,Object? fileName = freezed,Object? items = null,Object? notes = freezed,}) {
  return _then(HealthRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as HealthRecordCategory,reportDate: null == reportDate ? _self.reportDate : reportDate // ignore: cast_nullable_to_non_nullable
as String,facilityName: null == facilityName ? _self.facilityName : facilityName // ignore: cast_nullable_to_non_nullable
as String,primaryResource: null == primaryResource ? _self.primaryResource : primaryResource // ignore: cast_nullable_to_non_nullable
as FhirResourceType,fhirSummaryBadge: null == fhirSummaryBadge ? _self.fhirSummaryBadge : fhirSummaryBadge // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RecordIngestionStatus,sourceLabel: null == sourceLabel ? _self.sourceLabel : sourceLabel // ignore: cast_nullable_to_non_nullable
as String,fileName: freezed == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<ExtractedBiomarker>,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [HealthRecord].
extension HealthRecordPatterns on HealthRecord {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HealthRecord value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HealthRecord() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HealthRecord value)  $default,){
final _that = this;
switch (_that) {
case _HealthRecord():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HealthRecord value)?  $default,){
final _that = this;
switch (_that) {
case _HealthRecord() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  HealthRecordCategory category,  String reportDate,  String facilityName,  FhirResourceType primaryResource,  String fhirSummaryBadge,  RecordIngestionStatus status,  String sourceLabel,  String? fileName,  List<ExtractedBiomarker> items,  String? notes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HealthRecord() when $default != null:
return $default(_that.id,_that.title,_that.category,_that.reportDate,_that.facilityName,_that.primaryResource,_that.fhirSummaryBadge,_that.status,_that.sourceLabel,_that.fileName,_that.items,_that.notes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  HealthRecordCategory category,  String reportDate,  String facilityName,  FhirResourceType primaryResource,  String fhirSummaryBadge,  RecordIngestionStatus status,  String sourceLabel,  String? fileName,  List<ExtractedBiomarker> items,  String? notes)  $default,) {final _that = this;
switch (_that) {
case _HealthRecord():
return $default(_that.id,_that.title,_that.category,_that.reportDate,_that.facilityName,_that.primaryResource,_that.fhirSummaryBadge,_that.status,_that.sourceLabel,_that.fileName,_that.items,_that.notes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  HealthRecordCategory category,  String reportDate,  String facilityName,  FhirResourceType primaryResource,  String fhirSummaryBadge,  RecordIngestionStatus status,  String sourceLabel,  String? fileName,  List<ExtractedBiomarker> items,  String? notes)?  $default,) {final _that = this;
switch (_that) {
case _HealthRecord() when $default != null:
return $default(_that.id,_that.title,_that.category,_that.reportDate,_that.facilityName,_that.primaryResource,_that.fhirSummaryBadge,_that.status,_that.sourceLabel,_that.fileName,_that.items,_that.notes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _HealthRecord extends HealthRecord {
  const _HealthRecord({required this.id, required this.title, required this.category, required this.reportDate, required this.facilityName, required this.primaryResource, required this.fhirSummaryBadge, this.status = RecordIngestionStatus.savedToFhir, required this.sourceLabel, this.fileName,  List<ExtractedBiomarker> items = const <ExtractedBiomarker>[], this.notes}): _items = items,super._();
  factory _HealthRecord.fromJson(Map<String, dynamic> json) => _$HealthRecordFromJson(json);

@override final  String id;
@override final  String title;
@override final  HealthRecordCategory category;
@override final  String reportDate;
@override final  String facilityName;
@override final  FhirResourceType primaryResource;
@override final  String fhirSummaryBadge;
@override@JsonKey() final  RecordIngestionStatus status;
@override final  String sourceLabel;
@override final  String? fileName;
 final  List<ExtractedBiomarker> _items;
@override@JsonKey() List<ExtractedBiomarker> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override final  String? notes;

/// Create a copy of HealthRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HealthRecordCopyWith<_HealthRecord> get copyWith => __$HealthRecordCopyWithImpl<_HealthRecord>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HealthRecordToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HealthRecord&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.category, category) || other.category == category)&&(identical(other.reportDate, reportDate) || other.reportDate == reportDate)&&(identical(other.facilityName, facilityName) || other.facilityName == facilityName)&&(identical(other.primaryResource, primaryResource) || other.primaryResource == primaryResource)&&(identical(other.fhirSummaryBadge, fhirSummaryBadge) || other.fhirSummaryBadge == fhirSummaryBadge)&&(identical(other.status, status) || other.status == status)&&(identical(other.sourceLabel, sourceLabel) || other.sourceLabel == sourceLabel)&&(identical(other.fileName, fileName) || other.fileName == fileName)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.notes, notes) || other.notes == notes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,category,reportDate,facilityName,primaryResource,fhirSummaryBadge,status,sourceLabel,fileName,const DeepCollectionEquality().hash(_items),notes);
}

@override
String toString() {
    return 'HealthRecord(id: $id, title: $title, category: $category, reportDate: $reportDate, facilityName: $facilityName, primaryResource: $primaryResource, fhirSummaryBadge: $fhirSummaryBadge, status: $status, sourceLabel: $sourceLabel, fileName: $fileName, items: $items, notes: $notes)';
}


}

/// @nodoc
abstract mixin class _$HealthRecordCopyWith<$Res> implements $HealthRecordCopyWith<$Res> {
  factory _$HealthRecordCopyWith(_HealthRecord value, $Res Function(_HealthRecord) _then) = __$HealthRecordCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, HealthRecordCategory category, String reportDate, String facilityName, FhirResourceType primaryResource, String fhirSummaryBadge, RecordIngestionStatus status, String sourceLabel, String? fileName, List<ExtractedBiomarker> items, String? notes
});




}
/// @nodoc
class __$HealthRecordCopyWithImpl<$Res>
    implements _$HealthRecordCopyWith<$Res> {
  __$HealthRecordCopyWithImpl(this._self, this._then);

  final _HealthRecord _self;
  final $Res Function(_HealthRecord) _then;

/// Create a copy of HealthRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? category = null,Object? reportDate = null,Object? facilityName = null,Object? primaryResource = null,Object? fhirSummaryBadge = null,Object? status = null,Object? sourceLabel = null,Object? fileName = freezed,Object? items = null,Object? notes = freezed,}) {
  return _then(_HealthRecord(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as HealthRecordCategory,reportDate: null == reportDate ? _self.reportDate : reportDate // ignore: cast_nullable_to_non_nullable
as String,facilityName: null == facilityName ? _self.facilityName : facilityName // ignore: cast_nullable_to_non_nullable
as String,primaryResource: null == primaryResource ? _self.primaryResource : primaryResource // ignore: cast_nullable_to_non_nullable
as FhirResourceType,fhirSummaryBadge: null == fhirSummaryBadge ? _self.fhirSummaryBadge : fhirSummaryBadge // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RecordIngestionStatus,sourceLabel: null == sourceLabel ? _self.sourceLabel : sourceLabel // ignore: cast_nullable_to_non_nullable
as String,fileName: freezed == fileName ? _self.fileName : fileName // ignore: cast_nullable_to_non_nullable
as String?,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<ExtractedBiomarker>,notes: freezed == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
