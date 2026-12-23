import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import '../features/health_records/widgets/health_records_vault_view.dart';
import '../models/pha_models.dart';
import '../providers/app_providers.dart';
import '../theme/pha_theme.dart';
import 'subscreens/care_detail_screens.dart';

class CareScreen extends ConsumerStatefulWidget {
  const CareScreen({
    super.key,
    required this.region,
    required this.onCycleRegion,
  });

  final PhaRegion region;
  final VoidCallback onCycleRegion;

  @override
  ConsumerState<CareScreen> createState() => _CareScreenState();
}

class _CareScreenState extends ConsumerState<CareScreen> {
  String _selectedSpecialty = 'All';
  String _selectedService = 'Specialist Telehealth Consult';
  bool _coverageChecked = false;
  late List<PharmacyRefill> _refills;

  @override
  void initState() {
    super.initState();
    _refills = PhaStaticData.initialRefills();
    _syncCareFromBackend();
  }

  Future<void> _syncCareFromBackend() async {
    final pid = PhaApiClient.instance.patientId;
    final query = pid != null ? '?patient_id=$pid' : '';
    final results = await Future.wait([
      PhaApiClient.instance.getJson('/v1/care/doctors'),
      PhaApiClient.instance.getJson('/v1/care/hospitals'),
      PhaApiClient.instance.getJson('/v1/care/pharmacy/refills$query'),
      PhaApiClient.instance.getJson('/v1/care/coverage$query'),
    ]);
    final refillsRes = results[2];
    if (refillsRes == null || !mounted) return;
    final bundle = refillsRes['bundle'];
    if (bundle is Map<String, dynamic> && bundle['entry'] is List) {
      final entries = (bundle['entry'] as List).whereType<Map<String, dynamic>>();
      final existing = _refills.map((r) => r.name.toLowerCase()).toSet();
      final added = <PharmacyRefill>[];
      for (final e in entries) {
        final res = e['resource'];
        if (res is! Map<String, dynamic>) continue;
        final med = res['medicationCodeableConcept'];
        final name = (med is Map ? (med['text'] as String?) : null) ?? 'FHIR Prescription';
        if (!existing.contains(name.toLowerCase())) {
          added.add(
            PharmacyRefill(
              name: name,
              dosage: 'FHIR MedicationRequest · Active',
              genericNote: 'Verified from FHIR R4',
              refilled: false,
            ),
          );
        }
      }
      if (added.isNotEmpty) {
        setState(() => _refills.addAll(added));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const tabs = ['Records', 'Doctors', 'Hospitals', 'Pharmacy', 'Insurance'];
    final subTab = ref.watch(shellNavigationProvider).careSubTab;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Region / Edition Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: PhaColors.pastelBlueBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: PhaColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.public, size: 18, color: PhaColors.deepBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${widget.region.label} · Emergency ${widget.region.emergencyNumber}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: PhaColors.deepBlue,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onCycleRegion,
                child: const Text(
                  'Switch Region →',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(tabs.length, (i) {
              final active = subTab == i;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(tabs[i]),
                  selected: active,
                  onSelected: (_) => ref
                      .read(shellNavigationProvider.notifier)
                      .setCareSubTab(i),
                  selectedColor: PhaColors.accentBlue,
                  backgroundColor: PhaColors.card,
                  labelStyle: TextStyle(
                    color: active ? Colors.white : PhaColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        if (subTab == 0) const HealthRecordsVaultView(),
        if (subTab == 1) _buildDoctors(),
        if (subTab == 2) _buildHospitals(),
        if (subTab == 3) _buildPharmacy(),
        if (subTab == 4) _buildInsurance(),
      ],
    );
  }

  Widget _buildDoctors() {
    final filtered = _selectedSpecialty == 'All'
        ? PhaStaticData.doctors
        : PhaStaticData.doctors
            .where((d) => d.specialty == _selectedSpecialty)
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Verified Specialists · 16 Specialties',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: PhaColors.emeraldBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Live Review',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: PhaColors.emeraldText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: PhaStaticData.specialties.map((s) {
              final active = s == _selectedSpecialty;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(s),
                  selected: active,
                  onSelected: (_) => setState(() => _selectedSpecialty = s),
                  selectedColor: PhaColors.pastelBlueBg,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? PhaColors.deepBlue : PhaColors.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Telehealth specialists available on-demand for this specialty. Tap Consult to request a pre-visit health summary.',
                style: TextStyle(fontSize: 13, color: PhaColors.textSecondary),
              ),
            ),
          ),
        ...filtered.map(
          (doc) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: PhaColors.pastelBlueBg,
                    child: Text(
                      doc.name.split(' ')[1][0],
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: PhaColors.deepBlue,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${doc.specialty} · ${doc.hospital}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: PhaColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '★ ${doc.rating} · ${doc.replyTime}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: PhaColors.emeraldText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => _showDoctorReviewSheet(doc),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PhaColors.accentBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Consult'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showDoctorReviewSheet(DoctorProfile doc) {
    bool attachSummary = true;
    String selectedSlot = 'Now (~4 min)';
    const slots = ['Now (~4 min)', 'Today 14:30', 'Today 19:00'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PhaColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'LIVE HUMAN DOCTOR REVIEW',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: PhaColors.emeraldText,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DoctorConsultSubscreen(doctor: doc),
                        ),
                      );
                    },
                    child: const Text('Full Summary →'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                doc.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${doc.specialty} · ${doc.hospital}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: PhaColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: attachSummary,
                activeColor: PhaColors.accentBlue,
                title: const Text(
                  'Attach my latest PHA AI consultation & wearable vitals summary',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                onChanged: (v) =>
                    setModalState(() => attachSummary = v ?? true),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: slots.map((s) {
                  final active = s == selectedSlot;
                  return ChoiceChip(
                    label: Text(s),
                    selected: active,
                    onSelected: (_) =>
                        setModalState(() => selectedSlot = s),
                    selectedColor: PhaColors.accentBlue,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : PhaColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final res = await PhaApiClient.instance.postJson('/v1/care/consults', {
                      'doctorName': doc.name,
                      'specialty': doc.specialty,
                      'slot': selectedSlot,
                      'mode': 'Video',
                      'patientId': PhaApiClient.instance.patientId,
                      'attachSummary': attachSummary,
                    });
                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                    final modeMsg = res != null ? ' (${res['fhirMode']})' : '';
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Live review requested with ${doc.name} ($selectedSlot)$modeMsg',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PhaColors.accentBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Confirm Consultation Request'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHospitals() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Connected Hospitals & Records',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ...PhaStaticData.hospitals.map(
          (h) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: PhaColors.pastelMintBg,
                child: Icon(Icons.local_hospital, color: PhaColors.emeraldText),
              ),
              title: Text(
                h.name,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text(
                '${h.tier}\n${h.distance} away',
                style: const TextStyle(fontSize: 11.5),
              ),
              isThreeLine: true,
              trailing: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => HospitalRegisterSubscreen(hospital: h),
                    ),
                  );
                },
                child: const Text('Register'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPharmacy() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'Pharmacy & Prescription Logistics',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '30-Min Delivery',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: PhaColors.emeraldText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._refills.map(
          (r) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              onTap: () async {
                final ordered = await Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                    builder: (_) => PharmacyDetailSubscreen(item: r),
                  ),
                );
                if (ordered == true && mounted) setState(() {});
              },
              leading: const CircleAvatar(
                backgroundColor: PhaColors.pastelAmberBg,
                child: Icon(Icons.medication, color: Color(0xFFB45309)),
              ),
              title: Text(
                r.name,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text(
                '${r.dosage}\n${r.genericNote}',
                style: const TextStyle(fontSize: 11.5),
              ),
              isThreeLine: true,
              trailing: ElevatedButton(
                onPressed: r.refilled
                    ? null
                    : () async {
                        setState(() => r.refilled = true);
                        await PhaApiClient.instance.postJson(
                          '/v1/care/pharmacy/refills/${Uri.encodeComponent(r.name)}/order',
                          {
                            'medicationName': r.name,
                            'fulfillment': '30-min Delivery',
                            'patientId': PhaApiClient.instance.patientId,
                          },
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: PhaColors.accentBlue,
                  foregroundColor: Colors.white,
                ),
                child: Text(r.refilled ? 'Ordered' : 'Refill'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInsurance() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'HEALTH COVERAGE · ${widget.region.code}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PhaColors.textMuted,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: PhaColors.emeraldBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Active Policy',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PhaColors.emeraldText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              widget.region.insuranceScheme,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pre-visit out-of-pocket estimator & direct claim verification ready.',
              style: TextStyle(fontSize: 12.5, color: PhaColors.textSecondary),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedService,
              decoration: InputDecoration(
                labelText: 'Quick Coverage Check',
                filled: true,
                fillColor: PhaColors.surfaceMuted,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Specialist Telehealth Consult',
                  child: Text('Specialist Telehealth Consult'),
                ),
                DropdownMenuItem(
                  value: 'Comprehensive Lipid & HbA1c Panel',
                  child: Text('Comprehensive Lipid & HbA1c Panel'),
                ),
                DropdownMenuItem(
                  value: 'Outpatient Cardiology Visit',
                  child: Text('Outpatient Cardiology Visit'),
                ),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() {
                    _selectedService = v;
                    _coverageChecked = false;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => setState(() => _coverageChecked = true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: PhaColors.accentBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Check Coverage'),
              ),
            ),
            if (_coverageChecked) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: PhaColors.emeraldBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '✓ Covered under ${widget.region.insuranceScheme} for "$_selectedService". Estimated out-of-pocket: 10% co-pay (Direct-Pay eligible).',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: PhaColors.emeraldText,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
