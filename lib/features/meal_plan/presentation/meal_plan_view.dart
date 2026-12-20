import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/dimensions.dart';
import '../../../core/theme/typography.dart';
import '../../shopping_list/presentation/shopping_list_providers.dart';
import '../domain/meal_plan.dart';

/// A meal plan shown day by day, with the meals and calories of each day.
class MealPlanView extends StatelessWidget {
  const MealPlanView({super.key, required this.mealPlan});

  final MealPlan mealPlan;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppDimensions.itemSpacingLarge,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final day in mealPlan.days) _DayCard(day: day)],
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day});

  final MealPlanDay day;

  @override
  Widget build(BuildContext context) {
    final secondary = AppTypography.bodySmall.copyWith(
      color: AppColors.contentSecondary,
    );
    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surfaceSecondary,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.contentPadding),
        child: Column(
          spacing: AppDimensions.itemSpacingSmall,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Day ${day.dayNumber}',
                    style: AppTypography.emphasis,
                  ),
                ),
                Text('${day.totalCalories} kcal', style: secondary),
              ],
            ),
            for (final meal in day.meals)
              Row(
                spacing: AppDimensions.itemSpacing,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: AppDimensions.mealTypeColumnWidth,
                    child: Text(_capitalized(meal.mealType), style: secondary),
                  ),
                  Expanded(
                    child: Text(meal.name, style: AppTypography.bodyLarge),
                  ),
                  Text('${meal.calories} kcal', style: secondary),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

String _capitalized(String text) {
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// Adds the ingredients of a meal plan to the shopping list.
class AddToShoppingListButton extends ConsumerWidget {
  const AddToShoppingListButton({super.key, required this.mealPlan});

  final MealPlan mealPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton.icon(
      onPressed: () async {
        // Looked up before the async gap: the snackbar can outlive this
        // button, and its action must still be able to navigate.
        final router = GoRouter.of(context);
        final messenger = ScaffoldMessenger.of(context);
        final count = await ref
            .read(shoppingListProvider.notifier)
            .addMealPlan(mealPlan);
        messenger.showSnackBar(
          SnackBar(
            // With an action a snackbar would otherwise stay until dismissed.
            persist: false,
            content: Text(
              '${count == 1 ? '1 item' : '$count items'} added to the '
              'shopping list.',
            ),
            action: SnackBarAction(
              label: 'View',
              onPressed: () => router.go(AppRoutes.shoppingList),
            ),
          ),
        );
      },
      icon: const Icon(Icons.add_shopping_cart),
      label: const Text('Add to shopping list'),
    );
  }
}
