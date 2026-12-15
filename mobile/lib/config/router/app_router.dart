import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/session.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/recovery_screen.dart';

import '../../features/dashboard/presentation/screens/dashboard_screen.dart';

import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/health_profile_screen.dart';

import '../../features/products/products_screen.dart';
import '../../features/tracking/tracking_screen.dart';

import '../../features/nutrition/presentation/screens/nutrition_screen.dart';

import '../../shared/widgets/app_shell.dart';

final appRouter = GoRouter(
  refreshListenable: session,

  redirect: (context, state) {
    final path = state.uri.path;

    if (!session.ready || session.startupError != null) {
      return path == '/loading' ? null : '/loading';
    }

    final public = ['/', '/login', '/register', '/recovery'].contains(path);

    if (!session.signedIn && !public) {
      return '/';
    }

    if (session.signedIn && session.needsHealthSetup) {
      return path == '/health-profile' ? null : '/health-profile';
    }

    if (session.signedIn && (public || path == '/loading')) {
      return '/dashboard';
    }

    return null;
  },

  routes: [
    GoRoute(
      path: '/loading',
      builder: (context, state) => const SessionLoading(),
    ),

    GoRoute(path: '/', builder: (context, state) => const WelcomeScreen()),

    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),

    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),

    GoRoute(
      path: '/recovery',
      builder: (context, state) => const RecoveryScreen(),
    ),

    GoRoute(
      path: '/health-profile',
      builder: (context, state) => const HealthProfileScreen(),
    ),

    ShellRoute(
      builder: (context, state, child) =>
          AppShell(location: state.uri.path, child: child),

      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),

        GoRoute(
          path: '/records',
          builder: (context, state) => const TrackingScreen(),
        ),

        GoRoute(
          path: '/medications',
          builder: (context, state) => const TrackingScreen(reminders: true),
        ),

        GoRoute(
          path: '/products',
          builder: (context, state) => const ProductsScreen(),
        ),

        GoRoute(
          path: '/nutrition',
          builder: (context, state) => const NutritionScreen(),
        ),

        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
  ],
);

class SessionLoading extends StatelessWidget {
  const SessionLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => Scaffold(
        body: Center(
          child: session.startupError == null
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(session.startupError!),

                    TextButton(
                      onPressed: session.restore,
                      child: const Text('Reintentar'),
                    ),

                    TextButton(
                      onPressed: () async {
                        try {
                          await session.logout();
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('No se pudo borrar la sesión.'),
                              ),
                            );
                          }
                        }
                      },
                      child: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
