// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_record_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ExtractedBiomarker _$ExtractedBiomarkerFromJson(Map<String, dynamic> json) =>
    _ExtractedBiomarker(
      id: json['id'] as String,
      name: json['name'] as String,
      value: json['value'] as String,
      unit: json['unit'] as String,
      code: json['code'] as String,
      codeSystem: json['codeSystem'] as String? ?? 'LOINC',
      flag:
          $enumDecodeNullable(_$BiomarkerFlagEnumMap, json['flag']) ??
          BiomarkerFlag.normal,
      referenceRange: json['referenceRange'] as String?,
      mgDlBaseline: (json['mgDlBaseline'] as num?)?.toDouble(),
      conversionKind: json['conversionKind'] as String?,
    );

Map<String, dynamic> _$ExtractedBiomarkerToJson(_ExtractedBiomarker instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'value': instance.value,
      'unit': instance.unit,
      'code': instance.code,
      'codeSystem': instance.codeSystem,
      'flag': _$BiomarkerFlagEnumMap[instance.flag]!,
      'referenceRange': instance.referenceRange,
      'mgDlBaseline': instance.mgDlBaseline,
      'conversionKind': instance.conversionKind,
    };

const _$BiomarkerFlagEnumMap = {
  BiomarkerFlag.normal: 'normal',
  BiomarkerFlag.high: 'high',
  BiomarkerFlag.low: 'low',
};

_ExtractedFhirDraft _$ExtractedFhirDraftFromJson(Map<String, dynamic> json) =>
    _ExtractedFhirDraft(
      draftId: json['draftId'] as String,
      documentTitle: json['documentTitle'] as String,
      documentType: $enumDecode(
        _$HealthRecordCategoryEnumMap,
        json['documentType'],
      ),
      reportDate: json['reportDate'] as String,
      facilityName: json['facilityName'] as String,
      primaryResource: $enumDecode(
        _$FhirResourceTypeEnumMap,
        json['primaryResource'],
      ),
      status:
          $enumDecodeNullable(_$RecordIngestionStatusEnumMap, json['status']) ??
          RecordIngestionStatus.uploading,
      sourceLabel: json['sourceLabel'] as String,
      fileName: json['fileName'] as String?,
      items:
          (json['items'] as List<dynamic>?)
              ?.map(
                (e) => ExtractedBiomarker.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <ExtractedBiomarker>[],
    );

Map<String, dynamic> _$ExtractedFhirDraftToJson(_ExtractedFhirDraft instance) =>
    <String, dynamic>{
      'draftId': instance.draftId,
      'documentTitle': instance.documentTitle,
      'documentType': _$HealthRecordCategoryEnumMap[instance.documentType]!,
      'reportDate': instance.reportDate,
      'facilityName': instance.facilityName,
      'primaryResource': _$FhirResourceTypeEnumMap[instance.primaryResource]!,
      'status': _$RecordIngestionStatusEnumMap[instance.status]!,
      'sourceLabel': instance.sourceLabel,
      'fileName': instance.fileName,
      'items': instance.items,
    };

const _$HealthRecordCategoryEnumMap = {
  HealthRecordCategory.all: 'all',
  HealthRecordCategory.labReports: 'labReports',
  HealthRecordCategory.prescriptions: 'prescriptions',
  HealthRecordCategory.dischargeSummaries: 'dischargeSummaries',
  HealthRecordCategory.imaging: 'imaging',
  HealthRecordCategory.vaccines: 'vaccines',
};

const _$FhirResourceTypeEnumMap = {
  FhirResourceType.documentReference: 'documentReference',
  FhirResourceType.diagnosticReport: 'diagnosticReport',
  FhirResourceType.observation: 'observation',
  FhirResourceType.medicationStatement: 'medicationStatement',
  FhirResourceType.condition: 'condition',
  FhirResourceType.immunization: 'immunization',
};

const _$RecordIngestionStatusEnumMap = {
  RecordIngestionStatus.uploading: 'uploading',
  RecordIngestionStatus.extracting: 'extracting',
  RecordIngestionStatus.pendingReview: 'pendingReview',
  RecordIngestionStatus.savedToFhir: 'savedToFhir',
};

_HealthRecord _$HealthRecordFromJson(Map<String, dynamic> json) =>
    _HealthRecord(
      id: json['id'] as String,
      title: json['title'] as String,
      category: $enumDecode(_$HealthRecordCategoryEnumMap, json['category']),
      reportDate: json['reportDate'] as String,
      facilityName: json['facilityName'] as String,
      primaryResource: $enumDecode(
        _$FhirResourceTypeEnumMap,
        json['primaryResource'],
      ),
      fhirSummaryBadge: json['fhirSummaryBadge'] as String,
      status:
          $enumDecodeNullable(_$RecordIngestionStatusEnumMap, json['status']) ??
          RecordIngestionStatus.savedToFhir,
      sourceLabel: json['sourceLabel'] as String,
      fileName: json['fileName'] as String?,
      items:
          (json['items'] as List<dynamic>?)
              ?.map(
                (e) => ExtractedBiomarker.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <ExtractedBiomarker>[],
      notes: json['notes'] as String?,
    );

Map<String, dynamic> _$HealthRecordToJson(_HealthRecord instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'category': _$HealthRecordCategoryEnumMap[instance.category]!,
      'reportDate': instance.reportDate,
      'facilityName': instance.facilityName,
      'primaryResource': _$FhirResourceTypeEnumMap[instance.primaryResource]!,
      'fhirSummaryBadge': instance.fhirSummaryBadge,
      'status': _$RecordIngestionStatusEnumMap[instance.status]!,
      'sourceLabel': instance.sourceLabel,
      'fileName': instance.fileName,
      'items': instance.items,
      'notes': instance.notes,
    };
