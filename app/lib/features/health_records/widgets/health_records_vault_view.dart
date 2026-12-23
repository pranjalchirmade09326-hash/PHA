import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api_client.dart';
import '../../../providers/app_providers.dart';
import '../../../theme/pha_theme.dart';
import '../models/health_record_models.dart';
import '../providers/health_records_provider.dart';
import 'fhir_review_sheet.dart';
import 'record_detail_sheet.dart';
import 'upload_source_sheet.dart';

class HealthRecordsVaultView extends ConsumerStatefulWidget {
  const HealthRecordsVaultView({super.key});

  @override
  ConsumerState<HealthRecordsVaultView> createState() =>
      _HealthRecordsVaultViewState();
}

class _HealthRecordsVaultViewState
    extends ConsumerState<HealthRecordsVaultView> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _startUploadFlow() async {
    final picked = await showUploadSourceSheet(context, ref);
    if (picked == null || !mounted) return;
    final region = ref.read(regionConfigProvider);

    final uploadResp = await PhaApiClient.instance.postMultipart(
      '/v1/records/uploads',
      filename: picked.fileName,
      bytes: utf8.encode('PHA upload: ${picked.fileName}'),
      fields: {'source_type': picked.sourceType.name},
    );

    ExtractedFhirDraft draft;
    if (uploadResp != null && uploadResp['items'] is List) {
      final rawItems = uploadResp['items'] as List;
      final parsedItems = rawItems.map((e) {
        final m = e as Map<String, dynamic>;
        final flagStr = (m['flag'] as String?) ?? 'Normal';
        final flag = switch (flagStr.toLowerCase()) {
          'high' => BiomarkerFlag.high,
          'low' => BiomarkerFlag.low,
          _ => BiomarkerFlag.normal,
        };
        return ExtractedBiomarker(
          id: (m['id'] as String?) ?? 'item',
          name: (m['name'] as String?) ?? 'Biomarker',
          code: (m['code'] as String?) ?? '0000-0',
          codeSystem: (m['codeSystem'] as String?) ?? 'LOINC',
          value: (m['value'] as String?) ?? '',
          unit: (m['unit'] as String?) ?? '',
          referenceRange: (m['referenceRange'] as String?) ?? '',
          flag: flag,
        );
      }).toList();
      draft = ExtractedFhirDraft(
        draftId: (uploadResp['draftId'] as String?) ??
            'draft_${DateTime.now().millisecondsSinceEpoch}',
        documentTitle: (uploadResp['documentTitle'] as String?) ??
            'Extracted ${picked.fileName}',
        documentType: HealthRecordCategory.labReports,
        reportDate: (uploadResp['reportDate'] as String?) ?? '2026-12-14',
        facilityName:
            (uploadResp['facilityName'] as String?) ?? 'FileNest OCR Pipeline',
        primaryResource: FhirResourceType.diagnosticReport,
        status: RecordIngestionStatus.pendingReview,
        sourceLabel: 'FileNest OCR',
        fileName: picked.fileName,
        items: parsedItems,
      );
    } else {
      draft = ref.read(healthRecordsProvider.notifier).createSampleDraft(
            sourceType: picked.sourceType,
            region: region,
            fileName: picked.fileName,
          );
    }

    if (!mounted) return;
    await showFhirReviewSheet(context, initialDraft: draft);
  }

  Future<void> _startRegionalSync() async {
    final region = ref.read(regionConfigProvider);
    await PhaApiClient.instance.postJson(
      '/v1/records/sync/${region.code.toLowerCase()}',
      {},
    );
    await ref.read(healthRecordsProvider.notifier).fetchFromBackend();
    if (!mounted) return;
    final draft = ref.read(healthRecordsProvider.notifier).createSampleDraft(
          sourceType: UploadSourceType.regionalSync,
          region: region,
          fileName: '${region.code.toLowerCase()}_health_records.json',
        );
    await showFhirReviewSheet(context, initialDraft: draft);
  }

  @override
  Widget build(BuildContext context) {
    final region = ref.watch(regionConfigProvider);
    final elderMode = ref.watch(elderModeProvider);
    final recordsState = ref.watch(healthRecordsProvider);
    final filteredRecords = ref.watch(filteredHealthRecordsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Upload Hero Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: PhaColors.brandGradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: PhaColors.skyBlue.withValues(alpha: 0.2),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.folder_shared_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Health Records Vault · FHIR R4',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: elderMode ? 17 : 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Upload labs, prescriptions, or discharge summaries. Units auto-adapt to ${region.code} (${region.lipidUnit}).',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Semantics(
                  button: true,
                  label: 'Upload Past Records',
                  child: ElevatedButton.icon(
                    onPressed: _startUploadFlow,
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('+ Upload Past Records'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: PhaColors.accentBlue,
                      padding: EdgeInsets.symmetric(
                        vertical: elderMode ? 14 : 12,
                        horizontal: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                button: true,
                label: region.syncChipLabel,
                child: InkWell(
                  onTap: _startRegionalSync,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.sync_alt_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            region.syncChipLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white70,
                          size: 13,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Search Bar
        Semantics(
          label: 'Search health records',
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) =>
                ref.read(healthRecordsProvider.notifier).setSearchQuery(v),
            decoration: InputDecoration(
              hintText: 'Search labs, medications, hospitals...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: PhaColors.textMuted,
              ),
              prefixIcon: const Icon(Icons.search, size: 19),
              suffixIcon: recordsState.searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        ref
                            .read(healthRecordsProvider.notifier)
                            .setSearchQuery('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: PhaColors.card,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: PhaColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: PhaColors.border),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Category Filter Chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: HealthRecordCategory.values.map((category) {
            final selected = recordsState.selectedCategory == category;
            return Semantics(
              button: true,
              selected: selected,
              label: 'Filter records by ${category.label}',
              child: ChoiceChip(
                label: Text(category.label),
                selected: selected,
                onSelected: (_) => ref
                    .read(healthRecordsProvider.notifier)
                    .setCategory(category),
                selectedColor: PhaColors.accentBlue,
                backgroundColor: PhaColors.card,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : PhaColors.textPrimary,
                  fontSize: elderMode ? 12.5 : 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        if (filteredRecords.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.folder_open_outlined,
                    size: 36,
                    color: PhaColors.textMuted,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No matching health records',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Try another filter or upload a new PDF, scan, or photo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: PhaColors.textMuted),
                  ),
                ],
              ),
            ),
          )
        else
          ...filteredRecords.map(
            (record) => _RecordCard(
              record: record,
              region: region,
              elderMode: elderMode,
              onTap: () => showRecordDetailSheet(context, record: record),
            ),
          ),
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.region,
    required this.elderMode,
    required this.onTap,
  });

  final HealthRecord record;
  final RegionConfig region;
  final bool elderMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final previewItem = record.items.isNotEmpty ? record.items.first : null;
    final previewText = previewItem == null
        ? null
        : '${previewItem.name}: ${HealthRecordsNotifier.formatBiomarkerValue(previewItem, region)}';

    return Semantics(
      button: true,
      label: '${record.title}, ${record.reportDate}, ${record.facilityName}',
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: PhaColors.pastelBlueBg,
                      child: Icon(
                        _iconForCategory(record.category),
                        color: PhaColors.accentBlue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.title,
                            style: TextStyle(
                              fontSize: elderMode ? 15.5 : 14.5,
                              fontWeight: FontWeight.w700,
                              color: PhaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${record.reportDate} · ${record.facilityName}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: PhaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: PhaColors.textMuted,
                    ),
                  ],
                ),
                if (previewText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    previewText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: PhaColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: PhaColors.pastelBlueBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        record.fhirSummaryBadge,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: PhaColors.deepBlue,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: PhaColors.emeraldBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        record.status.label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: PhaColors.emeraldText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconForCategory(HealthRecordCategory category) {
    switch (category) {
      case HealthRecordCategory.labReports:
        return Icons.science_outlined;
      case HealthRecordCategory.prescriptions:
        return Icons.medication_outlined;
      case HealthRecordCategory.dischargeSummaries:
        return Icons.assignment_outlined;
      case HealthRecordCategory.imaging:
        return Icons.medical_information_outlined;
      case HealthRecordCategory.vaccines:
        return Icons.vaccines_outlined;
      case HealthRecordCategory.all:
        return Icons.description_outlined;
    }
  }
}
