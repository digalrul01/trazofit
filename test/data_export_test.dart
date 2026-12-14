import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/export/data_export_service.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/features/history/presentation/pages/history_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);

  AppState stored;

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async {
    stored = state;
  }

  @override
  Future<void> clear() async {
    stored = AppState.cleanSignedOut();
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final sampleSession = WorkoutSession(
    id: 'sess_1',
    routineId: 'r_1',
    routineName: 'Torso, "Fuerza"',
    startedAt: DateTime(2026, 12, 1, 18, 0),
    completedAt: DateTime(2026, 12, 1, 18, 52),
    notes: '',
    comment: 'Buen entreno\nSubir 2.5 kg',
    personalRecords: const [
      PersonalRecord(
        exerciseId: 'ex_1',
        exerciseName: 'Press de banca',
        type: 'weight',
        value: '82.5 kg',
        highlight: '82.5 kg × 8',
      ),
    ],
    sets: [
      WorkoutSetEntry(
        id: 'set_1',
        exerciseId: 'ex_1',
        exerciseName: 'Press de banca, barra',
        setNumber: 1,
        isWarmup: false,
        weightKg: 82.5,
        reps: 8,
        restSeconds: 150,
        completed: true,
        completedAt: DateTime(2026, 12, 1, 18, 10),
      ),
    ],
  );

  const sampleWeight = BodyMetric(
    day: '2026-12-01',
    weightKg: 78.4,
    notes: 'En ayunas, "sin café"\nDescanso 8h',
  );

  const sampleFood = FoodLogEntry(
    id: 'food_1',
    product: FoodProduct(
      id: 'p_1',
      barcode: '841000000001',
      name: 'Avena',
      brand: 'Trazofit',
      imageUrl: '',
      caloriesPer100g: 370,
      proteinPer100g: 13,
      carbsPer100g: 60,
      fatPer100g: 7,
      servingQuantityG: 80,
      servingLabel: '80 g',
    ),
    loggedAt: _constDate,
    mealType: MealType.breakfast,
    quantityGrams: 80,
    servings: 1,
    calories: 296,
    proteinG: 10.4,
    carbsG: 48,
    fatG: 5.6,
  );

  group('DataExportService pure formatting & file/share flow', () {
    test('buildFullBackupJson includes schema, workouts, weights & nutrition and stays importable',
        () {
      final base = AppState.seeded().copyWith(
        completedSessions: [sampleSession],
        bodyMetrics: const [sampleWeight],
        foodLogs: const [sampleFood],
      );

      final rawJson = buildFullBackupJson(
        base,
        exportedAt: DateTime(2026, 12, 2, 10, 0),
      );
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;

      expect(decoded['schemaVersion'], equals(1));
      expect(decoded['app'], equals('TRAZOFIT'));
      expect(decoded['exportedAt'], isNotNull);
      expect(decoded['profile'], isNotNull);
      expect(decoded['nutritionGoal'], isNotNull);
      expect((decoded['completedSessions'] as List).length, equals(1));
      expect((decoded['bodyMetrics'] as List).length, equals(1));
      expect((decoded['foodLogs'] as List).length, equals(1));

      // Compatible with AppState.fromJson backup restoration
      final restored = AppState.fromJson(decoded);
      expect(restored.completedSessions.single.id, equals('sess_1'));
      expect(restored.bodyMetrics.single.weightKg, equals(78.4));
    });

    test('buildWorkoutsCsv and buildBodyWeightsCsv escape commas, quotes and newlines cleanly',
        () {
      final workoutsFile = buildExportFile(
        state: AppState.seeded().copyWith(completedSessions: [sampleSession]),
        format: DataExportFormat.workoutsCsv,
        now: DateTime(2026, 12, 2),
      );
      expect(workoutsFile.fileName, equals('trazofit_workouts_2026-12-02.csv'));
      expect(workoutsFile.mimeType, equals('text/csv'));
      expect(
        workoutsFile.content,
        startsWith(
          'session_id,date,routine_name,duration_minutes,exercise_name,set_number,is_warmup,weight_kg,reps,volume_kg,completed,prs_count,comment',
        ),
      );
      expect(workoutsFile.content, contains('"Torso, ""Fuerza"""'));
      expect(workoutsFile.content, contains('"Press de banca, barra"'));
      expect(workoutsFile.content, contains('"Buen entreno\nSubir 2.5 kg"'));

      final weightsFile = buildExportFile(
        state: AppState.seeded().copyWith(
          bodyMetrics: const [
            sampleWeight,
            BodyMetric(day: '2026-11-30', weightKg: 78.42),
          ],
        ),
        format: DataExportFormat.bodyWeightsCsv,
        now: DateTime(2026, 12, 2),
      );
      expect(weightsFile.fileName, equals('trazofit_weights_2026-12-02.csv'));
      expect(weightsFile.content, startsWith('day,weight_kg,notes'));
      expect(
        weightsFile.content,
        contains('2026-12-01,78.4,"En ayunas, ""sin café""\nDescanso 8h"'),
      );
      expect(weightsFile.content, contains('2026-11-30,78.42,'));
    });

    test('exportAndShare writes file to temp dir, shares via shareXFiles, and falls back to clipboard',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('trazofit_export_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final sharedPaths = <String>[];
      String? copiedText;

      final service = DataExportService(
        getTempDirectory: () async => tempDir,
        shareFiles: (files, {text}) async {
          sharedPaths.addAll(files.map((f) => f.path));
        },
        copyToClipboard: (text) async {
          copiedText = text;
        },
      );

      final outcome = await service.exportAndShare(
        state: AppState.seeded().copyWith(completedSessions: [sampleSession]),
        format: DataExportFormat.fullBackupJson,
        now: DateTime(2026, 12, 2),
      );

      expect(outcome.sharedViaSystemSheet, isTrue);
      expect(outcome.copiedToClipboard, isFalse);
      expect(outcome.fileName, equals('trazofit_backup_2026-12-02.json'));
      expect(sharedPaths.length, equals(1));
      expect(await File(sharedPaths.single).exists(), isTrue);
      expect(copiedText, isNull);

      // MissingPluginException triggers clipboard fallback cleanly.
      final fallbackService = DataExportService(
        getTempDirectory: () async => tempDir,
        shareFiles: (_, {text}) async {
          throw MissingPluginException('No share sheet in test');
        },
        copyToClipboard: (text) async {
          copiedText = text;
        },
      );
      final fallbackOutcome = await fallbackService.exportAndShare(
        state: AppState.seeded().copyWith(bodyMetrics: const [sampleWeight]),
        format: DataExportFormat.bodyWeightsCsv,
        now: DateTime(2026, 12, 2),
      );
      expect(fallbackOutcome.sharedViaSystemSheet, isFalse);
      expect(fallbackOutcome.copiedToClipboard, isTrue);
      expect(copiedText, contains('2026-12-01,78.4'));
    });
  });

  group('Export UI flow in ProfilePage (ES) & HistoryPage (EN)', () {
    testWidgets(
        'ProfilePage opens "Exportar datos (JSON / CSV)" sheet and exports Workouts CSV',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final sharedFiles = <XFile>[];
      final fakeExportService = DataExportService(
        writeTempFile: (name, content) async => 'mock://$name',
        shareFiles: (files, {text}) async => sharedFiles.addAll(files),
        copyToClipboard: (_) async {},
      );

      final repo = _InMemoryRepo(
        AppState.seeded().copyWith(completedSessions: [sampleSession]),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
            dataExportServiceProvider.overrideWithValue(fakeExportService),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('es'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: const ProfilePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Exportar datos (JSON / CSV)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Exportar datos (JSON / CSV)'));
      await tester.pumpAndSettle();
      expect(find.text('Exportar datos (JSON / CSV)'), findsOneWidget);
      await tester.tap(find.text('Exportar datos (JSON / CSV)'));
      await tester.pumpAndSettle();

      expect(find.text('Elige formato de exportación'), findsOneWidget);
      expect(find.text('Backup completo (JSON)'), findsOneWidget);
      expect(find.text('Entrenamientos (CSV)'), findsOneWidget);
      expect(find.text('Peso corporal (CSV)'), findsOneWidget);

      await tester.tap(find.text('Entrenamientos (CSV)'));
      await tester.pumpAndSettle();

      expect(sharedFiles.length, equals(1));
      expect(sharedFiles.single.path, contains('trazofit_workouts_'));
      expect(find.textContaining('trazofit_workouts_'), findsOneWidget);
    });

    testWidgets(
        'HistoryPage AppBar export icon opens English export sheet & exports Body weight CSV',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final sharedFiles = <XFile>[];
      final fakeExportService = DataExportService(
        writeTempFile: (name, content) async => 'mock://$name',
        shareFiles: (files, {text}) async => sharedFiles.addAll(files),
        copyToClipboard: (_) async {},
      );

      final seeded = AppState.seeded();
      final enController = TrazofitController(
        repository: _InMemoryRepo(
          seeded.copyWith(
            deviceLanguage: ExerciseCatalogLanguage.english,
            profile: seeded.profile?.copyWith(
              exerciseLanguage: ExerciseCatalogLanguage.english,
            ),
            bodyMetrics: const [sampleWeight],
          ),
        ),
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await enController.load();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => enController),
            dataExportServiceProvider.overrideWithValue(fakeExportService),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: const HistoryPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.file_download_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Choose export format'), findsOneWidget);
      expect(find.text('Full backup (JSON)'), findsOneWidget);
      expect(find.text('Workouts (CSV)'), findsOneWidget);
      expect(find.text('Body weight (CSV)'), findsOneWidget);

      await tester.tap(find.text('Body weight (CSV)'));
      await tester.pumpAndSettle();

      expect(sharedFiles.length, equals(1));
      expect(sharedFiles.single.path, contains('trazofit_weights_'));
      expect(find.textContaining('Exported trazofit_weights_'), findsOneWidget);
    });
  });
}

const _constDate = _FixedDateTime();

class _FixedDateTime implements DateTime {
  const _FixedDateTime();

  DateTime get _inner => DateTime(2026, 12, 1, 9, 0);

  @override
  int get year => 2026;
  @override
  int get month => 12;
  @override
  int get day => 1;
  @override
  int get hour => 9;
  @override
  int get minute => 0;
  @override
  int get second => 0;
  @override
  int get millisecond => 0;
  @override
  int get microsecond => 0;
  @override
  int get weekday => DateTime.tuesday;
  @override
  bool get isUtc => false;
  @override
  String get timeZoneName => _inner.timeZoneName;
  @override
  Duration get timeZoneOffset => _inner.timeZoneOffset;
  @override
  int get millisecondsSinceEpoch => _inner.millisecondsSinceEpoch;
  @override
  int get microsecondsSinceEpoch => _inner.microsecondsSinceEpoch;
  @override
  DateTime add(Duration duration) => _inner.add(duration);
  @override
  DateTime subtract(Duration duration) => _inner.subtract(duration);
  @override
  Duration difference(DateTime other) => _inner.difference(other);
  @override
  int compareTo(DateTime other) => _inner.compareTo(other);
  @override
  bool isAfter(DateTime other) => _inner.isAfter(other);
  @override
  bool isBefore(DateTime other) => _inner.isBefore(other);
  @override
  bool isAtSameMomentAs(DateTime other) => _inner.isAtSameMomentAs(other);
  @override
  String toIso8601String() => _inner.toIso8601String();
  @override
  DateTime toLocal() => _inner.toLocal();
  @override
  DateTime toUtc() => _inner.toUtc();
  @override
  String toString() => _inner.toString();
}
