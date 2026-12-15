import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/notifications/reminder_sync_service.dart';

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
  bool needsHealthSetup = false;

  String? startupError;

  int _sessionVersion = 0;

  bool get signedIn => user != null;

  String get userName {
    final name = user?['name']?.toString().trim() ?? '';
    return name.isEmpty ? 'Usuario' : name;
  }

  void updateUser(Map<String, dynamic> updatedUser) {
    user = updatedUser;
    notifyListeners();
  }

  void finishHealthSetup() {
    needsHealthSetup = false;
    notifyListeners();
  }

  Future<void> syncReminders() async {
    final userId = user?['id'];
    final version = _sessionVersion;

    if (userId == null) return;

    try {
      final token = await storage.read(key: 'access_token');

      if (token == null) return;

      final response = await api.get(
        '/tracking/reminders',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (_sessionVersion != version || user?['id'] != userId) {
        return;
      }

      final records = (response.data as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      await reminderSyncService.synchronize(records);
    } catch (_) {
      debugPrint('No se pudieron sincronizar los recordatorios.');
    }
  }

  Future<void> clearReminders() async {
    try {
      await reminderSyncService.clear();
    } catch (_) {
      debugPrint('No se pudieron cancelar los recordatorios.');
    }
  }

  Future<void> restore() async {
    _sessionVersion++;

    ready = false;
    startupError = null;
    user = null;
    needsHealthSetup = false;

    notifyListeners();

    try {
      final token = await storage.read(key: 'access_token');

      if (token != null) {
        final response = await api.get<Map<String, dynamic>>(
          '/auth/me',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );

        user = response.data!;

        await syncReminders();
      } else {
        await clearReminders();
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await storage.delete(key: 'access_token');
        await clearReminders();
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
      data: {'email': email, 'password': password, 'name': ?name},
    );

    final data = response.data!;

    _sessionVersion++;

    await clearReminders();

    await storage.write(
      key: 'access_token',
      value: data['accessToken'] as String,
    );

    user = Map<String, dynamic>.from(data['user'] as Map);

    needsHealthSetup = name != null;

    await syncReminders();

    notifyListeners();
  }

  Future<void> logout() async {
    _sessionVersion++;

    user = null;
    startupError = null;
    needsHealthSetup = false;

    try {
      await storage.delete(key: 'access_token');
    } finally {
      await clearReminders();
      notifyListeners();
    }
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

      if (e.response == null) {
        return 'No se pudo conectar al servidor. '
            'Verifica tu conexión e intenta nuevamente.';
      }
    }

    return 'No se pudo completar la operación.';
  }
}

final session = Session();
