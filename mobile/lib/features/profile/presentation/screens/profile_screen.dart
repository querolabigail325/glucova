import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/data/session.dart';
import '../../../tracking/tracking_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> editName() async {
    String draft = session.userName;

    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar nombre'),

        content: TextFormField(
          initialValue: draft,
          maxLength: 100,
          onChanged: (value) => draft = value,
          decoration: const InputDecoration(labelText: 'Nombre completo'),
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),

          FilledButton(
            onPressed: () => Navigator.pop(ctx, draft.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (name == null || !mounted) return;

    if (name.length < 2 || name.length > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Introduce un nombre válido.')),
      );
      return;
    }

    try {
      final data = await trackingRequest(
        'profile',
        method: 'PATCH',
        data: {'name': name},
      );

      if (!mounted) return;

      session.updateUser(Map<String, dynamic>.from(data as Map));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nombre actualizado correctamente')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(Session.message(e))));
      }
    }
  }

  void aboutApp() {
    showAboutDialog(
      context: context,
      applicationName: 'GLUCOVA',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(Icons.favorite_outline, size: 40),
      children: const [
        Text(
          'Aplicación de seguimiento, organización '
          'y educación sobre diabetes.',
        ),
        SizedBox(height: 12),
        Text(
          'Proyecto académico en desarrollo. '
          'Utiliza datos ficticios durante las pruebas. '
          'No realiza diagnósticos ni indica tratamientos.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Mi perfil', style: theme.textTheme.headlineSmall),

          const SizedBox(height: 24),

          CircleAvatar(
            radius: 45,
            backgroundColor: colors.primaryContainer,
            child: Text(
              session.userName.characters.first.toUpperCase(),
              style: TextStyle(
                fontSize: 36,
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            session.userName,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),

          Text(
            session.user?['email']?.toString() ?? '',
            textAlign: TextAlign.center,
          ),

          TextButton.icon(
            onPressed: editName,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar nombre'),
          ),

          const SizedBox(height: 24),

          Card(
            child: ListTile(
              leading: const Icon(Icons.health_and_safety_outlined),
              title: const Text('Mi perfil de salud'),
              subtitle: const Text('Condición de salud y objetivos personales'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/health-profile'),
            ),
          ),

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
              title: Text('Cuenta'),
              subtitle: Text('Información de la sesión'),
            ),
          ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Acerca de GLUCOVA'),
              subtitle: const Text('Información y versión'),
              trailing: const Icon(Icons.chevron_right),
              onTap: aboutApp,
            ),
          ),

          const SizedBox(height: 24),

          OutlinedButton.icon(
            onPressed: () async {
              try {
                await session.logout();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No se pudo cerrar sesión.')),
                  );
                }
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}
