import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../theme/pha_theme.dart';

class FeverTriageSubscreen extends StatefulWidget {
  const FeverTriageSubscreen({super.key});

  @override
  State<FeverTriageSubscreen> createState() => _FeverTriageSubscreenState();
}

class _FeverTriageSubscreenState extends State<FeverTriageSubscreen> {
  double _weightKg = 14.5;
  double _tempC = 38.2;

  @override
  Widget build(BuildContext context) {
    final paracetamolMg = (_weightKg * 15).round();
    final ibuprofenMg = (_weightKg * 10).round();
    final highFever = _tempC >= 39.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fever Triage · Mia (3 yrs)'),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: highFever ? PhaColors.crimsonBg : PhaColors.pastelPinkBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: PhaColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  highFever
                      ? '⚠️ High Fever Alert (${_tempC.toStringAsFixed(1)} °C)'
                      : '🌡️ Mild-to-Moderate Fever (${_tempC.toStringAsFixed(1)} °C)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: highFever
                        ? PhaColors.crimsonText
                        : PhaColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pediatric & Family Caregiver Assistant · Weight-based educational guidance (non-diagnostic).',
                  style: TextStyle(fontSize: 12, color: PhaColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Child Weight: ${_weightKg.toStringAsFixed(1)} kg',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: _weightKg,
                    min: 6,
                    max: 35,
                    divisions: 58,
                    activeColor: PhaColors.accentBlue,
                    onChanged: (v) {
                      setState(() => _weightKg = v);
                      PhaApiClient.instance.postJson('/v1/manager/family/fever-triage', {
                        'weightKg': v,
                        'temperatureC': _tempC,
                      });
                    },
                  ),
                  Text(
                    'Temperature: ${_tempC.toStringAsFixed(1)} °C',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Slider(
                    value: _tempC,
                    min: 36.5,
                    max: 41.0,
                    divisions: 45,
                    activeColor: PhaColors.crimson,
                    onChanged: (v) {
                      setState(() => _tempC = v);
                      PhaApiClient.instance.postJson('/v1/manager/family/fever-triage', {
                        'weightKg': _weightKg,
                        'temperatureC': v,
                      });
                    },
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
                    'Weight-Based Reference Dosing (Confirm with Pediatrician)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: PhaColors.pastelBlueBg,
                      child: Icon(Icons.medication_outlined,
                          color: PhaColors.deepBlue),
                    ),
                    title: const Text('Acetaminophen / Paracetamol (15 mg/kg)'),
                    subtitle: Text('~$paracetamolMg mg every 4–6 hours (max 4 doses/24h)'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: PhaColors.pastelAmberBg,
                      child: Icon(Icons.medication, color: Color(0xFFB45309)),
                    ),
                    title: const Text('Ibuprofen (10 mg/kg, age ≥ 6 mo)'),
                    subtitle: Text('~$ibuprofenMg mg every 6–8 hours with food'),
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
                    'When to Seek Immediate Care (Red Flags)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: PhaColors.crimsonText,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text('• Difficulty breathing, grunting, or bluish lips'),
                  Text('• Persistent lethargy, stiff neck, or non-blanching rash'),
                  Text('• Fever lasting > 72 hours or signs of dehydration'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChildNutritionSubscreen extends StatefulWidget {
  const ChildNutritionSubscreen({super.key});

  @override
  State<ChildNutritionSubscreen> createState() =>
      _ChildNutritionSubscreenState();
}

class _ChildNutritionSubscreenState extends State<ChildNutritionSubscreen> {
  final List<Map<String, dynamic>> _items = [
    {'title': 'Iron-rich Breakfast (Oats + Berries)', 'done': true},
    {'title': 'Calcium / Dairy or Fortified Milk (350 ml)', 'done': true},
    {'title': 'Vitamin C + Lentil Khichdi / Dal Lunch', 'done': false},
    {'title': 'Afternoon Fruit + Hydration (250 ml)', 'done': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Child Nutrition · Mia (3 yrs)'),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: PhaColors.pastelAmberBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: PhaColors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🍎 Daily Pediatric Targets (Age 3)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 6),
                Text(
                  '1,150 kcal · 16g Protein · 7 mg Iron · 700 mg Calcium · 900 ml Fluids',
                  style: TextStyle(fontSize: 12.5, color: PhaColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: _items.map((item) {
                final done = item['done'] as bool;
                return CheckboxListTile(
                  value: done,
                  activeColor: PhaColors.emerald,
                  title: Text(
                    item['title'] as String,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onChanged: (v) => setState(() => item['done'] = v ?? false),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class MilestonesSubscreen extends StatelessWidget {
  const MilestonesSubscreen({super.key});

  @override
  Widget build(BuildContext context) {
    const vaccines = [
      ('DTaP (4th Dose)', 'Completed · 18 mo', true),
      ('MMR & Varicella', 'Completed · 15 mo', true),
      ('Annual Influenza Shot', 'Due this month', false),
      ('DTaP / IPV Booster', 'Scheduled · Age 4–6 yrs', false),
    ];

    const milestones = [
      'Speaks in 3–4 word sentences clearly',
      'Climbs stairs alternating feet',
      'Copies a circle and stacks 6+ blocks',
      'Growth: 62nd percentile height, 58th percentile weight',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Milestones & Immunizations'),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'IMMUNIZATION CALENDAR (CDC / NHS / IAP)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: PhaColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          ...vaccines.map(
            (v) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(
                  v.$3 ? Icons.verified : Icons.schedule,
                  color: v.$3 ? PhaColors.emerald : PhaColors.accentBlue,
                ),
                title: Text(
                  v.$1,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(v.$2, style: const TextStyle(fontSize: 12)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '3-YEAR DEVELOPMENTAL MILESTONES',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: PhaColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: milestones
                    .map(
                      (m) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                size: 17, color: PhaColors.emerald),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(m, style: const TextStyle(fontSize: 13)),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
