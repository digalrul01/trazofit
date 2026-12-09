import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
    NotificationStrings? strings,
    AppTranslations? translations,
    TargetPlatform? platformOverride,
    Future<bool> Function()? checkNotificationPermission,
    Future<bool> Function()? requestNotificationPermission,
    Future<bool> Function()? openSettings,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _strings =
           strings ??
           (translations ?? AppTranslations(ExerciseCatalogLanguage.spanish))
               .notificationStrings,
       _platformOverride = platformOverride,
       _checkNotificationPermission =
           checkNotificationPermission ?? _defaultCheckPermission,
       _requestNotificationPermission =
           requestNotificationPermission ?? _defaultRequestPermission,
       _openSettings = openSettings ?? openAppSettings;

  static Future<bool> _defaultCheckPermission() async =>
      (await Permission.notification.status).isGranted;

  static Future<bool> _defaultRequestPermission() async =>
      (await Permission.notification.request()).isGranted;

  final FlutterLocalNotificationsPlugin _plugin;
  final TargetPlatform? _platformOverride;
  final Future<bool> Function() _checkNotificationPermission;
  final Future<bool> Function() _requestNotificationPermission;
  final Future<bool> Function() _openSettings;
  NotificationStrings _strings;

  bool _initialized = false;
  Future<void>? _initFuture;
  String? _activeWorkoutSignature;
  String? _channelsLanguageCode;
  bool _lastWorkoutNotificationPermissionGranted = true;
  static bool _pendingWorkoutTap = false;
  static void Function()? _activeWorkoutTapHandler;

  bool get lastWorkoutNotificationPermissionGranted =>
      _lastWorkoutNotificationPermissionGranted;

  TargetPlatform get _effectivePlatform =>
      _platformOverride ?? defaultTargetPlatform;

  void updateTranslations(AppTranslations translations) {
    unawaited(updateStrings(translations.notificationStrings));
  }

  Future<void> updateStrings(NotificationStrings strings) async {
    final languageChanged =
        _strings.languageCode != strings.languageCode ||
        _strings != strings;
    _strings = strings;
    if (_initialized && languageChanged) {
      await _recreateAndroidChannelsIfNeeded(force: true);
    }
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
    final inFlight = _initFuture;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _performInitialize()
        .then((_) {
          _initFuture = null;
        })
        .catchError((Object error, StackTrace stackTrace) {
          _initFuture = null;
          Error.throwWithStackTrace(error, stackTrace);
        });
    _initFuture = future;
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
    await _recreateAndroidChannelsIfNeeded();
  }

  Future<void> _recreateAndroidChannelsIfNeeded({bool force = false}) async {
    if (kIsWeb || _effectivePlatform != TargetPlatform.android) return;
    if (!force && _channelsLanguageCode == _strings.languageCode) return;
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return;
    try {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          'workout_active',
          _strings.activeWorkoutChannelName,
          description: _strings.activeWorkoutChannelDescription,
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
          showBadge: false,
        ),
      );
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          'workout_rest',
          _strings.restChannelName,
          description: _strings.restChannelDescription,
          importance: Importance.high,
        ),
      );
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          'fitness_reminders',
          _strings.remindersChannelName,
          description: _strings.remindersChannelDescription,
          importance: Importance.defaultImportance,
        ),
      );
      _channelsLanguageCode = _strings.languageCode;
    } on MissingPluginException {
      // Ignore in headless tests without Android platform channels.
    }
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
    if (kIsWeb || _effectivePlatform != TargetPlatform.android) {
      _lastWorkoutNotificationPermissionGranted = true;
      return;
    }
    await initialize();
    if (await _checkNotificationPermission()) {
      _lastWorkoutNotificationPermissionGranted = true;
      return;
    }
    final preferences = await SharedPreferences.getInstance();
    const requestKey = 'workout_notification_permission_requested';
    final alreadyRequested = preferences.getBool(requestKey) ?? false;
    if (!alreadyRequested) {
      final granted = await _requestNotificationPermission();
      await preferences.setBool(requestKey, true);
      _lastWorkoutNotificationPermissionGranted = granted;
      return;
    }
    _lastWorkoutNotificationPermissionGranted =
        await _checkNotificationPermission();
  }

  Future<bool> openNotificationSettings() => _openSettings();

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
    await _recreateAndroidChannelsIfNeeded();
    final strings = _strings;
    await _plugin.show(
      id: activeWorkoutNotificationId,
      title: title,
      body: body,
      payload: 'active_workout',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'workout_active',
          strings.activeWorkoutChannelName,
          channelDescription: strings.activeWorkoutChannelDescription,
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
    final strings = _strings;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'workout_rest',
        strings.restChannelName,
        channelDescription: strings.restChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
      windows: WindowsNotificationDetails(
        subtitle: strings.restWindowsSubtitle,
        duration: WindowsNotificationDuration.short,
      ),
    );
  }

  NotificationDetails _reminderDetails() {
    final strings = _strings;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'fitness_reminders',
        strings.remindersChannelName,
        channelDescription: strings.remindersChannelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
      windows: WindowsNotificationDetails(
        subtitle: strings.reminderWindowsSubtitle,
        duration: WindowsNotificationDuration.short,
      ),
    );
  }

  Future<void> showWorkoutRestDone({String? title, String? body}) async {
    await initialize();
    final strings = _strings;
    await _plugin.show(
      id: workoutRestNotificationId,
      title: title ?? strings.restFinishedTitle,
      body: body ?? strings.restFinishedBody,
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
    final strings = _strings;
    final target = tz.TZDateTime.from(scheduledAt, tz.local);
    final now = tz.TZDateTime.now(tz.local);
    if (!target.isAfter(now)) {
      return;
    }
    await _plugin.zonedSchedule(
      id: workoutRestNotificationId,
      title: title ?? strings.restFinishedTitle,
      body: body ?? strings.restFinishedBody,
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
