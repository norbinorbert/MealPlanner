import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/components/error_view.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/dimensions.dart';
import '../../../core/theme/typography.dart';
import '../domain/meal_plan.dart';
import 'meal_plan_providers.dart';
import 'meal_plan_view.dart';
import 'saved_meal_plans_screen.dart';

/// Shows one saved meal plan, identified by its ID in the route.
class SavedMealPlanDetailsScreen extends ConsumerWidget {
  const SavedMealPlanDetailsScreen({super.key, required this.planId});

  final int planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedMealPlanByIdProvider(planId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal plan'),
        actions: [
          if (saved.value != null)
            IconButton(
              tooltip: 'Delete meal plan',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, ref),
            ),
        ],
      ),
      body: saved.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: 'Could not load the meal plan.',
          onRetry: () => ref.invalidate(savedMealPlansProvider),
        ),
        data: (saved) => saved == null
            ? ErrorView(
                message: 'This meal plan is not saved anymore.',
                retryLabel: 'Saved plans',
                onRetry: () => context.go(AppRoutes.savedMealPlans),
              )
            : _SavedMealPlan(saved: saved),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this meal plan?'),
        content: const Text('It will be removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await ref.read(savedMealPlansProvider.notifier).delete(planId);
    if (context.mounted) {
      context.go(AppRoutes.savedMealPlans);
    }
  }
}

class _SavedMealPlan extends StatelessWidget {
  const _SavedMealPlan({required this.saved});

  final SavedMealPlan saved;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.contentPaddingLarge),
      child: Column(
        spacing: AppDimensions.itemSpacingMedium,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${saved.plan.diet.label} meal plan',
            style: AppTypography.title,
          ),
          Text(
            'Saved on ${formatSavedDate(context, saved.savedAt)}',
            style: AppTypography.body.copyWith(
              color: AppColors.contentSecondary,
            ),
          ),
          MealPlanView(mealPlan: saved.plan),
          Align(
            alignment: Alignment.centerLeft,
            child: AddToShoppingListButton(mealPlan: saved.plan),
          ),
        ],
      ),
    );
  }
}
