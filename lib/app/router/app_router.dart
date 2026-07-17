import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/pages/startup_page.dart';
import '../../features/exercises/presentation/pages/exercises_pages.dart';
import '../../features/habits/presentation/pages/habits_page.dart';
import '../../features/history/presentation/pages/history_page.dart';
import '../../features/home/presentation/pages/app_shell.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/nutrition/presentation/pages/food_tracking_pages.dart';
import '../../features/nutrition/presentation/pages/nutrition_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/recipes/presentation/pages/recipes_pages.dart';
import '../../features/routines/presentation/pages/routines_pages.dart';
import '../../features/social/presentation/pages/feed_page.dart';
import '../../features/workout_session/presentation/pages/workout_pages.dart';
import '../../core/models/app_models.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const auth = '/auth';
  static const onboarding = '/onboarding';
  static const home = '/app/home';
  static const routines = '/app/routines';
  static const recipes = '/app/recipes';
  static const history = '/app/history';
  static const habits = '/app/habits';
  static const profile = '/app/profile';
  static const exercises = '/exercises';
  static const newRoutine = '/routines/new';
  static const activeWorkout = '/workout/active';
  static const nutrition = '/nutrition';
  static const foodScanner = '/nutrition/scan';
  static const foodSearch = '/nutrition/search';
  static const foodLog = '/nutrition/log';
  static const newFoodProduct = '/nutrition/products/new';
  static const feed = '/feed';
  static const editProfile = '/profile/edit';
  static const friends = '/profile/friends';
  static const reminders = '/reminders';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const StartupPage(),
      ),
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) => const AuthPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const AppShell(
          currentIndex: 0,
          child: HomePage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.routines,
        builder: (context, state) => const AppShell(
          currentIndex: 1,
          child: RoutinesPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.recipes,
        builder: (context, state) => const AppShell(
          currentIndex: 2,
          child: RecipesPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) => const AppShell(
          currentIndex: 3,
          child: HistoryPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.habits,
        builder: (context, state) => const AppShell(
          currentIndex: 4,
          child: HabitsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const AppShell(
          currentIndex: 5,
          child: ProfilePage(),
        ),
      ),
      GoRoute(
        path: '/recipes/:recipeId',
        builder: (context, state) => RecipeDetailPage(
          recipeId: state.pathParameters['recipeId'] ?? '',
        ),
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
        path: '/routines/:routineId',
        builder: (context, state) => RoutineDetailPage(
          routineId: state.pathParameters['routineId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/routines/:routineId/edit',
        builder: (context, state) => RoutineEditorPage(
          routineId: state.pathParameters['routineId'],
        ),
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
        path: AppRoutes.nutrition,
        builder: (context, state) => const NutritionPage(),
      ),
      GoRoute(
        path: AppRoutes.foodScanner,
        builder: (context, state) => const FoodScannerPage(),
      ),
      GoRoute(
        path: AppRoutes.foodSearch,
        builder: (context, state) => const FoodSearchPage(),
      ),
      GoRoute(
        path: AppRoutes.foodLog,
        builder: (context, state) => FoodLogEditorPage(
          product: state.extra is FoodProduct ? state.extra as FoodProduct : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.newFoodProduct,
        builder: (context, state) => const CreateFoodProductPage(),
      ),
      GoRoute(
        path: AppRoutes.feed,
        builder: (context, state) => const FeedPage(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.friends,
        builder: (context, state) => const FriendsSearchPage(),
      ),
      GoRoute(
        path: AppRoutes.reminders,
        builder: (context, state) => const RemindersPage(),
      ),
    ],
  );
});
