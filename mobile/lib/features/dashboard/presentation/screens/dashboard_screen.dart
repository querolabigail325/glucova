import 'package:flutter/material.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GLUCOVA')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.favorite_rounded,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),

              Text(
                'Bienvenido a GLUCOVA',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),

              const SizedBox(height: 8),

              const Text(
                'Tu salud, un día a la vez.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              const TextField(
                decoration: InputDecoration(
                  labelText: 'Nombre',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),

              const SizedBox(height: 16),

              ElevatedButton(onPressed: () {}, child: const Text('Continuar')),

              const SizedBox(height: 24),

              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: ListTile(
                    leading: Icon(Icons.check_circle_outline),
                    title: Text('GLUCOVA'),
                    subtitle: Text('Configuración inicial del tema'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
