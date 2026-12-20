import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/network/api_exception.dart';
import 'package:meal_planner/features/recipes/data/recipe_api_service.dart';

import '../../support/fakes.dart';

void main() {
  test('requests GET /recipes and returns the valid recipes', () async {
    final (dio, adapter) = fakeDio(
      (options) => jsonResponse([
        {'id': '1', 'name': 'Tomato Soup', 'mealType': 'Lunch'},
        {'id': null, 'name': 'No identifier'},
        {'id': '3', 'name': ''},
        'not a recipe',
        {'id': '4', 'name': 'Dal Fry'},
      ]),
    );

    final recipes = await RecipeApiService(dio).fetchRecipes();

    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.uri.toString(), 'http://api.test/recipes');
    expect(recipes.map((recipe) => recipe.name), ['Tomato Soup', 'Dal Fry']);
  });

  test('an empty list is a successful answer', () async {
    final (dio, _) = fakeDio((options) => jsonResponse(const <Object>[]));

    expect(await RecipeApiService(dio).fetchRecipes(), isEmpty);
  });

  test('an answer that is not a list is reported as an API error', () async {
    final (dio, _) = fakeDio((options) => jsonResponse({'recipes': []}));

    expect(RecipeApiService(dio).fetchRecipes(), throwsA(isA<ApiException>()));
  });

  test('a server error carries the message of the backend', () async {
    final (dio, _) = fakeDio(
      (options) => jsonResponse({
        'error': {
          'code': 'internal_error',
          'message': 'Unexpected server error.',
        },
      }, statusCode: 500),
    );

    expect(
      RecipeApiService(dio).fetchRecipes(),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 500)
            .having(
              (error) => error.message,
              'message',
              'Unexpected server error.',
            ),
      ),
    );
  });

  test('a failed connection is reported as an unreachable server', () async {
    final (dio, _) = fakeDio(
      (options) => throw DioException.connectionError(
        requestOptions: options,
        reason: 'Connection refused',
      ),
    );

    expect(
      RecipeApiService(dio).fetchRecipes(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('Could not reach the server'),
        ),
      ),
    );
  });
}
