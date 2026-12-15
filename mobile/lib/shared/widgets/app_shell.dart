import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const paths = [
    '/dashboard',
    '/records',
    '/medications',
    '/nutrition',
    '/profile',
  ];

  @override
  Widget build(BuildContext context) {
    final index = paths.indexOf(location);

    return Scaffold(
      body: SafeArea(child: child),

      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 0 : index,

        onDestinationSelected: (index) {
          context.go(paths[index]);
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Inicio',
          ),

          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            label: 'Glucosa',
          ),

          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            label: 'Medicinas',
          ),

          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            label: 'Nutrición',
          ),

          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Theme.of(context).colorScheme.primary),

            const SizedBox(height: 16),

            Text(title, style: Theme.of(context).textTheme.headlineSmall),

            const Text('Módulo en desarrollo.', textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
