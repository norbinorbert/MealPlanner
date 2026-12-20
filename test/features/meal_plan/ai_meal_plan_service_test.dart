import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/network/api_exception.dart';
import 'package:meal_planner/features/meal_plan/data/ai_meal_plan_service.dart';
import 'package:meal_planner/features/meal_plan/domain/meal_plan.dart';

import '../../support/fakes.dart';
import '../../support/fixtures.dart';

void main() {
  Future<Map<String, dynamic>> generate(RemoteAiMealPlanService service) {
    return service.generate(
      diet: MealDiet.vegetarian,
      numberOfDays: 3,
      mealsPerDay: 2,
      excludedIngredients: const ['mushrooms'],
    );
  }

  test('posts the preferences to the backend and returns its answer', () async {
    final answer = mealPlanJson(days: 3, mealTypes: ['lunch', 'dinner']);
    final (dio, adapter) = fakeDio((options) => jsonResponse(answer));

    final json = await generate(RemoteAiMealPlanService(dio));

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.toString(), 'http://api.test/meal-plans/generate');
    expect(request.data, {
      'diet': 'vegetarian',
      'days': 3,
      'mealsPerDay': 2,
      'excludedIngredients': ['mushrooms'],
    });
    expect(json, answer);
  });

  test('allows more time than ordinary requests', () async {
    final (dio, adapter) = fakeDio((options) => jsonResponse(mealPlanJson()));

    await generate(RemoteAiMealPlanService(dio));

    expect(
      adapter.requests.single.receiveTimeout,
      greaterThanOrEqualTo(const Duration(seconds: 30)),
    );
  });

  test('a rejected plan carries the explanation of the backend', () async {
    final (dio, _) = fakeDio(
      (options) => jsonResponse({
        'error': {
          'code': 'invalid_ai_response',
          'message':
              'The AI returned a meal plan that cannot be used: '
              '"Chicken salad" is not vegetarian.',
        },
      }, statusCode: 502),
    );

    expect(
      generate(RemoteAiMealPlanService(dio)),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 502)
            .having(
              (error) => error.message,
              'message',
              contains('"Chicken salad" is not vegetarian'),
            ),
      ),
    );
  });

  test('an answer that is not a JSON object is an API error', () async {
    final (dio, _) = fakeDio((options) => jsonResponse(['not', 'a', 'plan']));

    expect(
      generate(RemoteAiMealPlanService(dio)),
      throwsA(isA<ApiException>()),
    );
  });
}
