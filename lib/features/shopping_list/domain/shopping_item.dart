import '../../../core/formatting/quantity.dart';
import '../../meal_plan/domain/meal_plan.dart';

/// An entry of the shopping list as stored on the device.
class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.name,
    required this.unit,
    required this.isPurchased,
    this.amount,
  });

  final int id;
  final String name;

  /// Quantity in [unit], or `null` when no quantity is known.
  final double? amount;
  final String unit;

  /// Whether the user has marked this entry as bought.
  final bool isPurchased;

  /// The quantity as text, such as `200 g`; empty when there is none.
  String get quantityLabel => formatQuantity(amount, unit);
}

/// An entry that is about to be added to the shopping list.
class ShoppingItemDraft {
  const ShoppingItemDraft({required this.name, this.amount, this.unit = ''});

  final String name;
  final double? amount;
  final String unit;
}

/// The ingredients needed for [plan], as shopping list entries.
///
/// The same ingredient usually appears in several meals. Ingredients with
/// the same name and unit (ignoring case) become one entry with the amounts
/// added up. An ingredient that is listed in different units stays on
/// separate lines, because such amounts cannot be added reliably.
List<ShoppingItemDraft> shoppingItemsForMealPlan(MealPlan plan) {
  final combined = <String, ShoppingItemDraft>{};
  for (final day in plan.days) {
    for (final meal in day.meals) {
      for (final ingredient in meal.ingredients) {
        final key =
            '${ingredient.name.toLowerCase()}|${ingredient.unit.toLowerCase()}';
        final existing = combined[key];
        final hasAmount = existing?.amount != null || ingredient.amount != null;
        combined[key] = ShoppingItemDraft(
          name: existing?.name ?? ingredient.name,
          unit: existing?.unit ?? ingredient.unit,
          amount: hasAmount
              ? (existing?.amount ?? 0) + (ingredient.amount ?? 0)
              : null,
        );
      }
    }
  }
  return combined.values.toList();
}
