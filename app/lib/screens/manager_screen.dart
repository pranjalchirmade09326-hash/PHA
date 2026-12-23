import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/pha_models.dart';
import '../theme/pha_theme.dart';
import '../widgets/pha_charts.dart';
import 'subscreens/family_detail_screens.dart';
import 'subscreens/manager_detail_screens.dart';

class ManagerScreen extends StatefulWidget {
  const ManagerScreen({
    super.key,
    required this.initialSubTab,
    required this.onOpenVideoAi,
  });

  final int initialSubTab;
  final VoidCallback onOpenVideoAi;

  @override
  State<ManagerScreen> createState() => _ManagerScreenState();
}

class _ManagerScreenState extends State<ManagerScreen> {
  late int _subTab;
  late List<HabitReminder> _habits;
  late List<MealLogEntry> _meals;
  int _hydrationMl = 1500;
  final TextEditingController _reminderCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab;
    _habits = PhaStaticData.initialHabits();
    _meals = List.of(PhaStaticData.initialMeals());
    _loadHabitsFromBackend();
  }

  Future<void> _loadHabitsFromBackend() async {
    final res = await PhaApiClient.instance.getJson('/v1/manager/habits');
    if (res == null || res['habits'] is! List || !mounted) return;
    final remote = (res['habits'] as List).whereType<Map<String, dynamic>>();
    final existing = _habits.map((h) => h.title).toSet();
    final added = <HabitReminder>[];
    for (final h in remote) {
      final title = (h['title'] as String?) ?? '';
      if (title.isNotEmpty && !existing.contains(title)) {
        added.add(
          HabitReminder(
            title: title,
            time: (h['timeLabel'] as String?) ?? '20:00',
            category: (h['category'] as String?) ?? 'Wellness',
            done: h['completed'] == true,
          ),
        );
      }
    }
    if (added.isNotEmpty) {
      setState(() => _habits.addAll(added));
    }
  }

  @override
  void didUpdateWidget(covariant ManagerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubTab != widget.initialSubTab) {
      _subTab = widget.initialSubTab;
    }
  }

  @override
  void dispose() {
    _reminderCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const tabs = ['Reminders', 'Weight & Diet', 'Sleep Analysis', 'Family Care'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Health Manager',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Personalized coaching, diet, sleep & family care',
                    style: TextStyle(fontSize: 12, color: PhaColors.textMuted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: PhaColors.emeraldBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Pulse Risk: Low',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: PhaColors.emeraldText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(tabs.length, (i) {
              final active = _subTab == i;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(tabs[i]),
                  selected: active,
                  onSelected: (_) => setState(() => _subTab = i),
                  selectedColor: PhaColors.accentBlue,
                  backgroundColor: PhaColors.card,
                  labelStyle: TextStyle(
                    color: active ? Colors.white : PhaColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: active ? PhaColors.accentBlue : PhaColors.border,
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        if (_subTab == 0) _buildReminders(),
        if (_subTab == 1) _buildWeightDiet(),
        if (_subTab == 2) _buildSleepAnalysis(),
        if (_subTab == 3) _buildFamilyCare(),
      ],
    );
  }

  Widget _buildReminders() {
    final completed = _habits.where((h) => h.done).length;
    final pct = _habits.isEmpty ? 0.0 : completed / _habits.length;

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "TODAY'S HABITS · HABIT ARCHITECT",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PhaColors.textMuted,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const HabitDetailSubscreen(),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 24),
                      ),
                      child: const Text(
                        'Streaks →',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: PhaColors.pastelBlueBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${(pct * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PhaColors.deepBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$completed of ${_habits.length} completed',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 8,
                    backgroundColor: PhaColors.surfaceMuted,
                    color: PhaColors.accentBlue,
                  ),
                ),
                const SizedBox(height: 12),
                ..._habits.map(
                  (h) => InkWell(
                    onTap: () => setState(() => h.done = !h.done),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            h.done
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: h.done
                                ? PhaColors.emerald
                                : PhaColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  h.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    decoration: h.done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                Text(
                                  '${h.time} · ${h.category}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: PhaColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: h.done
                                  ? PhaColors.emeraldBg
                                  : PhaColors.pastelAmberBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              h.done ? 'Done' : 'Due',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: h.done
                                    ? PhaColors.emeraldText
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
                  'Add Proactive Health Reminder',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _reminderCtrl,
                  decoration: InputDecoration(
                    hintText: 'e.g. Evening Magnesium 200mg (18:30)',
                    filled: true,
                    fillColor: PhaColors.surfaceMuted,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final text = _reminderCtrl.text.trim();
                      if (text.isEmpty) return;
                      setState(() {
                        _habits.add(
                          HabitReminder(
                            title: text,
                            time: '18:30',
                            category: 'Proactive Reminder',
                          ),
                        );
                        _reminderCtrl.clear();
                      });
                      PhaApiClient.instance.postJson('/v1/manager/habits', {
                        'title': text,
                        'timeLabel': '18:30',
                        'category': 'Proactive Reminder',
                      });
                      _showSnack('Added reminder: $text');
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add Smart Reminder'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PhaColors.accentBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeightDiet() {
    final totalKcal = _meals.fold<int>(0, (sum, m) => sum + m.kcal);
    final totalProtein = _meals.fold<int>(0, (sum, m) => sum + m.proteinG);
    final remaining = (1850 - totalKcal).clamp(0, 1850);

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WEIGHT-LOSS COACHING · BODY COMP ASSISTANT',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: PhaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '71.4 kg',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '-2.6 kg this month · Target 68.0 kg',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: PhaColors.emeraldText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: const LinearProgressIndicator(
                    value: 0.65,
                    minHeight: 8,
                    backgroundColor: PhaColors.surfaceMuted,
                    color: PhaColors.medicalTeal,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _miniStat('$totalKcal kcal', 'eaten'),
                    const SizedBox(width: 8),
                    _miniStat('$remaining kcal', 'left'),
                    const SizedBox(width: 8),
                    _miniStat('$_hydrationMl ml', 'Hydration'),
                  ],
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Nutrition & Metabolic Dietitian',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NutritionDetailSubscreen(),
                        ),
                      ),
                      child: const Text(
                        'Meal Plan →',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _macroBar('Protein', totalProtein, 110, PhaColors.accentBlue),
                _macroBar('Carbs', 132, 190, PhaColors.medicalTeal),
                _macroBar('Healthy Fats', 38, 60, PhaColors.sleepDeep),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _meals.add(
                              const MealLogEntry(
                                name: 'Salmon & Avocado Bowl',
                                time: '19:15',
                                kcal: 480,
                                proteinG: 34,
                              ),
                            );
                          });
                          PhaApiClient.instance.postJson('/v1/manager/nutrition/meals', {
                            'name': 'Salmon & Avocado Bowl',
                            'timeLabel': '19:15',
                            'kcal': 480,
                            'proteinGrams': 34,
                          });
                        },
                        child: const Text('+ Log Salmon Bowl'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _hydrationMl += 250);
                          PhaApiClient.instance.postJson('/v1/manager/nutrition/hydration', {
                            'deltaMl': 250,
                          });
                          _showSnack('+250 ml hydration logged');
                        },
                        child: const Text('+ Water (250ml)'),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                ..._meals.map(
                  (m) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${m.time} · ${m.name}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          '${m.kcal} kcal · ${m.proteinG}g P',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: PhaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniStat(String val, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: PhaColors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              val,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: PhaColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _macroBar(String label, int current, int target, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12)),
              Text(
                '${current}g / ${target}g',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (current / target).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: PhaColors.surfaceMuted,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSleepAnalysis() {
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LAST NIGHT · SMART RING',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: PhaColors.textMuted,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '7h 42m  ·  Score 89',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: PhaColors.sleepDeep.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '23:12 – 06:54',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PhaColors.sleepDeep,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const SleepStackedBarChart(data: PhaStaticData.weeklySleep),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _SleepLegend('Deep', '1h 48m · 23%', PhaColors.sleepDeep),
                    _SleepLegend('REM', '1h 54m · 25%', PhaColors.sleepRem),
                    _SleepLegend('Light', '4h 00m · 52%', PhaColors.sleepLight),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SleepDetailSubscreen(),
              ),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.nights_stay_outlined, color: PhaColors.sleepDeep),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PHA Sleep & Circadian Coach Insight →',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Bedtime midpoint variance is under 25 mins this week. Keep caffeine cutoff before 14:00 to sustain Deep sleep >22%.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: PhaColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFamilyCare() {
    return Column(
      children: [
        const Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: PhaColors.pastelBlueBg,
              child: Text('M', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            title: Text(
              'Child Health Profile · Mia (3 yrs)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Growth: 62nd percentile · Vaccinations up to date (CDC/IAP)',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.4,
          children: [
            _ParentingTile(
              emoji: '🌡️',
              title: 'Fever Triage',
              subtitle: 'Weight-based dosing & red flags',
              bg: PhaColors.pastelPinkBg,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const FeverTriageSubscreen(),
                ),
              ),
            ),
            _ParentingTile(
              emoji: '🍎',
              title: 'Child Nutrition',
              subtitle: 'Age-appropriate meal & iron tips',
              bg: PhaColors.pastelAmberBg,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ChildNutritionSubscreen(),
                ),
              ),
            ),
            _ParentingTile(
              emoji: '💉',
              title: 'Milestones',
              subtitle: 'Immunization & growth tracking',
              bg: PhaColors.pastelBlueBg,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const MilestonesSubscreen(),
                ),
              ),
            ),
            _ParentingTile(
              emoji: '📷',
              title: 'Rash Visual Check',
              subtitle: 'Visual skin assessment',
              bg: PhaColors.pastelMintBg,
              onTap: widget.onOpenVideoAi,
            ),
          ],
        ),
      ],
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }
}

class _SleepLegend extends StatelessWidget {
  const _SleepLegend(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            Text(value,
                style:
                    const TextStyle(fontSize: 10, color: PhaColors.textMuted)),
          ],
        ),
      ],
    );
  }
}

class _ParentingTile extends StatelessWidget {
  const _ParentingTile({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.bg,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: PhaColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: PhaColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
