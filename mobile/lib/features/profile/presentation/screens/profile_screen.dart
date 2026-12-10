import 'package:flutter/material.dart';

import '../../../auth/data/session.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text('Mi perfil', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 24),
      const CircleAvatar(
        radius: 38,
        child: Icon(Icons.person_outline, size: 40),
      ),
      const SizedBox(height: 12),
      Text(session.user?['name'] as String? ?? '', textAlign: TextAlign.center),
      Text(
        session.user?['email'] as String? ?? '',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 24),
      const Card(
        child: ListTile(
          leading: Icon(Icons.palette_outlined),
          title: Text('Apariencia'),
          subtitle: Text('Tema del sistema'),
        ),
      ),
      const Card(
        child: ListTile(
          leading: Icon(Icons.lock_outline),
          title: Text('Privacidad'),
          subtitle: Text('Sesión de prueba'),
        ),
      ),
      const SizedBox(height: 24),
      OutlinedButton(
        onPressed: () async {
          try {
            await session.logout();
          } catch (_) {
            if (context.mounted)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No se pudo cerrar sesión.')),
              );
          }
        },
        child: const Text('Cerrar sesión'),
      ),
    ],
  );
}
