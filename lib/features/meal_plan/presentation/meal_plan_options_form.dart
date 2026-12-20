import 'package:material_ui/material_ui.dart';

import '../../../core/theme/dimensions.dart';
import '../../../core/theme/typography.dart';
import '../domain/meal_plan.dart';

/// The choices that shape a meal plan: diet, number of days and meals per
/// day.
///
/// Stateless on purpose: the current values come in and changes go out, so
/// the same form serves the generator (one-off choices) and the preferences
/// screen (stored defaults).
class MealPlanOptionsForm extends StatelessWidget {
  const MealPlanOptionsForm({
    super.key,
    required this.diet,
    required this.numberOfDays,
    required this.mealsPerDay,
    required this.onDietChanged,
    required this.onNumberOfDaysChanged,
    required this.onMealsPerDayChanged,
    this.enabled = true,
  });

  final MealDiet diet;
  final int numberOfDays;
  final int mealsPerDay;
  final ValueChanged<MealDiet> onDietChanged;
  final ValueChanged<int> onNumberOfDaysChanged;
  final ValueChanged<int> onMealsPerDayChanged;

  /// Whether the choices can be changed.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppDimensions.itemSpacingLarge,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Option(
          label: 'Diet',
          child: SegmentedButton<MealDiet>(
            segments: [
              for (final diet in MealDiet.values)
                ButtonSegment(value: diet, label: Text(diet.label)),
            ],
            selected: {diet},
            onSelectionChanged: enabled
                ? (selection) => onDietChanged(selection.first)
                : null,
          ),
        ),
        _Option(
          label: 'Number of days',
          child: SegmentedButton<int>(
            segments: [
              for (final days in mealPlanDayOptions)
                ButtonSegment(value: days, label: Text('$days')),
            ],
            selected: {numberOfDays},
            onSelectionChanged: enabled
                ? (selection) => onNumberOfDaysChanged(selection.first)
                : null,
          ),
        ),
        _Option(
          label: 'Meals per day',
          child: SegmentedButton<int>(
            segments: [
              for (final meals in mealsPerDayOptions)
                ButtonSegment(value: meals, label: Text('$meals')),
            ],
            selected: {mealsPerDay},
            onSelectionChanged: enabled
                ? (selection) => onMealsPerDayChanged(selection.first)
                : null,
          ),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppDimensions.itemSpacingSmall,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: AppTypography.emphasis),
        child,
      ],
    );
  }
}
