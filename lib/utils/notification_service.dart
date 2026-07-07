import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/medicine.dart';

// ─────────────────────────────────────────────
//  GLOBALS
// ─────────────────────────────────────────────
final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

const String medChannelId = 'med_alarm_channel_v8';
const String caregiverEmail = 'veruf05@gmail.com';

// EmailJS credentials
const String emailJsServiceId = 'service_dauh81c';
const String emailJsTemplateId = 'template_5bz5jna';
const String emailJsPublicKey = 'JjgOrrSulh_uhh2uA';

// ─────────────────────────────────────────────
//  EMAIL HELPER
// ─────────────────────────────────────────────
Future<void> sendCaregiverEmail({
  required String subject,
  required String message,
}) async {
  try {
    final response = await http.post(
      Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'service_id': emailJsServiceId,
        'template_id': emailJsTemplateId,
        'user_id': emailJsPublicKey,
        'template_params': {
          'to_email': caregiverEmail,
          'subject': subject,
          'message': message,
        },
      }),
    );
    if (response.statusCode == 200) {
      debugPrint('📧 Email sent: $subject');
    } else {
      debugPrint('❌ Email failed: ${response.statusCode}');
    }
  } catch (e) {
    debugPrint('❌ Email exception: $e');
  }
}

// ─────────────────────────────────────────────
//  SCHEDULE REGULAR NOTIFICATION
// ─────────────────────────────────────────────
Future<void> scheduleNotification(
    Medicine med, DoseTime dose, DateTime day) async {
  final scheduled = tz.TZDateTime(
    tz.local,
    day.year,
    day.month,
    day.day,
    dose.hour,
    dose.minute,
  );

  final now = tz.TZDateTime.now(tz.local);
  if (scheduled.isBefore(now)) return;

  final int id =
      '${med.id}${dose.hour}${dose.minute}${day.day}'.hashCode.abs() % 100000;

  await notificationsPlugin.zonedSchedule(
    id,
    '💊 Time for ${med.name}',
    '${med.dosage} — ${med.instruction.isNotEmpty ? med.instruction : "Take your medicine"}',
    scheduled,
    NotificationDetails(
      android: AndroidNotificationDetails(
        medChannelId,
        'Urgent Medicine Alarm',
        channelDescription: 'High-priority medicine reminders.',
        importance: Importance.max,
        priority: Priority.max,
        fullScreenIntent: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
        ticker: 'Medicine Reminder',
        actions: [
          AndroidNotificationAction('taken', '✅ Taken',
              showsUserInterface: true),
          AndroidNotificationAction('snooze', '⏰ Snooze 10 min',
              showsUserInterface: true),
        ],
      ),
    ),
    uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
    androidScheduleMode: AndroidScheduleMode.alarmClock,
    payload: json
        .encode({'medId': med.id, 'hour': dose.hour, 'minute': dose.minute}),
  );

  debugPrint('✅ Scheduled ${med.name} for $scheduled');
}

// ─────────────────────────────────────────────
//  SCHEDULE SNOOZE NOTIFICATION
// ─────────────────────────────────────────────
Future<void> scheduleSnoozeNotification(Medicine med, DoseTime dose) async {
  final snoozeTime =
      tz.TZDateTime.now(tz.local).add(const Duration(minutes: 10));

  final int id =
      '${med.id}${dose.hour}${dose.minute}snooze${dose.snoozeCount}'
          .hashCode
          .abs() %
          100000;

  await notificationsPlugin.zonedSchedule(
    id,
    '💊 Snooze Reminder: ${med.name}',
    "Don't forget your ${med.dosage}!",
    snoozeTime,
    NotificationDetails(
      android: AndroidNotificationDetails(
        medChannelId,
        'Urgent Medicine Alarm',
        importance: Importance.max,
        priority: Priority.max,
        fullScreenIntent: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        actions: [
          AndroidNotificationAction('taken', '✅ Taken',
              showsUserInterface: true),
          AndroidNotificationAction('snooze', '⏰ Snooze 10 min',
              showsUserInterface: true),
        ],
      ),
    ),
    uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
    androidScheduleMode: AndroidScheduleMode.alarmClock,
  );

  debugPrint('⏰ Snooze scheduled for ${med.name} at $snoozeTime');
}

// ─────────────────────────────────────────────
//  COLOR PALETTE
// ─────────────────────────────────────────────
const List<Color> pillColors = [
  Color(0xFF0174CF),
  Color(0xFF10B981),
  Color(0xFFF59E0B),
  Color(0xFFEF4444),
  Color(0xFF8B5CF6),
  Color(0xFFEC4899),
];
