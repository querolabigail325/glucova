import 'package:dio/dio.dart';

import '../../auth/data/session.dart';

class NutritionRepository {
  Future<dynamic> request({
    String path = '',
    String method = 'GET',
    Object? data,
  }) async {
    final token = await session.storage.read(key: 'access_token');

    try {
      final response = await session.api.request(
        '/nutrition/meals$path',
        data: data,
        options: Options(
          method: method,
          headers: {'Authorization': 'Bearer $token'},
        ),
      );

      return response.data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await session.logout();
      }

      rethrow;
    }
  }

  // Consultar registros.
  Future<List<Map<String, dynamic>>> getMeals() async {
    final data = await request() as List;

    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  // Registrar comida.
  Future<void> addMeal(Map<String, dynamic> meal) async {
    await request(method: 'POST', data: meal);
  }

  // Editar comida.
  Future<void> updateMeal(String id, Map<String, dynamic> meal) async {
    await request(path: '/$id', method: 'PATCH', data: meal);
  }

  // Eliminar comida.
  Future<void> deleteMeal(String id) async {
    await request(path: '/$id', method: 'DELETE');
  }
}

final nutritionRepository = NutritionRepository();
