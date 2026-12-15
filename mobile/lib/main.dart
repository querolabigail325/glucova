
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'features/auth/data/session.dart';
import 'core/notifications/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await notificationService.initialize();
  } catch (error) {
    debugPrint('Error de notificaciones: $error');
  }

  session.restore();

  runApp(
    const ProviderScope(
      child: GlucovaApp(),
    ),
  );
}