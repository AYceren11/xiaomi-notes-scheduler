import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/schedule_item.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    try {
      tz_data.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      } catch (_) {}

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(initSettings);

      final androidImpl = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();

      _initialized = true;
    } catch (_) {}
  }

  Future<void> showInstantNotification(String title, String body) async {
    if (kIsWeb) return;
    if (!_initialized) await init();

    const androidDetails = AndroidNotificationDetails(
      'xiaomi_notes_alarms',
      'Zamanlayıcı Alarmları',
      channelDescription: 'Xiaomi Notes & Scheduler etkinlik ve görev hatırlatıcıları',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  }

  Future<void> scheduleEventReminder(ScheduleItem schedule) async {
    if (kIsWeb || schedule.reminderMinutes <= 0) return;
    if (!_initialized) await init();

    try {
      final eventDateTime = DateTime(
        schedule.eventDate.year,
        schedule.eventDate.month,
        schedule.eventDate.day,
        schedule.startHour,
        schedule.startMinute,
      );
      final triggerTime = eventDateTime.subtract(Duration(minutes: schedule.reminderMinutes));
      if (triggerTime.isBefore(DateTime.now())) return;

      final tzTime = tz.TZDateTime.from(triggerTime, tz.local);

      const androidDetails = AndroidNotificationDetails(
        'xiaomi_notes_alarms',
        'Zamanlayıcı Alarmları',
        channelDescription: 'Xiaomi Notes & Scheduler etkinlik ve görev hatırlatıcıları',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );

      await _plugin.zonedSchedule(
        schedule.id > 0 ? schedule.id : DateTime.now().millisecondsSinceEpoch % 100000,
        '⏰ Hatırlatma: ${schedule.title}',
        '${schedule.formattedRange} • ${schedule.reminderMinutes} dk sonra başlıyor',
        tzTime,
        const NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  Future<void> cancelReminder(int scheduleId) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(scheduleId);
    } catch (_) {}
  }
}
