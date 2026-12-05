import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/colors.dart';
import '../../../core/theme/dimensions.dart';
import '../../../core/theme/typography.dart';
import '../domain/meal_plan.dart';
import 'meal_plan_providers.dart';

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
  void dispose() {
    _excludedIngredientsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(mealPlanProvider);
    final isGenerating = result.isLoading;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.contentPaddingLarge),
        child: Column(
          spacing: AppDimensions.contentPaddingLarge,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Meal Plan Generator', style: AppTypography.title),
            Column(
              spacing: AppDimensions.contentPadding,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Plan preferences', style: AppTypography.title),
                Column(
                  spacing: AppDimensions.itemSpacingSmall,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Diet', style: AppTypography.emphasis),
                    SegmentedButton<MealDiet>(
                      segments: MealDiet.values
                          .map(
                            (diet) => ButtonSegment<MealDiet>(
                              value: diet,
                              label: Text(diet.label),
                            ),
                          )
                          .toList(),
                      selected: {_diet},
                      onSelectionChanged: isGenerating
                          ? null
                          : (selection) {
                              setState(() => _diet = selection.first);
                            },
                    ),
                  ],
                ),
                Column(
                  spacing: AppDimensions.itemSpacingSmall,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Number of days', style: AppTypography.emphasis),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 1, label: Text('1')),
                        ButtonSegment(value: 3, label: Text('3')),
                        ButtonSegment(value: 7, label: Text('7')),
                      ],
                      selected: {_numberOfDays},
                      onSelectionChanged: isGenerating
                          ? null
                          : (selection) {
                              setState(() => _numberOfDays = selection.first);
                            },
                    ),
                  ],
                ),
                Column(
                  spacing: AppDimensions.itemSpacingSmall,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Meals per day', style: AppTypography.emphasis),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 2, label: Text('2')),
                        ButtonSegment(value: 3, label: Text('3')),
                      ],
                      selected: {_mealsPerDay},
                      onSelectionChanged: isGenerating
                          ? null
                          : (selection) {
                              setState(() => _mealsPerDay = selection.first);
                            },
                    ),
                  ],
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
                    message: error is FormatException
                        ? error.message
                        : 'Could not generate the meal plan. Please try again.',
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
          ],
        ),
      ),
    );
  }

  void _generate() {
    final excludedIngredients = _excludedIngredientsController.text
        .split(',')
        .map((ingredient) => ingredient.trim())
        .where((ingredient) => ingredient.isNotEmpty)
        .toList();

    ref
        .read(mealPlanProvider.notifier)
        .generate(
          diet: _diet,
          numberOfDays: _numberOfDays,
          mealsPerDay: _mealsPerDay,
          excludedIngredients: excludedIngredients,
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
          spacing: AppDimensions.contentPaddingSmall,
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

class _MealPlanResult extends StatelessWidget {
  const _MealPlanResult({required this.mealPlan});

  final MealPlan mealPlan;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppDimensions.contentPaddingSmall,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${mealPlan.diet.label} meal plan', style: AppTypography.title),
        Column(
          spacing: AppDimensions.contentPadding,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final day in mealPlan.days)
              Card(
                margin: EdgeInsets.zero,
                color: AppColors.surfaceSecondary,
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.contentPadding),
                  child: Column(
                    spacing: AppDimensions.itemSpacingSmall,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Day ${day.dayNumber}',
                        style: AppTypography.emphasis,
                      ),
                      for (final meal in day.meals)
                        Row(
                          spacing: AppDimensions.itemSpacing,
                          children: [
                            SizedBox(
                              width: 82,
                              child: Text(
                                meal.mealType,
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.contentSecondary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                meal.name,
                                style: AppTypography.bodyLarge,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
