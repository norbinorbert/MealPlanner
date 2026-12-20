import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_planner/core/network/api_exception.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:meal_planner/features/meal_plan/presentation/meal_plan_generator_screen.dart';
import 'package:meal_planner/features/meal_plan/presentation/meal_plan_providers.dart';
import 'package:meal_planner/features/preferences/domain/user_preferences.dart';
import 'package:meal_planner/features/preferences/presentation/preferences_providers.dart';
import 'package:meal_planner/features/shopping_list/presentation/shopping_list_providers.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';
import '../../support/pump.dart';

void main() {
  late FakeMealPlanRepository mealPlans;
  late InMemoryShoppingListRepository shoppingList;
  late InMemoryPreferencesRepository preferences;

  setUp(() {
    mealPlans = FakeMealPlanRepository();
    shoppingList = InMemoryShoppingListRepository();
    preferences = InMemoryPreferencesRepository();
  });

  Future<void> pumpGenerator(WidgetTester tester) async {
    await pumpScreen(
      tester,
      const MealPlanGeneratorScreen(),
      size: const Size(390, 1600),
      overrides: [
        mealPlanRepositoryProvider.overrideWithValue(mealPlans),
        shoppingListRepositoryProvider.overrideWithValue(shoppingList),
        preferencesRepositoryProvider.overrideWithValue(preferences),
      ],
    );
    await tester.pump();
  }

  Future<void> tapGenerate(WidgetTester tester) async {
    await tester.tap(find.text('Generate Meal Plan'));
    await tester.pump();
  }

  FilledButton generateButton(WidgetTester tester) {
    return tester.widget<FilledButton>(find.byType(FilledButton));
  }

  testWidgets('the form starts from the stored preferences', (tester) async {
    preferences = InMemoryPreferencesRepository(
      const UserPreferences(
        diet: MealDiet.vegan,
        numberOfDays: 7,
        mealsPerDay: 2,
        excludedIngredients: ['nuts', 'dairy'],
      ),
    );

    await pumpGenerator(tester);
    await tapGenerate(tester);

    expect(find.widgetWithText(TextField, 'nuts, dairy'), findsOneWidget);
    final request = mealPlans.requests.single;
    expect(request.diet, MealDiet.vegan);
    expect(request.numberOfDays, 7);
    expect(request.mealsPerDay, 2);
    expect(request.excludedIngredients, ['nuts', 'dairy']);
  });

  testWidgets('the chosen options are sent when generating', (tester) async {
    await pumpGenerator(tester);

    await tester.tap(find.text('Vegetarian'));
    await tester.tap(find.text('1'));
    await tester.tap(find.text('2'));
    await tester.enterText(
      find.byType(TextField),
      'mushrooms, , Peanut butter ',
    );
    await tapGenerate(tester);

    final request = mealPlans.requests.single;
    expect(request.diet, MealDiet.vegetarian);
    expect(request.numberOfDays, 1);
    expect(request.mealsPerDay, 2);
    expect(request.excludedIngredients, ['mushrooms', 'Peanut butter']);
  });

  testWidgets('Generate is disabled while a plan is being generated', (
    tester,
  ) async {
    final generation = Completer<MealPlan>();
    mealPlans.onGenerate = (request) => generation.future;
    await pumpGenerator(tester);

    expect(generateButton(tester).onPressed, isNotNull);

    await tapGenerate(tester);

    expect(generateButton(tester).onPressed, isNull);
    expect(find.text('Generating your meal plan...'), findsOneWidget);

    // A second tap must not start a second (costly) generation.
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    await tester.pump();
    expect(mealPlans.requests, hasLength(1));

    generation.complete(mealPlan());
    await tester.pump();

    expect(generateButton(tester).onPressed, isNotNull);
    expect(find.text('Generating your meal plan...'), findsNothing);
    expect(find.text('Lentil soup 1'), findsOneWidget);
  });

  testWidgets('shows the plan by day and meal, with calories', (tester) async {
    mealPlans.onGenerate = (request) => mealPlan(days: 2, diet: request.diet);
    await pumpGenerator(tester);

    await tapGenerate(tester);

    expect(find.text('Regular meal plan'), findsOneWidget);
    expect(find.text('Day 1'), findsOneWidget);
    expect(find.text('Day 2'), findsOneWidget);
    expect(find.text('Lentil soup 1'), findsOneWidget);
    expect(find.text('Vegetable curry 2'), findsOneWidget);
    expect(find.text('Lunch'), findsNWidgets(2));
    expect(find.text('Dinner'), findsNWidgets(2));
    // Two meals of 500 kcal per day: four meal labels and two day totals.
    expect(find.text('500 kcal'), findsNWidgets(4));
    expect(find.text('1000 kcal'), findsNWidgets(2));
  });

  testWidgets('a failed generation explains why and can be retried', (
    tester,
  ) async {
    mealPlans.onGenerate = (request) {
      throw const ApiException(
        'The AI service is busy. Try again in a minute.',
      );
    };
    await pumpGenerator(tester);

    await tapGenerate(tester);

    expect(
      find.text('The AI service is busy. Try again in a minute.'),
      findsOneWidget,
    );
    expect(generateButton(tester).onPressed, isNotNull);

    mealPlans.onGenerate = (request) => mealPlan();
    await tester.tap(find.text('Retry'));
    await tester.pump();

    expect(mealPlans.requests, hasLength(2));
    expect(find.text('Retry'), findsNothing);
    expect(find.text('Lentil soup 1'), findsOneWidget);
  });

  testWidgets('a plan with the wrong structure is reported, not shown', (
    tester,
  ) async {
    mealPlans.onGenerate = (request) {
      throw const FormatException(
        'The generated meal plan has an invalid number of days.',
      );
    };
    await pumpGenerator(tester);

    await tapGenerate(tester);

    expect(
      find.text('The generated meal plan has an invalid number of days.'),
      findsOneWidget,
    );
    expect(find.text('Day 1'), findsNothing);
  });

  testWidgets('a generated plan can be saved, but only once', (tester) async {
    await pumpGenerator(tester);
    await tapGenerate(tester);

    await tester.tap(find.text('Save plan'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Save plan'), findsNothing);
    expect(mealPlans.saved, hasLength(1));
    expect(
      mealPlans.saved.single.plan.days.single.meals.first.name,
      'Generated lunch',
    );

    await tester.tap(find.text('Saved'), warnIfMissed: false);
    await tester.pump();
    expect(mealPlans.saved, hasLength(1));
  });

  testWidgets('the ingredients of a plan can be added to the shopping list', (
    tester,
  ) async {
    await pumpGenerator(tester);
    await tapGenerate(tester);

    await tester.tap(find.text('Add to shopping list'));
    await tester.pumpAndSettle();

    // Lunch and dinner both use 80 g of rice, which becomes one entry.
    expect(find.text('1 item added to the shopping list.'), findsOneWidget);
    expect(shoppingList.items.single.name, 'Rice');
    expect(shoppingList.items.single.quantityLabel, '160 g');

    await tester.tap(find.text('View'));
    await tester.pumpAndSettle();

    expect(find.text('Opened /shopping-list'), findsOneWidget);
  });

  testWidgets('Saved plans opens the list of saved plans', (tester) async {
    await pumpGenerator(tester);

    await tester.tap(find.text('Saved plans'));
    await tester.pumpAndSettle();

    expect(find.text('Opened /meal-plan/saved'), findsOneWidget);
  });

  testWidgets('fits a small phone without overflowing', (tester) async {
    mealPlans.onGenerate = (request) => mealPlan(days: 3);
    await pumpScreen(
      tester,
      const MealPlanGeneratorScreen(),
      size: smallPhoneSize,
      overrides: [
        mealPlanRepositoryProvider.overrideWithValue(mealPlans),
        shoppingListRepositoryProvider.overrideWithValue(shoppingList),
        preferencesRepositoryProvider.overrideWithValue(preferences),
      ],
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Generate Meal Plan'));
    await tapGenerate(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Day 1'), findsOneWidget);
  });
}
