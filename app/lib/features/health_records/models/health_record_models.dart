import 'package:freezed_annotation/freezed_annotation.dart';

part 'health_record_models.freezed.dart';
part 'health_record_models.g.dart';

enum RecordIngestionStatus {
  uploading,
  extracting,
  pendingReview,
  savedToFhir,
}

extension RecordIngestionStatusX on RecordIngestionStatus {
  String get label {
    switch (this) {
      case RecordIngestionStatus.uploading:
        return 'Uploading';
      case RecordIngestionStatus.extracting:
        return 'AI Extracting';
      case RecordIngestionStatus.pendingReview:
        return 'Ready to Review';
      case RecordIngestionStatus.savedToFhir:
        return 'Saved to FHIR';
    }
  }
}

enum HealthRecordCategory {
  all,
  labReports,
  prescriptions,
  dischargeSummaries,
  imaging,
  vaccines,
}

extension HealthRecordCategoryX on HealthRecordCategory {
  String get label {
    switch (this) {
      case HealthRecordCategory.all:
        return 'All';
      case HealthRecordCategory.labReports:
        return 'Lab Reports';
      case HealthRecordCategory.prescriptions:
        return 'Prescriptions';
      case HealthRecordCategory.dischargeSummaries:
        return 'Discharge Summaries';
      case HealthRecordCategory.imaging:
        return 'Imaging';
      case HealthRecordCategory.vaccines:
        return 'Vaccines';
    }
  }

  FhirResourceType get defaultResourceType {
    switch (this) {
      case HealthRecordCategory.labReports:
        return FhirResourceType.diagnosticReport;
      case HealthRecordCategory.prescriptions:
        return FhirResourceType.medicationStatement;
      case HealthRecordCategory.dischargeSummaries:
        return FhirResourceType.condition;
      case HealthRecordCategory.imaging:
        return FhirResourceType.documentReference;
      case HealthRecordCategory.vaccines:
        return FhirResourceType.immunization;
      case HealthRecordCategory.all:
        return FhirResourceType.documentReference;
    }
  }
}

enum FhirResourceType {
  documentReference,
  diagnosticReport,
  observation,
  medicationStatement,
  condition,
  immunization,
}

extension FhirResourceTypeX on FhirResourceType {
  String get fhirName {
    switch (this) {
      case FhirResourceType.documentReference:
        return 'DocumentReference';
      case FhirResourceType.diagnosticReport:
        return 'DiagnosticReport';
      case FhirResourceType.observation:
        return 'Observation';
      case FhirResourceType.medicationStatement:
        return 'MedicationStatement';
      case FhirResourceType.condition:
        return 'Condition';
      case FhirResourceType.immunization:
        return 'Immunization';
    }
  }
}

enum BiomarkerFlag {
  normal,
  high,
  low,
}

extension BiomarkerFlagX on BiomarkerFlag {
  String get label {
    switch (this) {
      case BiomarkerFlag.normal:
        return 'Normal';
      case BiomarkerFlag.high:
        return 'High';
      case BiomarkerFlag.low:
        return 'Low';
    }
  }
}

enum UploadSourceType {
  pdfOrFile,
  scanPaper,
  photoGallery,
  regionalSync,
  videoLabCapture,
}

@freezed
abstract class ExtractedBiomarker with _$ExtractedBiomarker {
  const factory ExtractedBiomarker({
    required String id,
    required String name,
    required String value,
    required String unit,
    required String code,
    @Default('LOINC') String codeSystem,
    @Default(BiomarkerFlag.normal) BiomarkerFlag flag,
    String? referenceRange,
    double? mgDlBaseline,
    String? conversionKind, // 'cholesterol' | 'triglyceride' | 'glucose'
  }) = _ExtractedBiomarker;

  factory ExtractedBiomarker.fromJson(Map<String, dynamic> json) =>
      _$ExtractedBiomarkerFromJson(json);
}

@freezed
abstract class ExtractedFhirDraft with _$ExtractedFhirDraft {
  const factory ExtractedFhirDraft({
    required String draftId,
    required String documentTitle,
    required HealthRecordCategory documentType,
    required String reportDate,
    required String facilityName,
    required FhirResourceType primaryResource,
    @Default(RecordIngestionStatus.uploading) RecordIngestionStatus status,
    required String sourceLabel,
    String? fileName,
    @Default(<ExtractedBiomarker>[]) List<ExtractedBiomarker> items,
  }) = _ExtractedFhirDraft;

  factory ExtractedFhirDraft.fromJson(Map<String, dynamic> json) =>
      _$ExtractedFhirDraftFromJson(json);
}

@freezed
abstract class HealthRecord with _$HealthRecord {
  const HealthRecord._();

  const factory HealthRecord({
    required String id,
    required String title,
    required HealthRecordCategory category,
    required String reportDate,
    required String facilityName,
    required FhirResourceType primaryResource,
    required String fhirSummaryBadge,
    @Default(RecordIngestionStatus.savedToFhir) RecordIngestionStatus status,
    required String sourceLabel,
    String? fileName,
    @Default(<ExtractedBiomarker>[]) List<ExtractedBiomarker> items,
    String? notes,
  }) = _HealthRecord;

  factory HealthRecord.fromJson(Map<String, dynamic> json) =>
      _$HealthRecordFromJson(json);

  /// Prepares the payload matching `POST /v1/fhir/confirm-write`.
  Map<String, dynamic> toConfirmWritePayload() {
    return {
      'resourceType': 'Bundle',
      'type': 'transaction',
      'recordId': id,
      'documentReference': {
        'resourceType': 'DocumentReference',
        'status': 'current',
        'description': title,
        'date': reportDate,
        'custodian': {'display': facilityName},
      },
      'primaryResourceType': primaryResource.fhirName,
      'entries': items
          .map(
            (item) => {
              'resourceType': primaryResource ==
                      FhirResourceType.medicationStatement
                  ? 'MedicationStatement'
                  : primaryResource == FhirResourceType.immunization
                      ? 'Immunization'
                      : primaryResource == FhirResourceType.condition
                          ? 'Condition'
                          : 'Observation',
              'code': {
                'coding': [
                  {
                    'system': item.codeSystem == 'RxNorm'
                        ? 'http://www.nlm.nih.gov/research/umls/rxnorm'
                        : 'http://loinc.org',
                    'code': item.code,
                    'display': item.name,
                  }
                ],
              },
              'valueString': '${item.value} ${item.unit}'.trim(),
              'interpretation': item.flag.label,
            },
          )
          .toList(),
    };
  }
}
