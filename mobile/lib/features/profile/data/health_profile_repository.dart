import 'package:dio/dio.dart';

import '../../auth/data/session.dart';

class HealthProfileRepository {
  Future<dynamic> request(String method, {Map<String, dynamic>? data}) async {
    final token = await session.storage.read(key: 'access_token');

    try {
      final response = await session.api.request(
        '/health-profile',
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

  Future<Map<String, dynamic>?> getProfile() async {
    final response = await request('GET');

    if (response['configured'] != true) {
      return null;
    }

    return Map<String, dynamic>.from(response['profile'] as Map);
  }

  Future<Map<String, dynamic>> saveProfile({
    required String diabetesStatus,
    required String healthGoal,
    bool? familyHistory,
  }) async {
    final response = await request(
      'PATCH',
      data: {
        'diabetesStatus': diabetesStatus,
        'healthGoal': healthGoal,
        'familyHistory': familyHistory,
      },
    );

    return Map<String, dynamic>.from(response as Map);
  }
}

final healthProfileRepository = HealthProfileRepository();
