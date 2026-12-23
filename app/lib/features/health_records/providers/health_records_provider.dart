import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api_client.dart';
import '../../../providers/app_providers.dart';
import '../models/health_record_models.dart';

class HealthRecordsState {
  const HealthRecordsState({
    required this.records,
    this.selectedCategory = HealthRecordCategory.all,
    this.searchQuery = '',
    this.lastConfirmWritePayload,
  });

  final List<HealthRecord> records;
  final HealthRecordCategory selectedCategory;
  final String searchQuery;
  final Map<String, dynamic>? lastConfirmWritePayload;

  HealthRecordsState copyWith({
    List<HealthRecord>? records,
    HealthRecordCategory? selectedCategory,
    String? searchQuery,
    Map<String, dynamic>? lastConfirmWritePayload,
  }) {
    return HealthRecordsState(
      records: records ?? this.records,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      lastConfirmWritePayload:
          lastConfirmWritePayload ?? this.lastConfirmWritePayload,
    );
  }
}

class HealthRecordsNotifier extends Notifier<HealthRecordsState> {
  @override
  HealthRecordsState build() {
    Future.microtask(fetchFromBackend);
    return HealthRecordsState(records: _seedRecords());
  }

  Future<void> fetchFromBackend() async {
    final pid = PhaApiClient.instance.patientId;
    final query = pid != null ? '?patient_id=$pid' : '';
    final res = await PhaApiClient.instance.getJson('/v1/records$query');
    if (res == null || res['records'] is! List) return;
    final remoteList = (res['records'] as List).whereType<Map<String, dynamic>>();
    final existingIds = state.records.map((r) => r.id).toSet();
    final fetched = <HealthRecord>[];
    for (final m in remoteList) {
      final id = (m['id'] as String?) ?? '';
      if (id.isEmpty || existingIds.contains(id)) continue;
      final itemsRaw = (m['items'] as List?) ?? const [];
      final parsedItems = itemsRaw.whereType<Map<String, dynamic>>().map((item) {
        final flagStr = (item['flag'] as String?) ?? 'Normal';
        final flag = switch (flagStr.toLowerCase()) {
          'high' => BiomarkerFlag.high,
          'low' => BiomarkerFlag.low,
          _ => BiomarkerFlag.normal,
        };
        return ExtractedBiomarker(
          id: (item['id'] as String?) ?? 'item',
          name: (item['name'] as String?) ?? 'Item',
          code: (item['code'] as String?) ?? '0000-0',
          codeSystem: (item['codeSystem'] as String?) ?? 'LOINC',
          value: (item['value'] as String?) ?? '',
          unit: (item['unit'] as String?) ?? '',
          referenceRange: (item['referenceRange'] as String?) ?? '',
          flag: flag,
        );
      }).toList();
      fetched.add(
        HealthRecord(
          id: id,
          title: (m['title'] as String?) ?? 'Health Record',
          category: HealthRecordCategory.labReports,
          reportDate: (m['reportDate'] as String?) ?? '2026-12-14',
          facilityName: (m['facilityName'] as String?) ?? 'PHA Vault',
          primaryResource: FhirResourceType.diagnosticReport,
          fhirSummaryBadge: 'DiagnosticReport · ${parsedItems.length} Items',
          status: RecordIngestionStatus.savedToFhir,
          sourceLabel: (m['sourceLabel'] as String?) ?? 'PHA Backend',
          fileName: m['fileName'] as String?,
          items: parsedItems,
        ),
      );
    }
    if (fetched.isNotEmpty) {
      state = state.copyWith(records: [...fetched, ...state.records]);
    }
  }

  void setCategory(HealthRecordCategory category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  HealthRecord confirmAndSaveDraft(ExtractedFhirDraft draft) {
    final resourceType = draft.documentType.defaultResourceType;
    final count = draft.items.length;
    final badgeUnit = switch (resourceType) {
      FhirResourceType.diagnosticReport =>
        '$count Observation${count == 1 ? '' : 's'}',
      FhirResourceType.medicationStatement =>
        '$count Medication${count == 1 ? '' : 's'}',
      FhirResourceType.immunization =>
        '$count Immunization${count == 1 ? '' : 's'}',
      FhirResourceType.condition =>
        '$count Condition${count == 1 ? '' : 's'}',
      _ => '$count Item${count == 1 ? '' : 's'}',
    };

    final record = HealthRecord(
      id: 'rec_${DateTime.now().millisecondsSinceEpoch}',
      title: draft.documentTitle.trim().isEmpty
          ? '${draft.documentType.label} Record'
          : draft.documentTitle.trim(),
      category: draft.documentType,
      reportDate: draft.reportDate.trim().isEmpty
          ? '2026-12-14'
          : draft.reportDate.trim(),
      facilityName: draft.facilityName.trim().isEmpty
          ? 'Patient Uploaded'
          : draft.facilityName.trim(),
      primaryResource: resourceType,
      fhirSummaryBadge: '${resourceType.fhirName} · $badgeUnit',
      status: RecordIngestionStatus.savedToFhir,
      sourceLabel: draft.sourceLabel,
      fileName: draft.fileName,
      items: draft.items,
    );

    final payload = record.toConfirmWritePayload();
    state = state.copyWith(
      records: [record, ...state.records],
      lastConfirmWritePayload: payload,
    );

    // Sync confirmed draft to PHA Backend -> FHIR R4 server (best-effort; non-blocking).
    PhaApiClient.instance.postJson('/v1/records/drafts/${draft.draftId}/confirm', {
      'draftId': draft.draftId,
      'documentTitle': record.title,
      'documentType': record.category.name,
      'reportDate': record.reportDate,
      'facilityName': record.facilityName,
      'sourceLabel': record.sourceLabel,
      'fileName': record.fileName,
      'patientId': PhaApiClient.instance.patientId,
      'items': draft.items
          .map((e) => {
                'id': e.id,
                'name': e.name,
                'code': e.code,
                'codeSystem': e.codeSystem,
                'value': e.value,
                'unit': e.unit,
                'referenceRange': e.referenceRange,
                'flag': e.flag,
              })
          .toList(),
    });

    return record;
  }

  ExtractedFhirDraft createSampleDraft({
    required UploadSourceType sourceType,
    required RegionConfig region,
    String? fileName,
  }) {
    final unit = region.lipidUnit;
    final glucoseUnit = region.glucoseUnit;
    final sourceLabel = switch (sourceType) {
      UploadSourceType.pdfOrFile => 'PDF Upload',
      UploadSourceType.scanPaper => 'Paper Scan OCR',
      UploadSourceType.photoGallery => 'Gallery Photo OCR',
      UploadSourceType.regionalSync => region.syncChipSource,
      UploadSourceType.videoLabCapture => 'Visual AI Lab Capture',
    };

    return ExtractedFhirDraft(
      draftId: 'draft_${DateTime.now().millisecondsSinceEpoch}',
      documentTitle: sourceType == UploadSourceType.regionalSync
          ? '${region.code} Synced Comprehensive Metabolic Panel'
          : 'Comprehensive Metabolic & Lipid Panel',
      documentType: HealthRecordCategory.labReports,
      reportDate: '2026-12-14',
      facilityName: sourceType == UploadSourceType.regionalSync
          ? region.syncChipSource
          : 'Quest / Apollo Diagnostics',
      primaryResource: FhirResourceType.diagnosticReport,
      status: RecordIngestionStatus.uploading,
      sourceLabel: sourceLabel,
      fileName: fileName,
      items: [
        ExtractedBiomarker(
          id: 'obs_ldl',
          name: 'LDL Cholesterol',
          value: region.formatCholesterol(112),
          unit: unit,
          code: '2089-1',
          codeSystem: 'LOINC',
          flag: BiomarkerFlag.high,
          referenceRange: region.usesMmolL ? '< 2.59 mmol/L' : '< 100 mg/dL',
          mgDlBaseline: 112,
          conversionKind: 'cholesterol',
        ),
        ExtractedBiomarker(
          id: 'obs_hdl',
          name: 'HDL Cholesterol',
          value: region.formatCholesterol(58),
          unit: unit,
          code: '2085-9',
          codeSystem: 'LOINC',
          flag: BiomarkerFlag.normal,
          referenceRange: region.usesMmolL ? '> 1.03 mmol/L' : '> 40 mg/dL',
          mgDlBaseline: 58,
          conversionKind: 'cholesterol',
        ),
        ExtractedBiomarker(
          id: 'obs_glu',
          name: 'Fasting Glucose',
          value: region.formatGlucose(96),
          unit: glucoseUnit,
          code: '1558-6',
          codeSystem: 'LOINC',
          flag: BiomarkerFlag.normal,
          referenceRange:
              region.usesMmolL ? '3.9 - 5.5 mmol/L' : '70 - 99 mg/dL',
          mgDlBaseline: 96,
          conversionKind: 'glucose',
        ),
      ],
    );
  }

  /// Formats an observation dynamically according to the active [RegionConfig].
  static String formatBiomarkerValue(
    ExtractedBiomarker item,
    RegionConfig region,
  ) {
    final baseline = item.mgDlBaseline;
    if (baseline == null || item.conversionKind == null) {
      return '${item.value} ${item.unit}'.trim();
    }
    switch (item.conversionKind) {
      case 'cholesterol':
        return '${region.formatCholesterol(baseline)} ${region.lipidUnit}';
      case 'triglyceride':
        return '${region.formatTriglyceride(baseline)} ${region.lipidUnit}';
      case 'glucose':
        return '${region.formatGlucose(baseline)} ${region.glucoseUnit}';
      default:
        return '${item.value} ${item.unit}'.trim();
    }
  }

  static List<HealthRecord> _seedRecords() {
    return const [
      HealthRecord(
        id: 'seed_lipid_panel',
        title: 'Lipid Panel (Fasting)',
        category: HealthRecordCategory.labReports,
        reportDate: '2026-11-28',
        facilityName: 'Metro Health Diagnostics',
        primaryResource: FhirResourceType.diagnosticReport,
        fhirSummaryBadge: 'DiagnosticReport · 6 Observations',
        status: RecordIngestionStatus.savedToFhir,
        sourceLabel: 'Lab Portal Sync',
        items: [
          ExtractedBiomarker(
            id: 'lp_tc',
            name: 'Total Cholesterol',
            value: '186',
            unit: 'mg/dL',
            code: '2093-3',
            flag: BiomarkerFlag.normal,
            mgDlBaseline: 186,
            conversionKind: 'cholesterol',
          ),
          ExtractedBiomarker(
            id: 'lp_ldl',
            name: 'LDL-C (Calculated)',
            value: '108',
            unit: 'mg/dL',
            code: '13457-7',
            flag: BiomarkerFlag.high,
            mgDlBaseline: 108,
            conversionKind: 'cholesterol',
          ),
          ExtractedBiomarker(
            id: 'lp_hdl',
            name: 'HDL-C',
            value: '56',
            unit: 'mg/dL',
            code: '2085-9',
            flag: BiomarkerFlag.normal,
            mgDlBaseline: 56,
            conversionKind: 'cholesterol',
          ),
          ExtractedBiomarker(
            id: 'lp_tg',
            name: 'Triglycerides',
            value: '114',
            unit: 'mg/dL',
            code: '2571-8',
            flag: BiomarkerFlag.normal,
            mgDlBaseline: 114,
            conversionKind: 'triglyceride',
          ),
          ExtractedBiomarker(
            id: 'lp_nonhdl',
            name: 'Non-HDL Cholesterol',
            value: '130',
            unit: 'mg/dL',
            code: '43396-1',
            flag: BiomarkerFlag.normal,
            mgDlBaseline: 130,
            conversionKind: 'cholesterol',
          ),
          ExtractedBiomarker(
            id: 'lp_vldl',
            name: 'VLDL Cholesterol',
            value: '22',
            unit: 'mg/dL',
            code: '13458-5',
            flag: BiomarkerFlag.normal,
            mgDlBaseline: 22,
            conversionKind: 'cholesterol',
          ),
        ],
      ),
      HealthRecord(
        id: 'seed_hba1c',
        title: 'HbA1c & Estimated Avg Glucose',
        category: HealthRecordCategory.labReports,
        reportDate: '2026-10-15',
        facilityName: 'City Care Pathology',
        primaryResource: FhirResourceType.diagnosticReport,
        fhirSummaryBadge: 'DiagnosticReport · 2 Observations',
        status: RecordIngestionStatus.savedToFhir,
        sourceLabel: 'PDF Upload',
        items: [
          ExtractedBiomarker(
            id: 'hba1c_val',
            name: 'Hemoglobin A1c',
            value: '5.6',
            unit: '%',
            code: '4548-4',
            flag: BiomarkerFlag.normal,
          ),
          ExtractedBiomarker(
            id: 'eag_val',
            name: 'Estimated Avg Glucose',
            value: '114',
            unit: 'mg/dL',
            code: '27353-2',
            flag: BiomarkerFlag.normal,
            mgDlBaseline: 114,
            conversionKind: 'glucose',
          ),
        ],
      ),
      HealthRecord(
        id: 'seed_discharge',
        title: 'Annual Physical Discharge Summary',
        category: HealthRecordCategory.dischargeSummaries,
        reportDate: '2026-09-04',
        facilityName: 'St. Jude General Hospital',
        primaryResource: FhirResourceType.condition,
        fhirSummaryBadge: 'Condition · DocumentReference',
        status: RecordIngestionStatus.savedToFhir,
        sourceLabel: 'Hospital FHIR Export',
        items: [
          ExtractedBiomarker(
            id: 'cond_1',
            name: 'Mild Dyslipidemia (Controlled)',
            value: 'Active',
            unit: '',
            code: 'E78.5',
            codeSystem: 'ICD-10',
            flag: BiomarkerFlag.normal,
          ),
          ExtractedBiomarker(
            id: 'cond_2',
            name: 'Resting Blood Pressure',
            value: '118/76',
            unit: 'mmHg',
            code: '85354-9',
            flag: BiomarkerFlag.normal,
          ),
        ],
      ),
      HealthRecord(
        id: 'seed_rx',
        title: 'Cardio-Metabolic Prescription',
        category: HealthRecordCategory.prescriptions,
        reportDate: '2026-11-29',
        facilityName: 'Dr. Elena Rostova · Cardiology',
        primaryResource: FhirResourceType.medicationStatement,
        fhirSummaryBadge: 'MedicationStatement · 2 Meds',
        status: RecordIngestionStatus.savedToFhir,
        sourceLabel: 'e-Prescription',
        items: [
          ExtractedBiomarker(
            id: 'rx_1',
            name: 'Atorvastatin Calcium',
            value: '10',
            unit: 'mg · Nightly',
            code: '617314',
            codeSystem: 'RxNorm',
            flag: BiomarkerFlag.normal,
          ),
          ExtractedBiomarker(
            id: 'rx_2',
            name: 'Cholecalciferol (Vitamin D3)',
            value: '2000',
            unit: 'IU · Morning',
            code: '316672',
            codeSystem: 'RxNorm',
            flag: BiomarkerFlag.normal,
          ),
        ],
      ),
      HealthRecord(
        id: 'seed_immunization',
        title: 'Adult Immunization Card',
        category: HealthRecordCategory.vaccines,
        reportDate: '2026-10-02',
        facilityName: 'Community Wellness Clinic',
        primaryResource: FhirResourceType.immunization,
        fhirSummaryBadge: 'Immunization · 2 Vaccines',
        status: RecordIngestionStatus.savedToFhir,
        sourceLabel: 'Verified Registry',
        items: [
          ExtractedBiomarker(
            id: 'imm_1',
            name: 'Influenza Quadrivalent (2026)',
            value: '0.5',
            unit: 'mL · IM',
            code: '158',
            codeSystem: 'CVX',
            flag: BiomarkerFlag.normal,
          ),
          ExtractedBiomarker(
            id: 'imm_2',
            name: 'Tdap Booster',
            value: '0.5',
            unit: 'mL · IM',
            code: '115',
            codeSystem: 'CVX',
            flag: BiomarkerFlag.normal,
          ),
        ],
      ),
    ];
  }
}

final healthRecordsProvider =
    NotifierProvider<HealthRecordsNotifier, HealthRecordsState>(
  HealthRecordsNotifier.new,
);

/// Filtered view of health records based on category and search query.
final filteredHealthRecordsProvider = Provider<List<HealthRecord>>((ref) {
  final state = ref.watch(healthRecordsProvider);
  final query = state.searchQuery.trim().toLowerCase();

  return state.records.where((rec) {
    final matchesCategory = state.selectedCategory == HealthRecordCategory.all ||
        rec.category == state.selectedCategory;
    if (!matchesCategory) return false;
    if (query.isEmpty) return true;
    return rec.title.toLowerCase().contains(query) ||
        rec.facilityName.toLowerCase().contains(query) ||
        rec.fhirSummaryBadge.toLowerCase().contains(query) ||
        rec.items.any((item) => item.name.toLowerCase().contains(query));
  }).toList();
});
