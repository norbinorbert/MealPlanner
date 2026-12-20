import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'recipe_dto.dart';

/// Executes the recipe requests of the backend.
class RecipeApiService {
  const RecipeApiService(this._dio);

  final Dio _dio;

  /// Downloads all recipes with `GET /recipes`.
  ///
  /// Records without an ID or a name are skipped. Throws an [ApiException]
  /// when the request fails or the answer is not a list.
  Future<List<RecipeDto>> fetchRecipes() async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>('/recipes');
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }

    final data = response.data;
    if (data is! List) {
      throw const ApiException(
        'The server sent the recipes in a format the app does not understand.',
      );
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(RecipeDto.fromJson)
        .where((recipe) => recipe.isValid)
        .toList();
  }
}
