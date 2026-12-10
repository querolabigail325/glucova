import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'GLUCOVA',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const Icon(Icons.favorite_outline),
        ],
      ),
      const SizedBox(height: 24),
      Text(
        'Hola, bienvenida/o',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const Text('Tu espacio de seguimiento personal'),
      const SizedBox(height: 20),
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumen de salud',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            const Text('Sin registros disponibles'),
            const SizedBox(height: 8),
            const Text('El módulo de registros aún está en desarrollo.'),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Text('Explora GLUCOVA', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Card(
        child: ListTile(
          leading: const Icon(Icons.monitor_heart_outlined),
          title: const Text('Registros de glucosa'),
          subtitle: const Text('Módulo en desarrollo'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/records'),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.qr_code_scanner),
          title: const Text('Consulta de productos'),
          subtitle: const Text('Módulo en desarrollo'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/products'),
        ),
      ),
      const Card(
        child: ListTile(
          leading: Icon(Icons.medication_outlined),
          title: Text('Medicamentos y recordatorios'),
          subtitle: Text('Próximamente'),
        ),
      ),
      const SizedBox(height: 16),
      const Text('Demostración educativa. No sustituye la atención médica.'),
    ],
  );
}
