import 'package:flutter/material.dart';

import 'config/router/app_router.dart';
import 'config/theme/app_theme.dart';

class GlucovaApp extends StatelessWidget {
  const GlucovaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'GLUCOVA',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.system,
    routerConfig: appRouter,
  );
}
