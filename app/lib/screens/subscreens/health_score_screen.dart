import 'package:flutter/material.dart';
import '../../theme/pha_theme.dart';

class HealthScoreSubscreen extends StatelessWidget {
  const HealthScoreSubscreen({super.key});

  @override
  Widget build(BuildContext context) {
    const pillars = [
      ('Sleep & Circadian', 89, '7h 42m · 23% Deep · Low social jet lag', PhaColors.sleepDeep),
      ('Cardiac Recovery', 88, 'Resting HR 64 bpm · HRV 58 ms', PhaColors.emerald),
      ('Activity & Movement', 85, '7,840 steps · 412 kcal active', PhaColors.accentBlue),
      ('Metabolic & Nutrition', 90, 'Glucose 96 mg/dL · 1,240 kcal logged', PhaColors.medicalTeal),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Score Breakdown'),
        backgroundColor: PhaColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: PhaColors.brandGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white24,
                  child: Text(
                    '88',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Overall Health Score',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '+4 pts vs 28-day rolling baseline · Optimal readiness',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...pillars.map(
            (p) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          p.$1,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${p.$2} / 100',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: p.$4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: p.$2 / 100.0,
                        minHeight: 7,
                        backgroundColor: PhaColors.surfaceMuted,
                        color: p.$4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.$3,
                      style: const TextStyle(
                        fontSize: 12,
                        color: PhaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
