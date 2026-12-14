import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/app_providers.dart';
import '../../../theme/pha_theme.dart';
import '../models/health_record_models.dart';
import '../providers/health_records_provider.dart';

void showRecordDetailSheet(
  BuildContext context, {
  required HealthRecord record,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: PhaColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.78,
      child: _RecordDetailSheet(record: record),
    ),
  );
}

class _RecordDetailSheet extends ConsumerWidget {
  const _RecordDetailSheet({required this.record});

  final HealthRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final region = ref.watch(regionConfigProvider);
    final elderMode = ref.watch(elderModeProvider);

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
                      child: Text(
                        record.title,
                        style: TextStyle(
                          fontSize: elderMode ? 19 : 17,
                          fontWeight: FontWeight.w800,
                          color: PhaColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close record details',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _TagChip(
                      label: record.fhirSummaryBadge,
                      bg: PhaColors.pastelBlueBg,
                      fg: PhaColors.deepBlue,
                    ),
                    _TagChip(
                      label: record.status.label,
                      bg: PhaColors.emeraldBg,
                      fg: PhaColors.emeraldText,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${record.reportDate} · ${record.facilityName} · ${record.sourceLabel}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: PhaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: PhaColors.border),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (record.items.isEmpty)
                  const Text(
                    'DocumentReference stored in your FHIR R4 Vault.',
                    style: TextStyle(fontSize: 13, color: PhaColors.textMuted),
                  )
                else
                  ...record.items.map((item) {
                    final displayVal =
                        HealthRecordsNotifier.formatBiomarkerValue(
                      item,
                      region,
                    );
                    final flagColor = switch (item.flag) {
                      BiomarkerFlag.normal => PhaColors.emeraldText,
                      BiomarkerFlag.high => PhaColors.crimsonText,
                      BiomarkerFlag.low => PhaColors.deepBlue,
                    };
                    final flagBg = switch (item.flag) {
                      BiomarkerFlag.normal => PhaColors.emeraldBg,
                      BiomarkerFlag.high => PhaColors.crimsonBg,
                      BiomarkerFlag.low => PhaColors.pastelBlueBg,
                    };
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: PhaColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: PhaColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: TextStyle(
                                    fontSize: elderMode ? 15 : 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.codeSystem} ${item.code}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: PhaColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                displayVal,
                                style: TextStyle(
                                  fontSize: elderMode ? 15 : 14,
                                  fontWeight: FontWeight.w800,
                                  color: PhaColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: flagBg,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.flag.label,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: flagColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: const BoxDecoration(
              color: PhaColors.card,
              border: Border(top: BorderSide(color: PhaColors.border)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: Semantics(
                button: true,
                label: 'Ask AI About This Report',
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    ref
                        .read(shellNavigationProvider.notifier)
                        .askAiAboutPrompt(
                          'Explain my ${record.title} (${record.reportDate}) from ${record.facilityName}',
                        );
                  },
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('Ask AI About This Report'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PhaColors.accentBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
