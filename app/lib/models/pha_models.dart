import 'package:flutter/material.dart';

enum PhaRegion {
  usGlobal('US / Global', 'US', '911', 'PPO / HSA-FSA'),
  inAbha('IN / ABHA', 'IN', '108', 'ABHA / Cashless TPA'),
  ukNhs('UK / NHS', 'UK', '999', 'NHS / Private'),
  euEhic('EU / EHIC', 'EU', '112', 'EHIC / Regional');

  const PhaRegion(
    this.label,
    this.code,
    this.emergencyNumber,
    this.insuranceScheme,
  );

  final String label;
  final String code;
  final String emergencyNumber;
  final String insuranceScheme;
}

class ChatMessage {
  ChatMessage({
    required this.isUser,
    required this.text,
    this.agentBadge,
    this.a2uiCardType,
    this.a2uiTitle,
    this.a2uiSubtitle,
    this.fhirSaved = false,
  });

  final bool isUser;
  final String text;
  final String? agentBadge;
  final String? a2uiCardType; // 'fhir_confirm' | 'emergency' | 'sleep_card'
  final String? a2uiTitle;
  final String? a2uiSubtitle;
  bool fhirSaved;
}

class HabitReminder {
  HabitReminder({
    required this.title,
    required this.time,
    required this.category,
    this.done = false,
  });

  final String title;
  final String time;
  final String category;
  bool done;
}

class MealLogEntry {
  const MealLogEntry({
    required this.name,
    required this.time,
    required this.kcal,
    required this.proteinG,
  });

  final String name;
  final String time;
  final int kcal;
  final int proteinG;
}

class SleepDayData {
  const SleepDayData({
    required this.day,
    required this.deepHours,
    required this.remHours,
    required this.lightHours,
  });

  final String day;
  final double deepHours;
  final double remHours;
  final double lightHours;
}

class WearableDevice {
  WearableDevice({
    required this.name,
    required this.category,
    required this.reading,
    required this.icon,
    required this.connected,
  });

  final String name;
  final String category;
  final String reading;
  final IconData icon;
  bool connected;
}

class DoctorProfile {
  const DoctorProfile({
    required this.name,
    required this.specialty,
    required this.hospital,
    required this.rating,
    required this.replyTime,
  });

  final String name;
  final String specialty;
  final String hospital;
  final double rating;
  final String replyTime;
}

class HospitalInfo {
  const HospitalInfo({
    required this.name,
    required this.tier,
    required this.distance,
    required this.fhirReady,
  });

  final String name;
  final String tier;
  final String distance;
  final bool fhirReady;
}

class PharmacyRefill {
  PharmacyRefill({
    required this.name,
    required this.dosage,
    required this.genericNote,
    this.refilled = false,
  });

  final String name;
  final String dosage;
  final String genericNote;
  bool refilled;
}

class PhaStaticData {
  PhaStaticData._();

  static List<HabitReminder> initialHabits() => [
        HabitReminder(
          title: 'Morning Vitamin D3 + Omega-3',
          time: '08:30',
          category: 'Supplement Adherence',
          done: true,
        ),
        HabitReminder(
          title: 'Hydration Check (500 ml)',
          time: '11:00',
          category: 'Hydration Monitor',
          done: true,
        ),
        HabitReminder(
          title: 'Brisk 20-Min Afternoon Walk',
          time: '16:30',
          category: 'Cardiac Readiness',
          done: false,
        ),
        HabitReminder(
          title: 'Wind-Down Mode (No Screens)',
          time: '22:15',
          category: 'Sleep & Circadian',
          done: false,
        ),
      ];

  static List<MealLogEntry> initialMeals() => const [
        MealLogEntry(
          name: 'Greek Yogurt + Berries + Chia',
          time: '08:45',
          kcal: 340,
          proteinG: 24,
        ),
        MealLogEntry(
          name: 'Grilled Paneer & Quinoa Bowl',
          time: '13:15',
          kcal: 560,
          proteinG: 36,
        ),
        MealLogEntry(
          name: 'Roasted Almonds & Green Tea',
          time: '16:00',
          kcal: 180,
          proteinG: 6,
        ),
      ];

  static const List<SleepDayData> weeklySleep = [
    SleepDayData(day: 'Mon', deepHours: 1.4, remHours: 1.6, lightHours: 3.8),
    SleepDayData(day: 'Tue', deepHours: 1.6, remHours: 1.7, lightHours: 3.9),
    SleepDayData(day: 'Wed', deepHours: 1.2, remHours: 1.4, lightHours: 3.6),
    SleepDayData(day: 'Thu', deepHours: 1.5, remHours: 1.8, lightHours: 4.0),
    SleepDayData(day: 'Fri', deepHours: 1.3, remHours: 1.5, lightHours: 3.7),
    SleepDayData(day: 'Sat', deepHours: 1.9, remHours: 2.0, lightHours: 4.2),
    SleepDayData(day: 'Sun', deepHours: 1.8, remHours: 1.9, lightHours: 4.0),
  ];

  static List<WearableDevice> initialDevices() => [
        WearableDevice(
          name: 'Smart Health Ring',
          category: 'Smart Ring · Synced',
          reading: '64 bpm · 98% SpO2',
          icon: Icons.circle_outlined,
          connected: true,
        ),
        WearableDevice(
          name: 'AI Fitness Band',
          category: 'Fitness Band · Synced',
          reading: '7,840 steps · 412 kcal',
          icon: Icons.watch_outlined,
          connected: true,
        ),
        WearableDevice(
          name: 'Smart Body Scale',
          category: 'Body Composition',
          reading: '71.4 kg · 19.8% body fat',
          icon: Icons.monitor_weight_outlined,
          connected: true,
        ),
        WearableDevice(
          name: 'Upper-Arm BP Monitor',
          category: 'Blood Pressure Monitor',
          reading: '118 / 76 mmHg',
          icon: Icons.favorite_border,
          connected: true,
        ),
        WearableDevice(
          name: 'Continuous Glucose (CGM)',
          category: 'Glucose Sensor',
          reading: '96 mg/dL · Stable',
          icon: Icons.bloodtype_outlined,
          connected: true,
        ),
        WearableDevice(
          name: 'Smart Watch Series',
          category: 'Smart Watch · Apple / Garmin',
          reading: 'VO2 Max 44 · HRV 58 ms',
          icon: Icons.watch,
          connected: true,
        ),
        WearableDevice(
          name: 'Fingertip Pulse Oximeter',
          category: 'Oximeter',
          reading: 'Disconnected',
          icon: Icons.air,
          connected: false,
        ),
        WearableDevice(
          name: 'Under-Mattress Sleep Mat',
          category: 'Sleep Sensor',
          reading: 'Disconnected',
          icon: Icons.bed_outlined,
          connected: false,
        ),
      ];

  static const List<double> hrSeries = [
    58, 56, 55, 57, 61, 68, 74, 71, 65, 63, 66, 64,
  ];
  static const List<double> spo2Series = [
    98, 98, 97, 98, 99, 98, 98, 99, 98, 98, 99, 98,
  ];
  static const List<double> hrvSeries = [
    52, 56, 61, 64, 59, 54, 49, 51, 55, 57, 58, 58,
  ];

  static const List<String> specialties = [
    'All',
    'General Medicine',
    'Cardiology',
    'Dermatology',
    'Pediatrics',
    'Orthopedics',
    'Neurology',
    'Endocrinology',
    'Gastroenterology',
    'OB/GYN',
    'Ophthalmology',
    'ENT',
    'Psychiatry',
    'Pulmonology',
    'Urology',
    'Oncology',
    'Integrative Med',
  ];

  static const List<DoctorProfile> doctors = [
    DoctorProfile(
      name: 'Dr. Sarah Patel, MD',
      specialty: 'General Medicine',
      hospital: 'Metro Care & Telehealth Clinic',
      rating: 4.9,
      replyTime: '~6 min avg reply',
    ),
    DoctorProfile(
      name: 'Dr. Lin Wei, MD',
      specialty: 'Cardiology',
      hospital: 'Heart & Vascular Institute',
      rating: 4.9,
      replyTime: '~10 min avg reply',
    ),
    DoctorProfile(
      name: 'Dr. Arjun Mehta, MD',
      specialty: 'Endocrinology',
      hospital: 'Metabolic & Thyroid Center',
      rating: 4.8,
      replyTime: '~12 min avg reply',
    ),
    DoctorProfile(
      name: 'Dr. Chen Mei, MD',
      specialty: 'Dermatology',
      hospital: 'University Skin & Laser Center',
      rating: 4.9,
      replyTime: '~8 min avg reply',
    ),
    DoctorProfile(
      name: 'Dr. Elena Rostova, MD',
      specialty: 'Pediatrics',
      hospital: 'Children’s Wellness Network',
      rating: 5.0,
      replyTime: '~5 min avg reply',
    ),
    DoctorProfile(
      name: 'Dr. Marcus Vance, MD',
      specialty: 'Orthopedics',
      hospital: 'Sports & Spine Rehab Hospital',
      rating: 4.8,
      replyTime: '~15 min avg reply',
    ),
  ];

  static const List<HospitalInfo> hospitals = [
    HospitalInfo(
      name: 'City General & Cardiac Hospital',
      tier: 'Tertiary Care · Digital Records Connected',
      distance: '2.4 km',
      fhirReady: true,
    ),
    HospitalInfo(
      name: 'University Medical Center',
      tier: 'Academic Medical Center · Connected',
      distance: '4.8 km',
      fhirReady: true,
    ),
    HospitalInfo(
      name: 'St. Jude Women & Children’s Clinic',
      tier: 'Specialty Center · Pediatrics & OB/GYN',
      distance: '6.1 km',
      fhirReady: true,
    ),
  ];

  static List<PharmacyRefill> initialRefills() => [
        PharmacyRefill(
          name: 'Vitamin D3 2000 IU Softgels',
          dosage: '1 capsule daily · 14 days left',
          genericNote: 'Cholecalciferol · Bioequivalent OTC',
        ),
        PharmacyRefill(
          name: 'Electrolyte Hydration Packets',
          dosage: 'Post-workout · 6 sachets left',
          genericNote: 'Low-sugar Na+/K+ formula',
        ),
        PharmacyRefill(
          name: 'Atorvastatin 10 mg',
          dosage: '1 tablet nightly · Prescription Verified',
          genericNote: 'Generic bioequivalent available',
        ),
      ];
}
