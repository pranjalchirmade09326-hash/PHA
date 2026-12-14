import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/pha_models.dart';
import '../../providers/app_providers.dart';
import '../../theme/pha_theme.dart';
import '../health_records/providers/health_records_provider.dart';
import '../health_records/widgets/fhir_review_sheet.dart';
import '../health_records/widgets/upload_source_sheet.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    this.initialStep = 0,
    this.onComplete,
  });

  final int initialStep;
  final VoidCallback? onComplete;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late int _step;
  bool _wearableConnected = false;
  bool _healthIdConnected = false;

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep.clamp(0, 2);
  }

  Future<void> _uploadPastRecords() async {
    final picked = await showUploadSourceSheet(context, ref);
    if (picked == null || !mounted) return;
    final region = ref.read(regionConfigProvider);
    final draft = ref.read(healthRecordsProvider.notifier).createSampleDraft(
          sourceType: picked.sourceType,
          region: region,
          fileName: picked.fileName,
        );
    await showFhirReviewSheet(context, initialDraft: draft);
  }

  void _finish() {
    if (widget.onComplete != null) {
      widget.onComplete!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final region = ref.watch(regionConfigProvider);
    final elderMode = ref.watch(elderModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PHA Setup'),
        actions: [
          TextButton(
            onPressed: _finish,
            child: const Text('Done'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: List.generate(3, (i) {
                  final active = i <= _step;
                  return Expanded(
                    child: Container(
                      height: 5,
                      margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: active ? PhaColors.accentBlue : PhaColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              Text(
                'Step ${_step + 1} of 3',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: PhaColors.accentBlue,
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: SingleChildScrollView(
                  child: switch (_step) {
                    0 => _buildStep1(region),
                    1 => _buildStep2(elderMode),
                    _ => _buildStep3(region, elderMode),
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () {
                      if (_step < 2) {
                        setState(() => _step++);
                      } else {
                        _finish();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PhaColors.accentBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(_step < 2 ? 'Continue' : 'Finish Setup'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(RegionConfig region) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose Your Care Region',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Clinical units (mg/dL vs mmol/L), emergency numbers, and health record sync adapt automatically.',
          style: TextStyle(fontSize: 13, color: PhaColors.textMuted),
        ),
        const SizedBox(height: 16),
        ...PhaRegion.values.map((r) {
          final selected = r == region.region;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(
                r.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('Emergency ${r.emergencyNumber} · ${r.insuranceScheme}'),
              trailing: Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? PhaColors.accentBlue : PhaColors.textMuted,
              ),
              onTap: () =>
                  ref.read(regionConfigProvider.notifier).selectRegion(r),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStep2(bool elderMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Display & Accessibility',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Enable Elder Mode for larger typography, spacious buttons, and simplified quick-call cards.',
          style: TextStyle(fontSize: 13, color: PhaColors.textMuted),
        ),
        const SizedBox(height: 16),
        Card(
          child: SwitchListTile(
            title: const Text(
              'Elder Mode (1.15x - 1.25x friendly)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Larger tap targets and high-contrast layout'),
            value: elderMode,
            onChanged: (v) => ref.read(elderModeProvider.notifier).set(v),
          ),
        ),
      ],
    );
  }

  Widget _buildStep3(RegionConfig region, bool elderMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Connect Wearables & Past Records',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Sync your wearable, link your regional Health ID, or upload past lab reports and prescriptions.',
          style: TextStyle(fontSize: 13, color: PhaColors.textMuted),
        ),
        const SizedBox(height: 16),
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: const Icon(Icons.watch_outlined, color: PhaColors.accentBlue),
            title: const Text(
              'Connect Wearable (Apple Watch / Fitbit / Oura)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            trailing: Switch(
              value: _wearableConnected,
              onChanged: (v) => setState(() => _wearableConnected = v),
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 14),
          child: ListTile(
            leading: const Icon(Icons.health_and_safety_outlined,
                color: PhaColors.medicalTeal),
            title: Text(
              region.syncChipLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            trailing: Switch(
              value: _healthIdConnected,
              onChanged: (v) => setState(() => _healthIdConnected = v),
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: Semantics(
            button: true,
            label: 'Upload Past Records',
            child: ElevatedButton.icon(
              onPressed: _uploadPastRecords,
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Upload Past Records'),
              style: ElevatedButton.styleFrom(
                backgroundColor: PhaColors.accentBlue,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  vertical: elderMode ? 16 : 14,
                  horizontal: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
