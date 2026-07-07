import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'dart:io';
import 'screens/splash_screen.dart';
import 'utils/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  tz_data.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

  const AndroidNotificationChannel medChannel = AndroidNotificationChannel(
    medChannelId,
    'Urgent Medicine Alarm',
    description: 'High-priority medicine reminders.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
    showBadge: true,
  );

  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initSettings =
      InitializationSettings(android: androidInit);

  await notificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      debugPrint('Notification tapped: ${response.payload}');
    },
  );

  if (Platform.isAndroid) {
    final androidPlugin = notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(medChannel);
    await androidPlugin?.requestNotificationsPermission();

    try {
      final bool? canSchedule =
          await (androidPlugin as dynamic).canScheduleExactAlarms();
      if (canSchedule == false) {
        await (androidPlugin as dynamic).requestExactAlarmsPermission();
      }
    } catch (e) {
      debugPrint('Exact Alarm check failed: $e');
    }
  }

  runApp(const MedAxisApp());
}

class MedAxisApp extends StatelessWidget {
  const MedAxisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MedAxis',
      theme: ThemeData(
        primaryColor: const Color(0xFF0174CF),
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0174CF),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const SplashScreen(),
    );
  }
}
