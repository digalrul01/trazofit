import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/app.dart';
import 'package:trazofit/app/config/app_config.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/providers/app_providers.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';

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

class _FakeAndroidNotificationsPlugin
    implements AndroidFlutterLocalNotificationsPlugin {
  final List<AndroidNotificationChannel> createdChannels = [];

  @override
  Future<void> createNotificationChannel(
    AndroidNotificationChannel notificationChannel,
  ) async {
    createdChannels.add(notificationChannel);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeFlutterLocalNotificationsPlugin
    implements FlutterLocalNotificationsPlugin {
  _FakeFlutterLocalNotificationsPlugin({
    this.initializeCompleter,
    this.throwOnInitialize = false,
  });

  Completer<bool?>? initializeCompleter;
  bool throwOnInitialize;
  int initializeCalls = 0;
  final List<_RecordedShowCall> showCalls = [];
  final List<int> cancelCalls = [];
  final _FakeAndroidNotificationsPlugin androidPlugin =
      _FakeAndroidNotificationsPlugin();

  @override
  T? resolvePlatformSpecificImplementation<
    T extends FlutterLocalNotificationsPlatform
  >() {
    if (T == AndroidFlutterLocalNotificationsPlugin) {
      return androidPlugin as T;
    }
    return null;
  }

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async {
    initializeCalls++;
    if (throwOnInitialize) {
      throw StateError('Simulated notification init error');
    }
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

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);
  AppState stored;

  @override
  Future<void> clear() async => stored = AppState.cleanSignedOut();

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async => stored = state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('NotificationService (Punto 2)', () {
    test('initialize() guards concurrent calls and resets _initFuture on error to allow retries', () async {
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

      await service.initialize();
      expect(fakePlugin.initializeCalls, equals(1));

      // Failure clears _initFuture so subsequent retry runs again cleanly.
      final flakyPlugin = _FakeFlutterLocalNotificationsPlugin(
        throwOnInitialize: true,
      );
      final retryService = NotificationService(plugin: flakyPlugin);
      await expectLater(retryService.initialize(), throwsStateError);
      expect(flakyPlugin.initializeCalls, equals(1));

      flakyPlugin.throwOnInitialize = false;
      await retryService.initialize();
      expect(flakyPlugin.initializeCalls, equals(2));
    });

    test(
      'showActiveWorkout respects anti-duplicate signature, cancelActiveWorkout resets it, and language updates recreate Android channels',
      () async {
        final fakePlugin = _FakeFlutterLocalNotificationsPlugin();
        final service = NotificationService(
          plugin: fakePlugin,
          strings: AppTranslations(ExerciseCatalogLanguage.spanish)
              .notificationStrings,
          platformOverride: TargetPlatform.android,
        );

        final targetEnd = DateTime(2026, 12, 9, 12, 0);
        await service.showActiveWorkout(
          title: 'Press de banca',
          body: 'Serie 1 de 3 (80 kg x 8)',
          targetEndTime: targetEnd,
        );
        expect(fakePlugin.showCalls.length, equals(1));
        final firstCall = fakePlugin.showCalls.single;
        expect(firstCall.id, equals(9002));
        expect(firstCall.title, equals('Press de banca'));
        expect(firstCall.body, equals('Serie 1 de 3 (80 kg x 8)'));
        expect(firstCall.payload, equals('active_workout'));
        expect(
          firstCall.notificationDetails?.android?.channelName,
          equals('Entrenamiento activo'),
        );
        expect(
          fakePlugin.androidPlugin.createdChannels.map((c) => c.name).toList(),
          equals(['Entrenamiento activo', 'Descansos', 'Recordatorios fitness']),
        );

        // Duplicate signature is skipped.
        await service.showActiveWorkout(
          title: 'Press de banca',
          body: 'Serie 1 de 3 (80 kg x 8)',
          targetEndTime: targetEnd,
        );
        expect(fakePlugin.showCalls.length, equals(1));

        // Cancel clears ID 9002 and signature.
        await service.cancelActiveWorkout();
        expect(fakePlugin.cancelCalls, equals([9002]));

        // Updating strings to English recreates Android channels cleanly.
        await service.updateStrings(
          AppTranslations(ExerciseCatalogLanguage.english).notificationStrings,
        );
        expect(
          fakePlugin.androidPlugin.createdChannels
              .skip(3)
              .map((c) => c.name)
              .toList(),
          equals(['Active workout', 'Rest alerts', 'Fitness reminders']),
        );

        await service.showActiveWorkout(
          title: 'Press de banca',
          body: 'Serie 1 de 3 (80 kg x 8)',
          targetEndTime: targetEnd,
        );
        expect(fakePlugin.showCalls.length, equals(2));
        expect(
          fakePlugin.showCalls.last.notificationDetails?.android?.channelName,
          equals('Active workout'),
        );
      },
    );

    test('showWorkoutRestDone uses NotificationStrings in ES and EN', () async {
      final fakePlugin = _FakeFlutterLocalNotificationsPlugin();
      final service = NotificationService(
        plugin: fakePlugin,
        strings: AppTranslations(ExerciseCatalogLanguage.english)
            .notificationStrings,
      );

      await service.showWorkoutRestDone();
      expect(fakePlugin.showCalls.single.title, equals('Rest finished'));
      expect(fakePlugin.showCalls.single.body, equals('Time for your next set.'));

      await service.updateStrings(
        AppTranslations(ExerciseCatalogLanguage.spanish).notificationStrings,
      );
      await service.showWorkoutRestDone();
      expect(fakePlugin.showCalls.last.title, equals('Descanso terminado'));
      expect(
        fakePlugin.showCalls.last.body,
        equals('Vamos a por la siguiente serie.'),
      );
    });

    test('startup cancels orphan active workout notification (ID 9002) when no active session exists', () async {
      final fakePlugin = _FakeFlutterLocalNotificationsPlugin();
      final notifications = NotificationService(
        plugin: fakePlugin,
        platformOverride: TargetPlatform.android,
      );

      final signedInNoSession = TrazofitController(
        repository: _InMemoryRepo(AppState.seeded()),
        notifications: notifications,
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await signedInNoSession.load();
      await Future<void>.delayed(Duration.zero);
      expect(fakePlugin.cancelCalls, contains(9002));

      // Signed-out startup also clears any orphan 9002 notification.
      fakePlugin.cancelCalls.clear();
      final signedOutController = TrazofitController(
        repository: _InMemoryRepo(AppState.cleanSignedOut()),
        notifications: notifications,
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await signedOutController.load();
      await Future<void>.delayed(Duration.zero);
      expect(fakePlugin.cancelCalls, contains(9002));
    });

    testWidgets(
      'denied notification permission shows localized notice with Settings button calling openAppSettings at most once per session (ES and EN)',
      (tester) async {
        for (final lang in [
          ExerciseCatalogLanguage.spanish,
          ExerciseCatalogLanguage.english,
        ]) {
          SharedPreferences.setMockInitialValues({});
          var openSettingsCalls = 0;
          final fakePlugin = _FakeFlutterLocalNotificationsPlugin();
          final notifications = NotificationService(
            plugin: fakePlugin,
            strings: AppTranslations(lang).notificationStrings,
            platformOverride: TargetPlatform.android,
            checkNotificationPermission: () async => false,
            requestNotificationPermission: () async => false,
            openSettings: () async {
              openSettingsCalls++;
              return true;
            },
          );

          final seeded = AppState.seeded();
          final initialState = seeded.copyWith(
            deviceLanguage: lang,
            profile: seeded.profile?.copyWith(exerciseLanguage: lang),
          );
          final controller = TrazofitController(
            repository: _InMemoryRepo(initialState),
            notifications: notifications,
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await controller.load();

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('denied_${lang.code}'),
              overrides: [
                appConfigProvider.overrideWithValue(
                  const AppConfig(
                    supabaseUrl: '',
                    supabaseAnonKey: '',
                    authRedirectUrl: 'trazofit://auth',
                    environment: 'test',
                  ),
                ),
                notificationServiceProvider.overrideWithValue(notifications),
                trazofitControllerProvider.overrideWith((ref) => controller),
              ],
              child: const TrazofitApp(),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          final routineId = controller.state.routines.first.id;
          await controller.startWorkout(routineId);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          expect(controller.state.notificationPermissionPromptCount, equals(1));
          final expectedAction =
              lang == ExerciseCatalogLanguage.english ? 'Settings' : 'Ajustes';
          final tr = AppTranslations(lang);
          expect(
            find.text(tr.notificationPermissionDeniedWorkoutNotice),
            findsOneWidget,
          );
          final actionFinder = find.widgetWithText(
            SnackBarAction,
            expectedAction,
          );
          expect(actionFinder, findsOneWidget);

          await tester.tap(actionFinder);
          await tester.pump();
          expect(openSettingsCalls, equals(1));

          // Starting another workout in the same session does NOT show notice again.
          await controller.discardWorkout();
          await controller.startWorkout(routineId);
          await tester.pump();
          expect(controller.state.notificationPermissionPromptCount, equals(1));
        }
      },
    );
  });
}
