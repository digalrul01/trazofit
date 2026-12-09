import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';

class _RecordedShowCall {
  const _RecordedShowCall({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
    required this.notificationDetails,
  });

  final int id;
  final String? title;
  final String? body;
  final String? payload;
  final NotificationDetails? notificationDetails;
}

class _FakeFlutterLocalNotificationsPlugin
    implements FlutterLocalNotificationsPlugin {
  _FakeFlutterLocalNotificationsPlugin({this.initializeCompleter});

  final Completer<bool?>? initializeCompleter;
  int initializeCalls = 0;
  final List<_RecordedShowCall> showCalls = [];
  final List<int> cancelCalls = [];

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async {
    initializeCalls++;
    if (initializeCompleter != null) {
      return initializeCompleter!.future;
    }
    return true;
  }

  @override
  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails() async {
    return null;
  }

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async {
    showCalls.add(
      _RecordedShowCall(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: notificationDetails,
      ),
    );
  }

  @override
  Future<void> cancel({required int id, String? tag}) async {
    cancelCalls.add(id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('NotificationService (F2)', () {
    test('initialize() guards concurrent calls by reusing in-flight Future', () async {
      final completer = Completer<bool?>();
      final fakePlugin = _FakeFlutterLocalNotificationsPlugin(
        initializeCompleter: completer,
      );
      final service = NotificationService(plugin: fakePlugin);

      final f1 = service.initialize();
      final f2 = service.initialize();
      final f3 = service.initialize();

      expect(identical(f1, f2), isTrue);
      expect(identical(f2, f3), isTrue);
      expect(fakePlugin.initializeCalls, equals(1));

      completer.complete(true);
      await Future.wait([f1, f2, f3]);

      // Subsequent calls after completion remain a no-op.
      await service.initialize();
      expect(fakePlugin.initializeCalls, equals(1));
    });

    test(
      'showActiveWorkout respects signature/parameters, localizes ES/EN channels, deduplicates, and cancelActiveWorkout resets it',
      () async {
        final fakePlugin = _FakeFlutterLocalNotificationsPlugin();
        final service = NotificationService(
          plugin: fakePlugin,
          translations: AppTranslations(ExerciseCatalogLanguage.spanish),
          platformOverride: TargetPlatform.android,
        );

        final targetEnd = DateTime(2026, 12, 9, 12, 0);
        // Verify exact public signature: required title, required body, optional targetEndTime.
        await service.showActiveWorkout(
          title: 'Press de banca',
          body: 'Serie 1 de 3 (80 kg x 8)',
          targetEndTime: targetEnd,
        );
        expect(fakePlugin.showCalls.length, equals(1));
        final firstCall = fakePlugin.showCalls.single;
        expect(firstCall.id, equals(NotificationService.activeWorkoutNotificationId));
        expect(firstCall.title, equals('Press de banca'));
        expect(firstCall.body, equals('Serie 1 de 3 (80 kg x 8)'));
        expect(firstCall.payload, equals('active_workout'));
        expect(firstCall.notificationDetails?.android?.channelName, equals('Entrenamiento activo'));
        expect(
          firstCall.notificationDetails?.android?.channelDescription,
          equals('Estado del entrenamiento en curso'),
        );
        expect(firstCall.notificationDetails?.android?.ongoing, isTrue);
        expect(firstCall.notificationDetails?.android?.usesChronometer, isTrue);
        expect(firstCall.notificationDetails?.android?.when, equals(targetEnd.millisecondsSinceEpoch));

        // Duplicate call with identical signature payload is skipped.
        await service.showActiveWorkout(
          title: 'Press de banca',
          body: 'Serie 1 de 3 (80 kg x 8)',
          targetEndTime: targetEnd,
        );
        expect(fakePlugin.showCalls.length, equals(1));

        // Cancel resets signature and cancels notification ID 9002.
        await service.cancelActiveWorkout();
        expect(
          fakePlugin.cancelCalls,
          equals([NotificationService.activeWorkoutNotificationId]),
        );

        // Switch translations to English and re-show same payload after cancel.
        service.updateTranslations(AppTranslations(ExerciseCatalogLanguage.english));
        await service.showActiveWorkout(
          title: 'Press de banca',
          body: 'Serie 1 de 3 (80 kg x 8)',
          targetEndTime: targetEnd,
        );
        expect(fakePlugin.showCalls.length, equals(2));
        final enCall = fakePlugin.showCalls.last;
        expect(enCall.notificationDetails?.android?.channelName, equals('Active workout'));
        expect(
          enCall.notificationDetails?.android?.channelDescription,
          equals('Status of your ongoing workout'),
        );
      },
    );

    test('showWorkoutRestDone uses localized defaults in ES and EN', () async {
      final fakePlugin = _FakeFlutterLocalNotificationsPlugin();
      final service = NotificationService(
        plugin: fakePlugin,
        translations: AppTranslations(ExerciseCatalogLanguage.english),
      );

      await service.showWorkoutRestDone();
      expect(fakePlugin.showCalls.single.title, equals('Rest finished'));
      expect(fakePlugin.showCalls.single.body, equals('Time for your next set.'));
      expect(
        fakePlugin.showCalls.single.notificationDetails?.android?.channelName,
        equals('Rest alerts'),
      );

      service.updateTranslations(AppTranslations(ExerciseCatalogLanguage.spanish));
      await service.showWorkoutRestDone();
      expect(fakePlugin.showCalls.last.title, equals('Descanso terminado'));
      expect(fakePlugin.showCalls.last.body, equals('Vamos a por la siguiente serie.'));
      expect(
        fakePlugin.showCalls.last.notificationDetails?.android?.channelName,
        equals('Descansos'),
      );
    });
  });
}
