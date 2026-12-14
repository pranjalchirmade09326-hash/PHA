import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/app_providers.dart';
import '../../../theme/pha_theme.dart';
import '../models/health_record_models.dart';
import '../providers/health_records_provider.dart';

/// Launches the Human-in-the-Loop FHIR Review & Confirm Bottom Sheet.
/// Returns the saved [HealthRecord] if confirmed, or null if discarded.
Future<HealthRecord?> showFhirReviewSheet(
  BuildContext context, {
  required ExtractedFhirDraft initialDraft,
}) {
  return showModalBottomSheet<HealthRecord>(
    context: context,
    isScrollControlled: true,
    backgroundColor: PhaColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.9,
      child: _FhirReviewSheet(initialDraft: initialDraft),
    ),
  );
}

class _FhirReviewSheet extends ConsumerStatefulWidget {
  const _FhirReviewSheet({required this.initialDraft});

  final ExtractedFhirDraft initialDraft;

  @override
  ConsumerState<_FhirReviewSheet> createState() => _FhirReviewSheetState();
}

class _FhirReviewSheetState extends ConsumerState<_FhirReviewSheet> {
  late RecordIngestionStatus _stepStatus;
  late HealthRecordCategory _documentType;
  late TextEditingController _titleCtrl;
  late TextEditingController _dateCtrl;
  late TextEditingController _facilityCtrl;
  late List<ExtractedBiomarker> _items;
  late List<TextEditingController> _nameCtrls;
  late List<TextEditingController> _valueCtrls;
  late List<TextEditingController> _unitCtrls;

  Timer? _extractTimer;
  Timer? _readyTimer;

  @override
  void initState() {
    super.initState();
    final d = widget.initialDraft;
    _stepStatus = d.status == RecordIngestionStatus.pendingReview
        ? RecordIngestionStatus.pendingReview
        : RecordIngestionStatus.uploading;

    _documentType = d.documentType == HealthRecordCategory.all
        ? HealthRecordCategory.labReports
        : d.documentType;
    _titleCtrl = TextEditingController(text: d.documentTitle);
    _dateCtrl = TextEditingController(text: d.reportDate);
    _facilityCtrl = TextEditingController(text: d.facilityName);
    _items = List<ExtractedBiomarker>.from(d.items);

    _nameCtrls =
        _items.map((e) => TextEditingController(text: e.name)).toList();
    _valueCtrls =
        _items.map((e) => TextEditingController(text: e.value)).toList();
    _unitCtrls =
        _items.map((e) => TextEditingController(text: e.unit)).toList();

    if (_stepStatus != RecordIngestionStatus.pendingReview) {
      _extractTimer = Timer(const Duration(milliseconds: 450), () {
        if (mounted) {
          setState(() => _stepStatus = RecordIngestionStatus.extracting);
        }
      });
      _readyTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) {
          setState(() => _stepStatus = RecordIngestionStatus.pendingReview);
        }
      });
    }
  }

  @override
  void dispose() {
    _extractTimer?.cancel();
    _readyTimer?.cancel();
    _titleCtrl.dispose();
    _dateCtrl.dispose();
    _facilityCtrl.dispose();
    for (final c in _nameCtrls) {
      c.dispose();
    }
    for (final c in _valueCtrls) {
      c.dispose();
    }
    for (final c in _unitCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _confirmAndSave() {
    final updatedItems = List<ExtractedBiomarker>.generate(_items.length, (i) {
      final item = _items[i];
      return item.copyWith(
        name: _nameCtrls[i].text.trim().isEmpty
            ? item.name
            : _nameCtrls[i].text.trim(),
        value: _valueCtrls[i].text.trim(),
        unit: _unitCtrls[i].text.trim(),
      );
    });

    final draft = widget.initialDraft.copyWith(
      documentTitle: _titleCtrl.text.trim(),
      documentType: _documentType,
      reportDate: _dateCtrl.text.trim(),
      facilityName: _facilityCtrl.text.trim(),
      primaryResource: _documentType.defaultResourceType,
      status: RecordIngestionStatus.savedToFhir,
      items: updatedItems,
    );

    final saved =
        ref.read(healthRecordsProvider.notifier).confirmAndSaveDraft(draft);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved "${saved.title}" to FHIR Health Record (${saved.fhirSummaryBadge})',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final elderMode = ref.watch(elderModeProvider);
    final isReady = _stepStatus == RecordIngestionStatus.pendingReview;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: PhaColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'FHIR Record Review',
                          style: TextStyle(
                            fontSize: elderMode ? 19 : 17,
                            fontWeight: FontWeight.w800,
                            color: PhaColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close review sheet',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _IngestionStepper(status: _stepStatus),
              ],
            ),
          ),
          const Divider(height: 1, color: PhaColors.border),
          Expanded(
            child: !isReady
                ? _ExtractingPlaceholder(
                    status: _stepStatus,
                    fileName: widget.initialDraft.fileName,
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      14,
                      20,
                      20 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: PhaColors.pastelBlueBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Verify OCR-extracted fields and correct any typos before committing to your FHIR R4 Health Record.',
                          style: TextStyle(
                            fontSize: 12,
                            color: PhaColors.deepBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Semantics(
                        label: 'Document Title',
                        child: TextFormField(
                          controller: _titleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Document Title',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        label: 'Document Type',
                        child: DropdownButtonFormField<HealthRecordCategory>(
                          initialValue: _documentType,
                          decoration: const InputDecoration(
                            labelText: 'Document Type',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: HealthRecordCategory.values
                              .where((c) => c != HealthRecordCategory.all)
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.label),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _documentType = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 340 || elderMode;
                          final dateField = Semantics(
                            label: 'Report Date',
                            child: TextFormField(
                              controller: _dateCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Report Date',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          );
                          final facilityField = Semantics(
                            label: 'Lab or Hospital Name',
                            child: TextFormField(
                              controller: _facilityCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Lab / Hospital Name',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          );
                          if (narrow) {
                            return Column(
                              children: [
                                dateField,
                                const SizedBox(height: 12),
                                facilityField,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(flex: 2, child: dateField),
                              const SizedBox(width: 10),
                              Expanded(flex: 3, child: facilityField),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Extracted Biomarkers / Medications (${_items.length})',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: PhaColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...List.generate(_items.length, (i) {
                        final item = _items[i];
                        return _EditableBiomarkerCard(
                          item: item,
                          nameCtrl: _nameCtrls[i],
                          valueCtrl: _valueCtrls[i],
                          unitCtrl: _unitCtrls[i],
                          elderMode: elderMode,
                          onFlagChanged: (newFlag) {
                            setState(() {
                              _items[i] = item.copyWith(flag: newFlag);
                            });
                          },
                        );
                      }),
                    ],
                  ),
          ),
          if (isReady)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: PhaColors.card,
                border: Border(top: BorderSide(color: PhaColors.border)),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stackButtons =
                      constraints.maxWidth < 340 || elderMode;
                  final discardBtn = Semantics(
                    button: true,
                    label: 'Discard extracted draft',
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PhaColors.textSecondary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Discard'),
                    ),
                  );
                  final confirmBtn = Semantics(
                    button: true,
                    label: 'Confirm and Save to FHIR Record',
                    child: ElevatedButton.icon(
                      onPressed: _confirmAndSave,
                      icon: const Icon(Icons.verified_outlined, size: 18),
                      label: const Text('Confirm & Save to FHIR Record'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PhaColors.accentBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  );

                  if (stackButtons) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        confirmBtn,
                        const SizedBox(height: 8),
                        discardBtn,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      discardBtn,
                      const SizedBox(width: 10),
                      Expanded(child: confirmBtn),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _IngestionStepper extends StatelessWidget {
  const _IngestionStepper({required this.status});

  final RecordIngestionStatus status;

  @override
  Widget build(BuildContext context) {
    final step = switch (status) {
      RecordIngestionStatus.uploading => 0,
      RecordIngestionStatus.extracting => 1,
      RecordIngestionStatus.pendingReview ||
      RecordIngestionStatus.savedToFhir =>
        2,
    };

    const labels = ['Uploading', 'AI Extracting', 'Ready to Review'];
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: List.generate(labels.length, (i) {
        final active = i <= step;
        final current = i == step;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active ? PhaColors.pastelBlueBg : PhaColors.background,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: current ? PhaColors.accentBlue : PhaColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                i < step
                    ? Icons.check_circle
                    : current
                        ? Icons.radio_button_checked
                        : Icons.circle_outlined,
                size: 14,
                color: active ? PhaColors.accentBlue : PhaColors.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                labels[i],
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: current ? FontWeight.w700 : FontWeight.w600,
                  color: active ? PhaColors.deepBlue : PhaColors.textMuted,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _ExtractingPlaceholder extends StatelessWidget {
  const _ExtractingPlaceholder({required this.status, this.fileName});

  final RecordIngestionStatus status;
  final String? fileName;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: PhaColors.accentBlue),
            const SizedBox(height: 16),
            Text(
              status == RecordIngestionStatus.uploading
                  ? 'Uploading ${fileName ?? 'medical document'}...'
                  : 'AI Extracting LOINC & RxNorm FHIR entities...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'You will review and confirm every field before saving.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: PhaColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableBiomarkerCard extends StatelessWidget {
  const _EditableBiomarkerCard({
    required this.item,
    required this.nameCtrl,
    required this.valueCtrl,
    required this.unitCtrl,
    required this.elderMode,
    required this.onFlagChanged,
  });

  final ExtractedBiomarker item;
  final TextEditingController nameCtrl;
  final TextEditingController valueCtrl;
  final TextEditingController unitCtrl;
  final bool elderMode;
  final ValueChanged<BiomarkerFlag> onFlagChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PhaColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PhaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: PhaColors.pastelBlueBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${item.codeSystem} ${item.code}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: PhaColors.deepBlue,
                  ),
                ),
              ),
              if (item.referenceRange != null)
                Text(
                  'Ref: ${item.referenceRange}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: PhaColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            label: 'Biomarker name for ${item.name}',
            child: TextFormField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Biomarker / Medication',
                border: OutlineInputBorder(),
                isDense: true,
                filled: true,
                fillColor: PhaColors.card,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Semantics(
                  label: 'Value for ${item.name}',
                  child: TextFormField(
                    key: Key('biomarker_value_${item.id}'),
                    controller: valueCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Value',
                      border: OutlineInputBorder(),
                      isDense: true,
                      filled: true,
                      fillColor: PhaColors.card,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Semantics(
                  label: 'Unit for ${item.name}',
                  child: TextFormField(
                    controller: unitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      border: OutlineInputBorder(),
                      isDense: true,
                      filled: true,
                      fillColor: PhaColors.card,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: BiomarkerFlag.values.map((flag) {
              final selected = item.flag == flag;
              final activeColor = switch (flag) {
                BiomarkerFlag.normal => PhaColors.emerald,
                BiomarkerFlag.high => PhaColors.crimson,
                BiomarkerFlag.low => PhaColors.accentBlue,
              };
              return Semantics(
                button: true,
                selected: selected,
                label: 'Set ${item.name} flag to ${flag.label}',
                child: ChoiceChip(
                  label: Text(flag.label),
                  selected: selected,
                  onSelected: (_) => onFlagChanged(flag),
                  selectedColor: activeColor,
                  backgroundColor: PhaColors.card,
                  labelStyle: TextStyle(
                    fontSize: elderMode ? 12 : 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : PhaColors.textPrimary,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
