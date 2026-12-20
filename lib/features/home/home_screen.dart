import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/components/error_view.dart';
import '../../core/components/toolbar.dart';
import '../../core/components/progress_card.dart';
import '../../core/network/api_exception.dart';
import 'recipe_card.dart';
import 'recipe_filter_bar.dart';
import 'recipe_freshness_notice.dart';
import '../../core/theme/dimensions.dart';
import '../recipes/domain/recipe_catalog.dart';
import '../recipes/presentation/recipe_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipes = ref.watch(recipeCatalogProvider);
    Future<void> refresh() {
      return ref.read(recipeCatalogProvider.notifier).refresh();
    }

    return SafeArea(
      child: Column(
        children: [
          const Toolbar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      AppDimensions.contentPaddingLarge,
                      AppDimensions.contentPadding,
                      AppDimensions.contentPaddingLarge,
                      AppDimensions.contentPadding,
                    ),
                    sliver: SliverToBoxAdapter(child: ProgressCard()),
                  ),
                  ...recipes.when(
                    loading: () => const [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ],
                    error: (error, _) => [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: ErrorView(
                          message: describeError(
                            error,
                            fallback: 'Could not load recipes.',
                          ),
                          onRetry: refresh,
                        ),
                      ),
                    ],
                    data: (catalog) => [
                      const SliverToBoxAdapter(child: RecipeFilterBar()),
                      if (catalog.freshness != RecipeFreshness.fresh)
                        SliverPadding(
                          padding: const EdgeInsets.only(
                            top: AppDimensions.itemSpacingMedium,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: RecipeFreshnessNotice(
                              catalog: catalog,
                              onRetry: refresh,
                            ),
                          ),
                        ),
                      const _RecipeList(),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The recipes that match the current search and filters, built lazily.
class _RecipeList extends ConsumerWidget {
  const _RecipeList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipes = ref.watch(filteredRecipesProvider);
    if (recipes.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: _EmptyRecipeList(),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.contentPaddingLarge,
        AppDimensions.contentPadding,
        AppDimensions.contentPaddingLarge,
        AppDimensions.contentPadding,
      ),
      sliver: SliverList.separated(
        itemCount: recipes.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppDimensions.contentPadding),
        itemBuilder: (context, index) => RecipeCard(recipe: recipes[index]),
      ),
    );
  }
}

/// Explains why no recipe is listed; the reason decides what the user can do.
class _EmptyRecipeList extends ConsumerWidget {
  const _EmptyRecipeList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(recipeFilterProvider);
    final hasFavorites = ref.watch(
      favoriteProvider.select(
        (favorites) => favorites.value?.isNotEmpty ?? false,
      ),
    );

    final String message;
    if (!filter.isActive) {
      message = 'No recipes found.';
    } else if (filter.favoritesOnly && !hasFavorites) {
      message =
          'You have no favorite recipes yet. '
          'Tap the heart on a recipe to add it.';
    } else {
      message = 'No recipes match. Try another search or filter.';
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.contentPaddingLarge),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}
