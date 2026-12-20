import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../domain/meal_plan.dart';

/// Generates a meal plan as decoded JSON.
///
/// The repository depends on this interface, so the remote service can be
/// replaced with a fake in tests.
abstract interface class AiMealPlanService {
  Future<Map<String, dynamic>> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  });
}

/// [AiMealPlanService] that calls the app's own backend.
///
/// The app never talks to the AI provider directly: the provider's API key
/// stays on the backend, which also validates the request and the AI answer.
class RemoteAiMealPlanService implements AiMealPlanService {
  const RemoteAiMealPlanService(this._dio);

  // Generating text takes far longer than reading stored data.
  static const _generationTimeout = Duration(seconds: 60);

  final Dio _dio;

  /// Requests a plan with `POST /meal-plans/generate`.
  ///
  /// Throws an [ApiException] when the request fails or the answer is not a
  /// JSON object.
  @override
  Future<Map<String, dynamic>> generate({
    required MealDiet diet,
    required int numberOfDays,
    required int mealsPerDay,
    required List<String> excludedIngredients,
  }) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        '/meal-plans/generate',
        data: {
          'diet': diet.name,
          'days': numberOfDays,
          'mealsPerDay': mealsPerDay,
          'excludedIngredients': excludedIngredients,
        },
        options: Options(receiveTimeout: _generationTimeout),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        'The server sent the meal plan in a format the app does not '
        'understand.',
      );
    }
    return data;
  }
}
