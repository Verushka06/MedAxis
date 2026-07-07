import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';

// ─────────────────────────────────────────────
//  DOSE TIME MODEL
// ─────────────────────────────────────────────
class DoseTime {
  int hour;
  int minute;
  bool taken;
  int snoozeCount;
  DateTime? takenAt;
  Timer? missedTimer;

  DoseTime({
    required this.hour,
    required this.minute,
    this.taken = false,
    this.snoozeCount = 0,
    this.takenAt,
  });

  Map<String, dynamic> toJson() => {
        'hour': hour,
        'minute': minute,
        'taken': taken,
        'snoozeCount': snoozeCount,
        'takenAt': takenAt?.toIso8601String(),
      };

  factory DoseTime.fromJson(Map<String, dynamic> j) => DoseTime(
        hour: j['hour'],
        minute: j['minute'],
        taken: j['taken'] ?? false,
        snoozeCount: j['snoozeCount'] ?? 0,
        takenAt: j['takenAt'] != null ? DateTime.parse(j['takenAt']) : null,
      );

  TimeOfDay get timeOfDay => TimeOfDay(hour: hour, minute: minute);

  String get label {
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }
}

// ─────────────────────────────────────────────
//  MEDICINE MODEL
// ─────────────────────────────────────────────
class Medicine {
  String id;
  String name;
  String dosage;
  String instruction;
  List<DoseTime> times;
  List<DateTime> scheduledDays;
  Color color;

  Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.instruction,
    required this.times,
    required this.scheduledDays,
    required this.color,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'dosage': dosage,
        'instruction': instruction,
        'times': times.map((t) => t.toJson()).toList(),
        'scheduledDays': scheduledDays.map((d) => d.toIso8601String()).toList(),
        'color': color.value,
      };

  factory Medicine.fromJson(Map<String, dynamic> j) => Medicine(
        id: j['id'],
        name: j['name'],
        dosage: j['dosage'] ?? '',
        instruction: j['instruction'] ?? '',
        times: (j['times'] as List).map((t) => DoseTime.fromJson(t)).toList(),
        scheduledDays: (j['scheduledDays'] as List)
            .map((d) => DateTime.parse(d))
            .toList(),
        color: Color(j['color'] ?? 0xFF0174CF),
      );

  bool isScheduledOn(DateTime date) {
    return scheduledDays.any((d) =>
        d.year == date.year && d.month == date.month && d.day == date.day);
  }
}

// ─────────────────────────────────────────────
//  STORAGE HELPER
// ─────────────────────────────────────────────
class MedStorage {
  static const _key = 'medicines_v2';

  static Future<List<Medicine>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final List decoded = json.decode(raw);
    return decoded.map((m) => Medicine.fromJson(m)).toList();
  }

  static Future<void> save(List<Medicine> meds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, json.encode(meds.map((m) => m.toJson()).toList()));
  }
}
