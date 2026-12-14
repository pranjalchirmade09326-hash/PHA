import 'package:flutter/material.dart';
import '../../theme/pha_theme.dart';

class SleepDetailSubscreen extends StatefulWidget {
  const SleepDetailSubscreen({super.key});

  @override
  State<SleepDetailSubscreen> createState() => _SleepDetailSubscreenState();
}

class _SleepDetailSubscreenState extends State<SleepDetailSubscreen> {
  final List<Map<String, dynamic>> _routine = [
    {'title': 'Caffeine cutoff before 14:00', 'done': true},
    {'title': 'Dim overhead lights at 21:45', 'done': true},
    {'title': '5-min guided box breathing', 'done': false},
    {'title': 'Bedroom temp 19–20 °C', 'done': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sleep Architecture & Recovery'),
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
                children: const [
                  Text(
                    'CIRCADIAN REGULARITY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PhaColors.textMuted,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    '92% Consistency · 0h 18m Sleep Debt',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Average bedtime: 23:14 · Average wake: 06:52 · Latency: 11 mins',
                    style: TextStyle(fontSize: 12.5, color: PhaColors.textSecondary),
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
                    'Tonight’s Wind-Down Protocol',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ..._routine.map(
                    (r) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: r['done'] as bool,
                      activeColor: PhaColors.sleepDeep,
                      title: Text(
                        r['title'] as String,
                        style: const TextStyle(fontSize: 13.5),
                      ),
                      onChanged: (v) =>
                          setState(() => r['done'] = v ?? false),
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

class NutritionDetailSubscreen extends StatefulWidget {
  const NutritionDetailSubscreen({super.key});

  @override
  State<NutritionDetailSubscreen> createState() =>
      _NutritionDetailSubscreenState();
}

class _NutritionDetailSubscreenState extends State<NutritionDetailSubscreen> {
  final List<Map<String, dynamic>> _groceries = [
    {'name': 'Wild Salmon Fillets (400g)', 'checked': true},
    {'name': 'Organic Paneer / Tofu (250g)', 'checked': true},
    {'name': 'Greek Yogurt & Chia Seeds', 'checked': false},
    {'name': 'Spinach, Avocado & Quinoa', 'checked': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal Plan & Grocery List'),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DAILY METABOLIC PLAN · 1,850 KCAL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PhaColors.textMuted,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text('• Breakfast: Greek Yogurt + Berries + Chia (340 kcal)'),
                  Text('• Lunch: Grilled Paneer & Quinoa Bowl (560 kcal)'),
                  Text('• Snack: Roasted Almonds & Green Tea (180 kcal)'),
                  Text('• Dinner: Salmon & Avocado Salad (480 kcal)'),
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
                    'Smart Grocery Checklist',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  ..._groceries.map(
                    (g) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: g['checked'] as bool,
                      activeColor: PhaColors.emerald,
                      title: Text(
                        g['name'] as String,
                        style: const TextStyle(fontSize: 13.5),
                      ),
                      onChanged: (v) =>
                          setState(() => g['checked'] = v ?? false),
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

class HabitDetailSubscreen extends StatelessWidget {
  const HabitDetailSubscreen({super.key});

  @override
  Widget build(BuildContext context) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const hits = [true, true, true, false, true, true, true];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Streaks & Adherence'),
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
                  const Text(
                    '7-DAY CONSISTENCY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PhaColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '86% Weekly Adherence · 6-Day Active Streak',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: List.generate(days.length, (i) {
                      final ok = hits[i];
                      return Column(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: ok
                                ? PhaColors.emeraldBg
                                : PhaColors.surfaceMuted,
                            child: Icon(
                              ok ? Icons.check : Icons.remove,
                              size: 16,
                              color: ok
                                  ? PhaColors.emeraldText
                                  : PhaColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            days[i],
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Adaptive Coaching Tip: On high-stress days, PHA automatically scales targets down to minimum viable habits (e.g., 10-min walk instead of 20-min) to protect your streak.',
                style: TextStyle(fontSize: 13, color: PhaColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
