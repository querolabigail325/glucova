import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> initialize() async {
    if (_initialized || !supported) return;

    tz_data.initializeTimeZones();

    final localTimezone = await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(tz.getLocation(localTimezone.identifier));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: settings);

    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (!supported) return false;

    await initialize();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (android == null) return false;

    if (await android.areNotificationsEnabled() == true) {
      return true;
    }

    return await android.requestNotificationsPermission() ?? false;
  }

  Future<bool> hasPermission() async {
    if (!supported) return false;

    await initialize();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    return await android?.areNotificationsEnabled() ?? false;
  }

  tz.TZDateTime nextOccurrence(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);

    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (!scheduled.isAfter(now)) {
      scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        hour,
        minute,
      );
    }

    return scheduled;
  }

  Future<void> scheduleDaily({required int id, required String time}) async {
    if (!supported) {
      throw UnsupportedError(
        'Notificaciones no disponibles en esta plataforma.',
      );
    }

    await initialize();

    if (!await hasPermission()) {
      throw StateError('Permiso de notificaciones desactivado.');
    }

    final parts = time.split(':');

    if (parts.length != 2) {
      throw const FormatException('Horario inválido');
    }

    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw const FormatException('Horario inválido');
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'medication_reminders',
        'Recordatorios de medicamentos',
        channelDescription: 'Recordatorios de horarios registrados en GLUCOVA',
        importance: Importance.high,
        priority: Priority.high,
        visibility: NotificationVisibility.private,
        playSound: true,
        enableVibration: true,
      ),
    );

    await _plugin.zonedSchedule(
      id: id,
      title: 'Recordatorio de GLUCOVA',
      body: 'Tienes un recordatorio programado.',
      scheduledDate: nextOccurrence(hour, minute),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel(int id) async {
    if (!supported) return;

    await initialize();

    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    if (!supported) return;

    await initialize();

    await _plugin.cancelAll();
  }
}

final notificationService = NotificationService();
