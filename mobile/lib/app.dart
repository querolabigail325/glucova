import 'package:flutter/material.dart';

import 'config/theme/app_theme.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';

class GlucovaApp extends StatelessWidget {
  const GlucovaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GLUCOVA',
      debugShowCheckedModeBanner: false,

      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,

      home: const DashboardScreen(),
    );
  }
}
