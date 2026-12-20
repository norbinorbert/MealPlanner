import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/components/error_view.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/dimensions.dart';
import '../../../core/theme/typography.dart';
import '../../meal_plan/domain/meal_plan.dart';
import '../../meal_plan/presentation/meal_plan_options_form.dart';
import '../domain/user_preferences.dart';
import 'preferences_providers.dart';

/// Lets the user set the defaults for new meal plans.
///
/// Every change is stored at once; there is no separate save step.
class PreferencesScreen extends ConsumerWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(userPreferencesProvider);
    return SafeArea(
      child: preferences.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: 'Could not load your preferences.',
          onRetry: () => ref.invalidate(userPreferencesProvider),
        ),
        data: (preferences) => _PreferencesForm(preferences: preferences),
      ),
    );
  }
}

class _PreferencesForm extends ConsumerStatefulWidget {
  const _PreferencesForm({required this.preferences});

  final UserPreferences preferences;

  @override
  ConsumerState<_PreferencesForm> createState() => _PreferencesFormState();
}

class _PreferencesFormState extends ConsumerState<_PreferencesForm> {
  // Filled once from the stored value; afterwards the field is the source of
  // what the user is typing and is not overwritten while they type.
  late final _excludedIngredientsController = TextEditingController(
    text: widget.preferences.excludedIngredients.join(', '),
  );

  @override
  void dispose() {
    _excludedIngredientsController.dispose();
    super.dispose();
  }

  void _save(UserPreferences preferences) {
    ref.read(userPreferencesProvider.notifier).save(preferences);
  }

  @override
  Widget build(BuildContext context) {
    final preferences = widget.preferences;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppDimensions.contentPaddingLarge),
      child: Column(
        spacing: AppDimensions.itemSpacingLarge,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Preferences', style: AppTypography.title),
          Text(
            'New meal plans start from these settings. Changes are saved '
            'automatically.',
            style: AppTypography.body.copyWith(
              color: AppColors.contentSecondary,
            ),
          ),
          MealPlanOptionsForm(
            diet: preferences.diet,
            numberOfDays: preferences.numberOfDays,
            mealsPerDay: preferences.mealsPerDay,
            onDietChanged: (diet) => _save(preferences.copyWith(diet: diet)),
            onNumberOfDaysChanged: (days) {
              _save(preferences.copyWith(numberOfDays: days));
            },
            onMealsPerDayChanged: (meals) {
              _save(preferences.copyWith(mealsPerDay: meals));
            },
          ),
          TextField(
            controller: _excludedIngredientsController,
            onChanged: (text) {
              _save(
                preferences.copyWith(
                  excludedIngredients: parseIngredientList(text),
                ),
              );
            },
            decoration: const InputDecoration(
              labelText: 'Excluded ingredients',
              hintText: 'For example: nuts, dairy, shellfish',
              helperText: 'Separate ingredients with commas.',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
