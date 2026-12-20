import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/dimensions.dart';
import '../../../core/theme/typography.dart';
import '../../preferences/domain/user_preferences.dart';
import '../../preferences/presentation/preferences_providers.dart';
import '../domain/meal_plan.dart';
import 'meal_plan_options_form.dart';
import 'meal_plan_providers.dart';
import 'meal_plan_view.dart';

class MealPlanGeneratorScreen extends ConsumerStatefulWidget {
  const MealPlanGeneratorScreen({super.key});

  @override
  ConsumerState<MealPlanGeneratorScreen> createState() =>
      _MealPlanGeneratorScreenState();
}

class _MealPlanGeneratorScreenState
    extends ConsumerState<MealPlanGeneratorScreen> {
  MealDiet _diet = MealDiet.regular;
  int _numberOfDays = 3;
  int _mealsPerDay = 3;
  final _excludedIngredientsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // The form starts from the stored preferences and follows later changes
    // to them. Edits made here apply to one generation only.
    ref.listenManual(userPreferencesProvider, (previous, next) {
      final preferences = next.value;
      if (preferences != null && !identical(preferences, previous?.value)) {
        _applyPreferences(preferences);
      }
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _excludedIngredientsController.dispose();
    super.dispose();
  }

  void _applyPreferences(UserPreferences preferences) {
    setState(() {
      _diet = preferences.diet;
      _numberOfDays = preferences.numberOfDays;
      _mealsPerDay = preferences.mealsPerDay;
    });
    _excludedIngredientsController.text = preferences.excludedIngredients.join(
      ', ',
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(mealPlanProvider);
    final isGenerating = result.isLoading;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.contentPaddingLarge),
        child: Column(
          spacing: AppDimensions.itemSpacingLarge,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Meal Plan Generator',
                    style: AppTypography.title,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => context.go(AppRoutes.savedMealPlans),
                  icon: const Icon(Icons.bookmarks_outlined),
                  label: const Text('Saved plans'),
                ),
              ],
            ),
            const Text('Plan preferences', style: AppTypography.title),
            MealPlanOptionsForm(
              diet: _diet,
              numberOfDays: _numberOfDays,
              mealsPerDay: _mealsPerDay,
              enabled: !isGenerating,
              onDietChanged: (diet) => setState(() => _diet = diet),
              onNumberOfDaysChanged: (days) {
                setState(() => _numberOfDays = days);
              },
              onMealsPerDayChanged: (meals) {
                setState(() => _mealsPerDay = meals);
              },
            ),
            TextField(
              controller: _excludedIngredientsController,
              enabled: !isGenerating,
              decoration: const InputDecoration(
                labelText: 'Excluded ingredients',
                hintText: 'For example: nuts, dairy, shellfish',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(
              height: AppDimensions.cookingButtonHeight,
              child: FilledButton(
                onPressed: isGenerating ? null : _generate,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.surface,
                ),
                child: isGenerating
                    ? const SizedBox(
                        width: AppDimensions.iconSizeMedium,
                        height: AppDimensions.iconSizeMedium,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Generate Meal Plan'),
              ),
            ),
            result.when(
              loading: () => const Text(
                'Generating your meal plan...',
                textAlign: TextAlign.center,
              ),
              error: (error, _) => _GenerationError(
                message: describeError(
                  error,
                  fallback:
                      'Could not generate the meal plan. Please try again.',
                ),
                onRetry: _generate,
              ),
              data: (mealPlan) {
                if (mealPlan == null) {
                  return const SizedBox.shrink();
                }
                return _MealPlanResult(mealPlan: mealPlan);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _generate() {
    ref
        .read(mealPlanProvider.notifier)
        .generate(
          diet: _diet,
          numberOfDays: _numberOfDays,
          mealsPerDay: _mealsPerDay,
          excludedIngredients: parseIngredientList(
            _excludedIngredientsController.text,
          ),
        );
  }
}

class _GenerationError extends StatelessWidget {
  const _GenerationError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceSecondary,
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.contentPadding),
        child: Column(
          spacing: AppDimensions.itemSpacingSmall,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

/// The generated plan with the actions to keep it or shop for it.
class _MealPlanResult extends ConsumerWidget {
  const _MealPlanResult({required this.mealPlan});

  final MealPlan mealPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaved = ref.watch(
      savedMealPlansProvider.select(
        (plans) =>
            plans.value?.any((saved) => identical(saved.plan, mealPlan)) ??
            false,
      ),
    );
    return Column(
      spacing: AppDimensions.itemSpacingMedium,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${mealPlan.diet.label} meal plan', style: AppTypography.title),
        MealPlanView(mealPlan: mealPlan),
        Wrap(
          spacing: AppDimensions.itemSpacing,
          runSpacing: AppDimensions.itemSpacing,
          children: [
            OutlinedButton.icon(
              onPressed: isSaved
                  ? null
                  : () => ref
                        .read(savedMealPlansProvider.notifier)
                        .save(mealPlan),
              icon: Icon(isSaved ? Icons.bookmark_added : Icons.bookmark_add),
              label: Text(isSaved ? 'Saved' : 'Save plan'),
            ),
            AddToShoppingListButton(mealPlan: mealPlan),
          ],
        ),
      ],
    );
  }
}
