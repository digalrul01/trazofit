import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/import/incoming_csv_service.dart';
import '../../core/models/app_models.dart';
import '../../core/nutrition/barcode_cache_service.dart';
import '../../core/notifications/notification_service.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/pages/welcome_page.dart';
import '../../features/exercises/presentation/pages/exercises_pages.dart';
import '../../features/history/presentation/pages/history_page.dart';
import '../../features/home/presentation/controllers/app_controller.dart';
import '../../features/home/presentation/pages/app_shell.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/nutrition/presentation/pages/food_tracking_pages.dart';
import '../../features/nutrition/presentation/pages/custom_meals_pages.dart';
import '../../features/nutrition/presentation/pages/weekly_nutrition_page.dart';
import '../../features/nutrition/presentation/pages/nutrition_page.dart';
import '../../features/onboarding/presentation/pages/hevy_import_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/recipes/presentation/pages/recipes_pages.dart';
import '../../features/reports/presentation/pages/monthly_report_page.dart';
import '../../features/routines/presentation/pages/routine_generator_page.dart';
import '../../features/routines/presentation/pages/routines_pages.dart';
import '../../features/workout_session/presentation/pages/workout_pages.dart';

abstract final class AppRoutes {
  static const welcome = '/welcome';
  static const auth = '/auth';
  static const onboarding = '/onboarding';
  static const hevyImport = '/import-hevy';
  static const home = '/app/home';
  static const routines = '/app/routines';
  static const nutrition = '/app/nutrition';
  static const history = '/app/history';
  static const profile = '/profile';
  static const recipes = '/recipes';
  static const exercises = '/exercises';
  static const newRoutine = '/routines/new';
  static const generateRoutine = '/routines/generate';
  static const activeWorkout = '/workout/active';
  static const foodScanner = '/nutrition/scan';
  static const foodSearch = '/nutrition/search';
  static const foodLog = '/nutrition/log';
  static const newFoodProduct = '/nutrition/products/new';
  static const customMeals = '/nutrition/my-meals';
  static const newCustomMeal = '/nutrition/my-meals/new';
  static const weeklyNutrition = '/nutrition/weekly';
  static const monthlyReport = '/reports/monthly';
  static const editProfile = '/profile/edit';
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AppState>(trazofitControllerProvider, (prev, next) {
    if (prev?.authMode != next.authMode ||
        prev?.bootstrapped != next.bootstrapped ||
        prev?.onboardingCompleted != next.onboardingCompleted) {
      refreshNotifier.notify();
    }
  });
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refreshNotifier,
    onException: (context, state, router) {
      final appState = ref.read(trazofitControllerProvider);
      final uri = state.uri;
      final pathLower = uri.path.toLowerCase();
      final isIncomingFileUri = uri.scheme == 'content' ||
          uri.scheme == 'file' ||
          pathLower.endsWith('.csv') ||
          pathLower.endsWith('.json') ||
          (ref.read(incomingCsvProvider)?.isNotEmpty ?? false);
      if (appState.authMode == AuthMode.signedOut) {
        router.go(AppRoutes.welcome);
      } else if (isIncomingFileUri) {
        router.go(
          AppRoutes.hevyImport,
          extra: {'fromOnboarding': !appState.onboardingCompleted},
        );
      } else {
        router.go(AppRoutes.home);
      }
    },
    redirect: (context, goState) {
      final appState = ref.read(trazofitControllerProvider);
      final loc = goState.matchedLocation;
      if (!appState.bootstrapped) return null;

      final isSignedOutRoute =
          loc == AppRoutes.welcome || loc == AppRoutes.auth;
      if (appState.authMode == AuthMode.signedOut) {
        return isSignedOutRoute ? null : AppRoutes.welcome;
      }

      final uri = goState.uri;
      final pathLower = uri.path.toLowerCase();
      if (uri.scheme == 'content' ||
          uri.scheme == 'file' ||
          pathLower.endsWith('.csv') ||
          pathLower.endsWith('.json')) {
        return AppRoutes.hevyImport;
      }

      final isOnboardingRoute =
          loc == AppRoutes.onboarding || loc == AppRoutes.hevyImport;
      if (!appState.onboardingCompleted) {
        return isOnboardingRoute ? null : AppRoutes.onboarding;
      }

      if (loc == AppRoutes.welcome ||
          loc == AppRoutes.auth ||
          loc == AppRoutes.onboarding) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomePage(),
      ),
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final register = extra?['register'] as bool? ?? false;
          return AuthPage(initialRegisterMode: register);
        },
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.hevyImport,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final fromOnboarding = extra?['fromOnboarding'] as bool? ?? false;
          final initialCsv = extra?['initialCsv'] as String?;
          final initialFilename = extra?['filename'] as String?;
          return HevyImportPage(
            fromOnboarding: fromOnboarding,
            initialCsv: initialCsv,
            initialFilename: initialFilename,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const AppShell(currentIndex: 0, child: HomePage()),
        ),
      ),
      GoRoute(
        path: AppRoutes.routines,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const AppShell(currentIndex: 1, child: RoutinesPage()),
        ),
      ),
      GoRoute(
        path: AppRoutes.nutrition,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const AppShell(currentIndex: 2, child: NutritionPage()),
        ),
      ),
      GoRoute(
        path: AppRoutes.history,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const AppShell(currentIndex: 3, child: HistoryPage()),
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const AppShell(currentIndex: 4, child: ProfilePage()),
        ),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.recipes,
        builder: (context, state) => const RecipesPage(),
      ),
      GoRoute(
        path: '/recipes/:recipeId',
        builder: (context, state) =>
            RecipeDetailPage(recipeId: state.pathParameters['recipeId'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.exercises,
        builder: (context, state) => const ExercisesPage(),
      ),
      GoRoute(
        path: '/exercises/:exerciseId',
        builder: (context, state) => ExerciseDetailPage(
          exerciseId: state.pathParameters['exerciseId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.newRoutine,
        builder: (context, state) => const RoutineEditorPage(),
      ),
      GoRoute(
        path: AppRoutes.generateRoutine,
        builder: (context, state) => const RoutineGeneratorPage(),
      ),
      GoRoute(
        path: '/routines/:routineId',
        builder: (context, state) => RoutineDetailPage(
          routineId: state.pathParameters['routineId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/routines/:routineId/edit',
        builder: (context, state) =>
            RoutineEditorPage(routineId: state.pathParameters['routineId']),
      ),
      GoRoute(
        path: '/workout/start/:routineId',
        builder: (context, state) => StartWorkoutPage(
          routineId: state.pathParameters['routineId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.activeWorkout,
        builder: (context, state) => const ActiveWorkoutPage(),
      ),
      GoRoute(
        path: '/workout/summary/:sessionId',
        builder: (context, state) => WorkoutSummaryPage(
          sessionId: state.pathParameters['sessionId'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.foodScanner,
        builder: (context, state) {
          final extra = state.extra;
          final rateOnly =
              extra == true || (extra is Map && extra['rateOnly'] == true);
          final returnProduct = extra is Map && extra['returnProduct'] == true;
          return FoodScannerPage(
            rateOnly: rateOnly,
            returnProduct: returnProduct,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.foodSearch,
        builder: (context, state) => const FoodSearchPage(),
      ),
      GoRoute(
        path: AppRoutes.foodLog,
        builder: (context, state) {
          if (state.extra is FoodProduct) {
            return FoodLogEditorPage(product: state.extra as FoodProduct);
          } else if (state.extra is BarcodeLookupResult) {
            final result = state.extra as BarcodeLookupResult;
            return FoodLogEditorPage(
              product: result.product,
              barcodeSource: result.source,
              isUserCorrected: result.isUserCorrected,
            );
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            return FoodLogEditorPage(
              product: map['product'] as FoodProduct?,
              initialMealType: map['mealType'] as MealType?,
              initialDate: map['date'] as DateTime?,
              barcodeSource: map['barcodeSource'] as BarcodeProductSource?,
              isUserCorrected: map['isUserCorrected'] as bool? ?? false,
            );
          }
          return const FoodLogEditorPage(product: null);
        },
      ),
      GoRoute(
        path: AppRoutes.newFoodProduct,
        builder: (context, state) => const CreateFoodProductPage(),
      ),
      GoRoute(
        path: AppRoutes.customMeals,
        builder: (context, state) => const CustomMealsPage(),
      ),
      GoRoute(
        path: AppRoutes.newCustomMeal,
        builder: (context, state) => const CustomMealEditorPage(),
      ),
      GoRoute(
        path: AppRoutes.weeklyNutrition,
        builder: (context, state) => const WeeklyNutritionPage(),
      ),
      GoRoute(
        path: AppRoutes.monthlyReport,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final month = extra?['month'] as DateTime?;
          return MonthlyReportPage(initialMonth: month);
        },
      ),
    ],
  );
  NotificationService.setActiveWorkoutTapHandler(
    () => router.go(AppRoutes.activeWorkout),
  );
  return router;
});
