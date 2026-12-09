import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../localization/app_translations.dart';
import '../models/app_models.dart';

class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    AppTranslations? translations,
    TargetPlatform? platformOverride,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _translations =
           translations ?? AppTranslations(ExerciseCatalogLanguage.spanish),
       _platformOverride = platformOverride;

  final FlutterLocalNotificationsPlugin _plugin;
  final TargetPlatform? _platformOverride;
  AppTranslations _translations;

  bool _initialized = false;
  Future<void>? _initializing;
  String? _activeWorkoutSignature;
  static bool _pendingWorkoutTap = false;
  static void Function()? _activeWorkoutTapHandler;

  TargetPlatform get _effectivePlatform =>
      _platformOverride ?? defaultTargetPlatform;

  void updateTranslations(AppTranslations translations) {
    _translations = translations;
  }

  static void setActiveWorkoutTapHandler(void Function()? handler) {
    _activeWorkoutTapHandler = handler;
    if (_pendingWorkoutTap && handler != null) {
      _pendingWorkoutTap = false;
      handler();
    }
  }

  Future<void> initialize() {
    if (_initialized || kIsWeb) {
      return Future<void>.value();
    }
    final inFlight = _initializing;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _performInitialize().whenComplete(() {
      _initializing = null;
    });
    _initializing = future;
    return future;
  }

  Future<void> _performInitialize() async {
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

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );
    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchDetails?.notificationResponse?.payload == 'active_workout') {
      _handleNotificationResponse(launchDetails!.notificationResponse!);
    }
    _initialized = true;
  }

  static const int workoutRestNotificationId = 9001;
  static const int activeWorkoutNotificationId = 9002;

  void _handleNotificationResponse(NotificationResponse response) {
    if (response.payload != 'active_workout') return;
    final handler = _activeWorkoutTapHandler;
    if (handler == null) {
      _pendingWorkoutTap = true;
      return;
    }
    handler();
  }

  Future<void> requestWorkoutNotificationPermission() async {
    if (kIsWeb || _effectivePlatform != TargetPlatform.android) return;
    await initialize();
    final preferences = await SharedPreferences.getInstance();
    const requestKey = 'workout_notification_permission_requested';
    if (preferences.getBool(requestKey) ?? false) return;
    final status = await Permission.notification.status;
    if (!status.isGranted) {
      await Permission.notification.request();
    }
    await preferences.setBool(requestKey, true);
  }

  Future<void> showActiveWorkout({
    required String title,
    required String body,
    DateTime? targetEndTime,
  }) async {
    if (kIsWeb || _effectivePlatform != TargetPlatform.android) return;
    final signature =
        '$title\u0000$body\u0000${targetEndTime?.millisecondsSinceEpoch}';
    if (signature == _activeWorkoutSignature) return;
    await initialize();
    final tr = _translations;
    await _plugin.show(
      id: activeWorkoutNotificationId,
      title: title,
      body: body,
      payload: 'active_workout',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'workout_active',
          tr.activeWorkoutChannelName,
          channelDescription: tr.activeWorkoutChannelDescription,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          usesChronometer: targetEndTime != null,
          chronometerCountDown: targetEndTime != null,
          showWhen: targetEndTime != null,
          when: targetEndTime?.millisecondsSinceEpoch,
        ),
      ),
    );
    _activeWorkoutSignature = signature;
  }

  Future<void> cancelActiveWorkout() async {
    if (kIsWeb) return;
    await initialize();
    await _plugin.cancel(id: activeWorkoutNotificationId);
    _activeWorkoutSignature = null;
  }

  NotificationDetails _workoutRestDetails() {
    final tr = _translations;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'workout_rest',
        tr.restChannelName,
        channelDescription: tr.restChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
      windows: WindowsNotificationDetails(
        subtitle: tr.restWindowsSubtitle,
        duration: WindowsNotificationDuration.short,
      ),
    );
  }

  NotificationDetails _reminderDetails() {
    final tr = _translations;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'fitness_reminders',
        tr.remindersChannelName,
        channelDescription: tr.remindersChannelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
      windows: WindowsNotificationDetails(
        subtitle: tr.reminderWindowsSubtitle,
        duration: WindowsNotificationDuration.short,
      ),
    );
  }

  Future<void> showWorkoutRestDone({String? title, String? body}) async {
    await initialize();
    final tr = _translations;
    await _plugin.show(
      id: workoutRestNotificationId,
      title: title ?? tr.restFinishedTitle,
      body: body ?? tr.restFinishedBody,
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
    final tr = _translations;
    final target = tz.TZDateTime.from(scheduledAt, tz.local);
    final now = tz.TZDateTime.now(tz.local);
    if (!target.isAfter(now)) {
      return;
    }
    await _plugin.zonedSchedule(
      id: workoutRestNotificationId,
      title: title ?? tr.restFinishedTitle,
      body: body ?? tr.restFinishedBody,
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
      notificationDetails: _reminderDetails(),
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
      notificationDetails: _reminderDetails(),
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
