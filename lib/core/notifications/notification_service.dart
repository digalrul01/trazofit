import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) {
      return;
    }

    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings();
    const windows = WindowsInitializationSettings(
      appName: 'Trazofit',
      appUserModelId: 'Trazofit.Trazofit.App',
      guid: '0f7e1f1f-9e18-4d43-9db6-6a755c75e6cb',
    );
    const settings = InitializationSettings(
      android: android,
      iOS: darwin,
      macOS: darwin,
      windows: windows,
    );

    await _plugin.initialize(settings: settings);
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _initialized = true;
  }

  static const int workoutRestNotificationId = 9001;

  NotificationDetails _workoutRestDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        'workout_rest',
        'Descansos',
        channelDescription: 'Avisos del temporizador de descanso',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
      windows: WindowsNotificationDetails(
        subtitle: 'Descanso',
        duration: WindowsNotificationDuration.short,
      ),
    );
  }

  Future<void> showWorkoutRestDone({String? title, String? body}) async {
    await initialize();
    await _plugin.show(
      id: workoutRestNotificationId,
      title: title ?? 'Descanso terminado',
      body: body ?? 'Vamos a por la siguiente serie.',
      notificationDetails: _workoutRestDetails(),
    );
  }

  Future<void> scheduleWorkoutRestDone({
    required DateTime scheduledAt,
    String? title,
    String? body,
  }) async {
    if (kIsWeb) {
      return;
    }
    await initialize();
    final target = tz.TZDateTime.from(scheduledAt, tz.local);
    final now = tz.TZDateTime.now(tz.local);
    if (!target.isAfter(now)) {
      return;
    }
    await _plugin.zonedSchedule(
      id: workoutRestNotificationId,
      title: title ?? 'Descanso terminado',
      body: body ?? 'Vamos a por la siguiente serie.',
      scheduledDate: target,
      notificationDetails: _workoutRestDetails(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelWorkoutRestDone() async {
    if (kIsWeb) {
      return;
    }
    await _plugin.cancel(id: workoutRestNotificationId);
  }

  Future<void> scheduleDailyReminder({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    await initialize();

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'fitness_reminders',
          'Recordatorios fitness',
          channelDescription: 'Recordatorios de hábitos y entrenamientos',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
        windows: WindowsNotificationDetails(
          subtitle: 'Recordatorio',
          duration: WindowsNotificationDuration.short,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> scheduleWeeklyReminder({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  }) async {
    await initialize();

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    final dayOffset = (weekday - scheduled.weekday) % 7;
    scheduled = scheduled.add(Duration(days: dayOffset));
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 7));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'fitness_reminders',
          'Recordatorios fitness',
          channelDescription: 'Recordatorios de hábitos y entrenamientos',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
        windows: WindowsNotificationDetails(
          subtitle: 'Recordatorio',
          duration: WindowsNotificationDuration.short,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> cancel(int id) async {
    await _plugin.cancel(id: id);
  }

  Future<void> cancelReminderSeries({required int baseId}) async {
    for (var offset = 0; offset <= 7; offset++) {
      await _plugin.cancel(id: baseId + offset);
    }
  }
}
