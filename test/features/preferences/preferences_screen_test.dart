import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:meal_planner/features/preferences/domain/user_preferences.dart';
import 'package:meal_planner/features/preferences/presentation/preferences_providers.dart';
import 'package:meal_planner/features/preferences/presentation/preferences_screen.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

void main() {
  late InMemoryPreferencesRepository repository;

  Future<void> pumpPreferences(
    WidgetTester tester, {
    Size size = phoneSize,
  }) async {
    await pumpScreen(
      tester,
      const PreferencesScreen(),
      size: size,
      overrides: [preferencesRepositoryProvider.overrideWithValue(repository)],
    );
    await tester.pump();
  }

  List<int> selectedNumbers(WidgetTester tester) {
    return tester
        .widgetList<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
        .map((button) => button.selected.single)
        .toList();
  }

  testWidgets('shows the stored preferences', (tester) async {
    repository = InMemoryPreferencesRepository(
      const UserPreferences(
        diet: MealDiet.vegetarian,
        numberOfDays: 7,
        mealsPerDay: 2,
        excludedIngredients: ['nuts', 'mushrooms'],
      ),
    );

    await pumpPreferences(tester);

    final diet = tester.widget<SegmentedButton<MealDiet>>(
      find.byType(SegmentedButton<MealDiet>),
    );
    expect(diet.selected, {MealDiet.vegetarian});
    expect(selectedNumbers(tester), [7, 2]);
    expect(find.widgetWithText(TextField, 'nuts, mushrooms'), findsOneWidget);
  });

  testWidgets('every change is stored right away', (tester) async {
    repository = InMemoryPreferencesRepository();
    await pumpPreferences(tester);

    await tester.tap(find.text('Vegan'));
    await tester.pump();
    expect(repository.stored.diet, MealDiet.vegan);

    await tester.tap(find.text('7'));
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(selectedNumbers(tester), [7, 2]);
    expect(repository.stored.numberOfDays, 7);
    expect(repository.stored.mealsPerDay, 2);

    await tester.enterText(find.byType(TextField), 'dairy, shellfish');
    await tester.pump();
    expect(repository.stored.excludedIngredients, ['dairy', 'shellfish']);

    // Earlier choices are kept when another setting changes.
    expect(repository.stored.diet, MealDiet.vegan);
  });

  testWidgets('fits a small phone without overflowing', (tester) async {
    repository = InMemoryPreferencesRepository();

    await pumpPreferences(tester, size: smallPhoneSize);

    expect(tester.takeException(), isNull);
    expect(find.text('Preferences'), findsOneWidget);
  });
}
