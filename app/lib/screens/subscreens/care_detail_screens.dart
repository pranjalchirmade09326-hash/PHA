import 'package:flutter/material.dart';
import '../../models/pha_models.dart';
import '../../theme/pha_theme.dart';

class DoctorConsultSubscreen extends StatefulWidget {
  const DoctorConsultSubscreen({super.key, required this.doctor});

  final DoctorProfile doctor;

  @override
  State<DoctorConsultSubscreen> createState() => _DoctorConsultSubscreenState();
}

class _DoctorConsultSubscreenState extends State<DoctorConsultSubscreen> {
  String _visitType = 'Video Telehealth';
  String _selectedSlot = 'Today · 17:30';
  bool _includeFhirSummary = true;
  bool _booked = false;

  static const _slots = [
    'Today · 17:30',
    'Today · 19:00',
    'Tomorrow · 09:30',
    'Tomorrow · 11:00',
  ];

  @override
  Widget build(BuildContext context) {
    final doc = widget.doctor;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clinician Handoff & Consult'),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: PhaColors.pastelBlueBg,
                    child: Text(
                      doc.name.split(' ')[1][0],
                      style: const TextStyle(
                        fontSize: 20,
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
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${doc.specialty} · ${doc.hospital}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: PhaColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '★ ${doc.rating} · ${doc.replyTime}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: PhaColors.emeraldText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PRE-VISIT HEALTH SUMMARY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PhaColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Situation: 3-day mild fatigue & lipid panel follow-up\n'
                    '• Background: Resting HR 64 bpm, HRV 58 ms, Sleep 7h 42m, Atorvastatin 10 mg\n'
                    '• Assessment: LDL-C 108 mg/dL (down 12 mg/dL over 6 mo)\n'
                    '• Questions: Should Atorvastatin 10 mg stay unchanged? Optimal Vitamin D3 target?',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: PhaColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _includeFhirSummary,
                    activeTrackColor: PhaColors.emerald,
                    title: const Text(
                      'Attach Digital Health Summary',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onChanged: (v) => setState(() => _includeFhirSummary = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Visit Mode & Time Slot',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'Video Telehealth',
                        label: Text('Video Telehealth'),
                      ),
                      ButtonSegment(
                        value: 'In-Person',
                        label: Text('In-Person'),
                      ),
                    ],
                    selected: {_visitType},
                    onSelectionChanged: (s) =>
                        setState(() => _visitType = s.first),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _slots.map((slot) {
                      final active = slot == _selectedSlot;
                      return ChoiceChip(
                        label: Text(slot),
                        selected: active,
                        onSelected: (_) => setState(() => _selectedSlot = slot),
                        selectedColor: PhaColors.accentBlue,
                        labelStyle: TextStyle(
                          color: active ? Colors.white : PhaColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _booked
                  ? null
                  : () {
                      setState(() => _booked = true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Booked $_visitType with ${doc.name} ($_selectedSlot)',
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
              child: Text(
                _booked
                    ? 'Consultation Confirmed ✓'
                    : 'Confirm $_visitType Booking',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HospitalRegisterSubscreen extends StatefulWidget {
  const HospitalRegisterSubscreen({super.key, required this.hospital});

  final HospitalInfo hospital;

  @override
  State<HospitalRegisterSubscreen> createState() =>
      _HospitalRegisterSubscreenState();
}

class _HospitalRegisterSubscreenState extends State<HospitalRegisterSubscreen> {
  String _department = 'General Medicine';
  bool _registered = false;

  static const _departments = [
    'General Medicine',
    'Cardiology',
    'Endocrinology',
    'Diagnostics & Lab',
  ];

  @override
  Widget build(BuildContext context) {
    final h = widget.hospital;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hospital Registration & Records'),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    h.name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${h.tier} · ${h.distance} away',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: PhaColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Department',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _departments.map((d) {
                      final active = d == _department;
                      return ChoiceChip(
                        label: Text(d),
                        selected: active,
                        onSelected: (_) => setState(() => _department = d),
                        selectedColor: PhaColors.accentBlue,
                        labelStyle: TextStyle(
                          color: active ? Colors.white : PhaColors.textPrimary,
                          fontSize: 12,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Digital Health Record Bundle Preview',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: PhaColors.deepBlue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: PhaColors.protoBar,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '{\n'
                      '  "resourceType": "Bundle",\n'
                      '  "type": "document",\n'
                      '  "entry": ["Patient", "Condition", "MedicationStatement", "Observation(HR/Sleep)"]\n'
                      '}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _registered
                  ? null
                  : () {
                      setState(() => _registered = true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Registered at ${h.name} ($_department) with Health Record Summary',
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
              child: Text(
                _registered
                    ? 'Pre-Registered & Summary Shared ✓'
                    : 'Complete Pre-Registration',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PharmacyDetailSubscreen extends StatefulWidget {
  const PharmacyDetailSubscreen({super.key, required this.item});

  final PharmacyRefill item;

  @override
  State<PharmacyDetailSubscreen> createState() =>
      _PharmacyDetailSubscreenState();
}

class _PharmacyDetailSubscreenState extends State<PharmacyDetailSubscreen> {
  String _fulfillment = '30-Min Delivery';

  @override
  Widget build(BuildContext context) {
    final r = widget.item;
    return Scaffold(
      appBar: AppBar(
        title: Text(r.name),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.dosage,
                    style: const TextStyle(
                      fontSize: 13,
                      color: PhaColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r.genericNote,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: PhaColors.emeraldText,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Safety & Interaction Check',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 6),
                  Text(
                    '✓ No major drug–drug or food interactions detected with your active medication list.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: PhaColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fulfillment Option',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: '30-Min Delivery',
                        label: Text('30-Min Delivery'),
                      ),
                      ButtonSegment(
                        value: 'Local Pickup',
                        label: Text('Local Pickup'),
                      ),
                    ],
                    selected: {_fulfillment},
                    onSelectionChanged: (s) =>
                        setState(() => _fulfillment = s.first),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: r.refilled
                          ? null
                          : () {
                              setState(() => r.refilled = true);
                              Navigator.of(context).pop(true);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PhaColors.accentBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        r.refilled
                            ? 'Refill Ordered ✓'
                            : 'Order via $_fulfillment',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
