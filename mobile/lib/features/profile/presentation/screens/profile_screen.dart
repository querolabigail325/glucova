import '../../../tracking/tracking_screen.dart';

import 'package:flutter/material.dart';

import '../../../auth/data/session.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> editName() async {
    final controller = TextEditingController(
      text: session.user?['name'] as String? ?? '',
    );
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar nombre'),
        content: TextField(controller: controller, maxLength: 100),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !mounted) return;
    try {
      final data = await trackingRequest(
        'profile',
        method: 'PATCH',
        data: {'name': name},
      );
      if (mounted)
        setState(() => session.user = Map<String, dynamic>.from(data as Map));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(Session.message(e))));
    }
  }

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
      TextButton(onPressed: editName, child: const Text('Editar nombre')),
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
