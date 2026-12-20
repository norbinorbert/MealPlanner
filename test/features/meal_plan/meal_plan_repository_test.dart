import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/network/api_exception.dart';
import 'package:meal_planner/features/meal_plan/data/ai_meal_plan_service.dart';
import 'package:meal_planner/features/meal_plan/data/meal_plan_local_data_source.dart';
import 'package:meal_planner/features/meal_plan/data/meal_plan_repository_impl.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';
import '../../support/test_database.dart';

void main() {
  late Database database;

  setUp(() async {
    database = await openTestDatabase();
  });

  tearDown(() => database.close());

  MealPlanRepositoryImpl repositoryWith(AiMealPlanService service) {
    return MealPlanRepositoryImpl(
      service: service,
      storage: MealPlanLocalDataSource(Future.value(database)),
    );
  }

  /// A repository whose AI always answers with [json].
  MealPlanRepositoryImpl repositoryAnswering(Map<String, dynamic> json) {
    return repositoryWith(
      FakeAiMealPlanService(({
        required diet,
        required numberOfDays,
        required mealsPerDay,
        required excludedIngredients,
      }) {
        return json;
      }),
    );
  }

  Future<MealPlan> generate(
    MealPlanRepositoryImpl repository, {
    int numberOfDays = 2,
    int mealsPerDay = 3,
  }) {
    return repository.generate(
      diet: MealDiet.vegan,
      numberOfDays: numberOfDays,
      mealsPerDay: mealsPerDay,
      excludedIngredients: const ['mushrooms'],
    );
  }

  group('generating', () {
    test('returns a plan with the requested days and meals', () async {
      final repository = repositoryAnswering(mealPlanJson(days: 2));

      final plan = await generate(repository);

      expect(plan.diet, MealDiet.vegan);
      expect(plan.days.map((day) => day.dayNumber), [1, 2]);
      for (final day in plan.days) {
        expect(day.meals.map((meal) => meal.mealType), [
          'breakfast',
          'lunch',
          'dinner',
        ]);
      }
      final meal = plan.days.first.meals.first;
      expect(meal.name, 'Rice bowl 1 breakfast');
      expect(meal.calories, 500);
      expect(meal.ingredients.single.name, 'Rice');
      expect(meal.ingredients.single.amount, 80);
      expect(meal.ingredients.single.unit, 'g');
    });

    test('sends the preferences to the AI service', () async {
      late GenerationRequest received;
      final repository = repositoryWith(
        FakeAiMealPlanService(({
          required diet,
          required numberOfDays,
          required mealsPerDay,
          required excludedIngredients,
        }) {
          received = (
            diet: diet,
            numberOfDays: numberOfDays,
            mealsPerDay: mealsPerDay,
            excludedIngredients: excludedIngredients,
          );
          return mealPlanJson(days: 2);
        }),
      );

      await generate(repository);

      expect(received.diet, MealDiet.vegan);
      expect(received.numberOfDays, 2);
      expect(received.mealsPerDay, 3);
      expect(received.excludedIngredients, ['mushrooms']);
    });

    test('rejects a plan with fewer days than requested', () {
      final repository = repositoryAnswering(mealPlanJson(days: 1));

      expect(
        generate(repository, numberOfDays: 3),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('number of days'),
          ),
        ),
      );
    });

    test('rejects a day with fewer meals than requested', () {
      final json = mealPlanJson(days: 2);
      ((json['days'] as List)[1]['meals'] as List).removeLast();

      expect(
        generate(repositoryAnswering(json)),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('number of meals'),
          ),
        ),
      );
    });

    test('rejects days that are not numbered in order', () {
      final json = mealPlanJson(days: 2);
      (json['days'] as List)[1]['day'] = 5;

      expect(generate(repositoryAnswering(json)), throwsFormatException);
    });

    test('accepts calories sent as a numeric string', () async {
      final json = mealPlanJson(days: 2);
      (json['days'] as List)[0]['meals'][1]['calories'] = '400';

      final plan = await generate(repositoryAnswering(json));

      expect(plan.days.first.meals[1].calories, 400);
    });

    test('rejects calories that are not a number', () {
      final json = mealPlanJson(days: 2);
      (json['days'] as List)[0]['meals'][1]['calories'] = 'about 350';

      expect(generate(repositoryAnswering(json)), throwsFormatException);
    });

    test('rejects a meal that lacks a required field', () {
      for (final field in ['name', 'type', 'calories', 'ingredients']) {
        final json = mealPlanJson(days: 2);
        ((json['days'] as List)[0]['meals'][0] as Map).remove(field);

        expect(
          generate(repositoryAnswering(json)),
          throwsFormatException,
          reason: 'a meal without "$field" must be rejected',
        );
      }
    });

    test('rejects an answer without days', () {
      expect(
        generate(repositoryAnswering({'plan': 'eat well'})),
        throwsFormatException,
      );
    });

    test('passes on the error of a failing AI service', () {
      const failure = ApiException('The AI service is busy.', statusCode: 503);
      final repository = repositoryWith(
        FakeAiMealPlanService(({
          required diet,
          required numberOfDays,
          required mealsPerDay,
          required excludedIngredients,
        }) {
          throw failure;
        }),
      );

      expect(generate(repository), throwsA(same(failure)));
    });
  });

  group('saved plans', () {
    test('a saved plan is read back unchanged', () async {
      final repository = repositoryAnswering(mealPlanJson(days: 2));
      final plan = await generate(repository);

      final saved = await repository.save(plan);
      final stored = (await repository.savedPlans()).single;

      expect(stored.id, saved.id);
      expect(
        stored.savedAt.millisecondsSinceEpoch,
        saved.savedAt.millisecondsSinceEpoch,
      );
      expect(stored.plan.diet, MealDiet.vegan);
      expect(stored.plan.days, hasLength(2));
      final meal = stored.plan.days.last.meals.last;
      expect(meal.name, 'Rice bowl 2 dinner');
      expect(meal.mealType, 'dinner');
      expect(meal.calories, 500);
      expect(meal.ingredients.single.amount, 80);
    });

    test('saved plans survive a restart and are listed newest first', () async {
      final repository = repositoryAnswering(const {});
      final first = await repository.save(mealPlan(days: 1));
      final second = await repository.save(mealPlan(days: 3));

      // A new repository over the same database, as after an app restart.
      final afterRestart = repositoryAnswering(const {});
      final stored = await afterRestart.savedPlans();

      expect(stored.map((saved) => saved.id), [second.id, first.id]);
      expect(stored.first.plan.days, hasLength(3));
    });

    test('deleting removes only the chosen plan', () async {
      final repository = repositoryAnswering(const {});
      final kept = await repository.save(mealPlan());
      final removed = await repository.save(mealPlan());

      await repository.delete(removed.id);

      expect((await repository.savedPlans()).map((saved) => saved.id), [
        kept.id,
      ]);
    });

    test('a plan stored in an unreadable form is skipped', () async {
      final repository = repositoryAnswering(const {});
      final readable = await repository.save(mealPlan());
      await database.insert('meal_plans', {
        'saved_at': 0,
        'diet': 'regular',
        'days': 'not json',
      });
      await database.insert('meal_plans', {
        'saved_at': 0,
        'diet': 'carnivore',
        'days': '[]',
      });

      expect((await repository.savedPlans()).map((saved) => saved.id), [
        readable.id,
      ]);
    });
  });

  test('a day adds up the calories of its meals', () {
    final day = MealPlanDay(
      dayNumber: 1,
      meals: [
        plannedMeal(mealType: 'breakfast', calories: 350),
        plannedMeal(mealType: 'lunch', calories: 600),
        plannedMeal(mealType: 'dinner', calories: 550),
      ],
    );

    expect(day.totalCalories, 1500);
  });

  test('excluded ingredients are read from comma-separated text', () {
    expect(parseIngredientList(' nuts, dairy ,, shellfish '), [
      'nuts',
      'dairy',
      'shellfish',
    ]);
    expect(parseIngredientList('  '), isEmpty);
  });
}
