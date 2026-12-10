import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Session extends ChangeNotifier {
  Session({Dio? client, FlutterSecureStorage? storage})
    : api =
          client ??
          Dio(
            BaseOptions(
              baseUrl: const String.fromEnvironment(
                'API_URL',
                defaultValue: 'http://127.0.0.1:3000/api',
              ),
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ),
          ),
      storage = storage ?? const FlutterSecureStorage();
  final Dio api;
  final FlutterSecureStorage storage;
  Map<String, dynamic>? user;
  bool ready = false;
  String? startupError;
  bool get signedIn => user != null;
  Future<void> restore() async {
    ready = false;
    startupError = null;
    notifyListeners();
    try {
      final token = await storage.read(key: 'access_token');
      if (token != null) {
        final response = await api.get<Map<String, dynamic>>(
          '/auth/me',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        user = response.data!;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await storage.delete(key: 'access_token');
      } else {
        startupError = message(e);
      }
    } catch (_) {
      startupError = 'No se pudo recuperar la sesión.';
    } finally {
      ready = true;
      notifyListeners();
    }
  }

  Future<void> authenticate(
    String email,
    String password, {
    String? name,
  }) async {
    final response = await api.post<Map<String, dynamic>>(
      name == null ? '/auth/login' : '/auth/register',
      data: {
        'email': email,
        'password': password,
        if (name != null) 'name': name,
      },
    );
    final data = response.data!;
    await storage.write(
      key: 'access_token',
      value: data['accessToken'] as String,
    );
    user = Map<String, dynamic>.from(data['user'] as Map);
    notifyListeners();
  }

  Future<void> logout() async {
    await storage.delete(key: 'access_token');
    user = null;
    startupError = null;
    notifyListeners();
  }

  static String message(Object e) {
    if (e is DioException) {
      switch (e.response?.statusCode) {
        case 401:
          return 'Credenciales inválidas o sesión vencida.';
        case 409:
          return 'El correo ya está registrado.';
        case 400:
          return 'Revisa los datos ingresados.';
        case 429:
          return 'Demasiados intentos. Intenta más tarde.';
      }
      if (e.response == null)
        return 'No se pudo conectar al servidor. Verifica NestJS y la conexión Wi-Fi.';
    }
    return 'No se pudo completar la operación.';
  }
}

final session = Session();
