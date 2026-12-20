import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/home/home_screen.dart';
import '../../features/meal_plan/presentation/meal_plan_generator_screen.dart';
import '../../features/meal_plan/presentation/saved_meal_plan_details_screen.dart';
import '../../features/meal_plan/presentation/saved_meal_plans_screen.dart';
import '../../features/preferences/presentation/preferences_screen.dart';
import '../../features/recipes/presentation/recipe_details_screen.dart';
import '../../features/shopping_list/presentation/shopping_list_screen.dart';
import '../components/error_view.dart';
import 'app_routes.dart';
import 'main_navigation_screen.dart';

/// The app's route table.
///
/// The four tabs are branches of one shell route, so they share the bottom
/// navigation and each keeps its own navigation stack. Recipe details sit
/// outside the shell and therefore cover the whole screen. Screens that show
/// one item receive only its ID, so they can be opened from anywhere and
/// load their data themselves.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainNavigationScreen(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.mealPlan,
                builder: (context, state) => const MealPlanGeneratorScreen(),
                routes: [
                  GoRoute(
                    path: 'saved',
                    builder: (context, state) => const SavedMealPlansScreen(),
                    routes: [
                      GoRoute(
                        path: ':planId',
                        builder: (context, state) {
                          final planId = int.tryParse(
                            state.pathParameters['planId']!,
                          );
                          return planId == null
                              ? const RouteNotFoundScreen()
                              : SavedMealPlanDetailsScreen(planId: planId);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.shoppingList,
                builder: (context, state) => const ShoppingListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.preferences,
                builder: (context, state) => const PreferencesScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/recipes/:recipeId',
        builder: (context, state) {
          return RecipeDetailsScreen(
            recipeId: state.pathParameters['recipeId']!,
          );
        },
      ),
    ],
    errorBuilder: (context, state) => const RouteNotFoundScreen(),
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Shown for a location that matches no route.
class RouteNotFoundScreen extends StatelessWidget {
  const RouteNotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ErrorView(
          message: 'This page does not exist.',
          retryLabel: 'Go to Today',
          onRetry: () => context.go(AppRoutes.home),
        ),
      ),
    );
  }
}
