import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';
import '../recipes/presentation/recipe_providers.dart';

/// The search field and filter chips above the recipe list.
///
/// Only forwards the user's choices to [recipeFilterProvider]; matching the
/// recipes happens there.
class RecipeFilterBar extends ConsumerWidget {
  const RecipeFilterBar({super.key});

  /// The preparation times, in minutes, offered as "at most" filters.
  static const prepTimeOptions = [15, 30, 45];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(recipeFilterProvider);
    final mealTypes = ref.watch(recipeMealTypesProvider);
    final notifier = ref.read(recipeFilterProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppDimensions.itemSpacing,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.contentPaddingLarge,
          ),
          child: TextField(
            onChanged: notifier.setQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search recipes',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              filled: true,
              fillColor: AppColors.surfaceSecondary,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  AppDimensions.cornerRadiusMedium,
                ),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.contentPaddingLarge,
          ),
          child: Row(
            spacing: AppDimensions.itemSpacing,
            children: [
              FilterChip(
                label: const Text('Favorites'),
                selected: filter.favoritesOnly,
                onSelected: (_) => notifier.toggleFavoritesOnly(),
              ),
              for (final mealType in mealTypes)
                FilterChip(
                  label: Text(mealType),
                  selected: filter.mealType == mealType,
                  onSelected: (_) => notifier.toggleMealType(mealType),
                ),
              for (final minutes in prepTimeOptions)
                FilterChip(
                  label: Text('Up to $minutes min'),
                  selected: filter.maxPrepMinutes == minutes,
                  onSelected: (_) => notifier.toggleMaxPrepMinutes(minutes),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
