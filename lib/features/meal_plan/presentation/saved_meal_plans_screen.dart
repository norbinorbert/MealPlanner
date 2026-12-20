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

/// Lists the meal plans stored on the device, newest first.
class SavedMealPlansScreen extends ConsumerWidget {
  const SavedMealPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(savedMealPlansProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved meal plans')),
      body: plans.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: 'Could not load the saved meal plans.',
          onRetry: () => ref.invalidate(savedMealPlansProvider),
        ),
        data: (plans) {
          if (plans.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(AppDimensions.contentPaddingLarge),
                child: Text(
                  'No saved meal plans yet. Generate a plan and tap '
                  '"Save plan" to keep it.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.contentPaddingLarge),
            itemCount: plans.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppDimensions.itemSpacingMedium),
            itemBuilder: (context, index) {
              return _SavedMealPlanTile(saved: plans[index]);
            },
          );
        },
      ),
    );
  }
}

class _SavedMealPlanTile extends StatelessWidget {
  const _SavedMealPlanTile({required this.saved});

  final SavedMealPlan saved;

  @override
  Widget build(BuildContext context) {
    final dayCount = saved.plan.days.length;
    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surfaceSecondary,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(
          '${saved.plan.diet.label} · '
          '$dayCount ${dayCount == 1 ? 'day' : 'days'}',
          style: AppTypography.emphasis,
        ),
        subtitle: Text('Saved on ${formatSavedDate(context, saved.savedAt)}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(AppRoutes.savedMealPlan(saved.id)),
      ),
    );
  }
}

/// The date and time a meal plan was saved, in the device's format.
String formatSavedDate(BuildContext context, DateTime savedAt) {
  final localizations = MaterialLocalizations.of(context);
  final date = localizations.formatShortDate(savedAt);
  final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(savedAt));
  return '$date, $time';
}
