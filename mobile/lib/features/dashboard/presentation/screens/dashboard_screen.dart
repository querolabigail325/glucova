import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/data/session.dart';
import '../../../tracking/tracking_screen.dart';
import '../../../profile/data/health_profile_repository.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? healthProfile;
  Map<String, dynamic>? lastGlucose;

  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final profile = await healthProfileRepository.getProfile();

      if (!mounted) return;

      final rows = profile?['healthGoal'] == 'PREVENTION'
          ? <dynamic>[]
          : await trackingRequest('glucose') as List;

      if (!mounted) return;

      setState(() {
        healthProfile = profile;

        lastGlucose = rows.isEmpty
            ? null
            : Map<String, dynamic>.from(rows.first as Map);
      });
    } catch (e) {
      if (mounted) {
        setState(() => error = Session.message(e));
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  String get goal => healthProfile?['healthGoal']?.toString() ?? '';

  String get goalTitle {
    switch (goal) {
      case 'MONITORING':
        return 'Monitoreo';

      case 'CONTROL':
        return 'Control';

      case 'PREVENTION':
        return 'Prevención';

      default:
        return 'Personaliza tu salud';
    }
  }

  String get goalDescription {
    switch (goal) {
      case 'MONITORING':
        return 'Consulta la evolución de tus registros.';

      case 'CONTROL':
        return 'Organiza tus registros y cuidados diarios.';

      case 'PREVENTION':
        return 'Conoce más sobre tu salud y tus hábitos.';

      default:
        return 'Configura tu perfil según tus necesidades.';
    }
  }

  Widget option({
    required IconData icon,
    required String title,
    required String subtitle,
    required String route,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.go(route),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: colors.onPrimaryContainer, size: 28),
              ),

              const SizedBox(height: 12),

              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                subtitle,
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget glucoseOption() => option(
    icon: Icons.monitor_heart_outlined,
    title: 'Glucosa',
    subtitle: 'Registros e historial',
    route: '/records',
  );

  Widget medicationOption() => option(
    icon: Icons.medication_outlined,
    title: 'Medicamentos',
    subtitle: 'Mis horarios',
    route: '/medications',
  );

  Widget productsOption() => option(
    icon: Icons.qr_code_scanner,
    title: 'Productos',
    subtitle: 'Consulta de alimentos',
    route: '/products',
  );

  Widget nutritionOption() => option(
    icon: Icons.restaurant_menu,
    title: 'Nutrición',
    subtitle: 'Alimentación y aprendizaje',
    route: '/nutrition',
  );
  Widget profileOption() => option(
    icon: Icons.health_and_safety_outlined,
    title: 'Perfil de salud',
    subtitle: 'Mis preferencias',
    route: '/health-profile',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final name = session.userName;

        return RefreshIndicator(
          onRefresh: loadDashboard,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Icon(Icons.favorite_outline, color: colors.primary, size: 30),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      'GLUCOVA',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                  ),

                  GestureDetector(
                    onTap: () => context.go('/profile'),
                    child: CircleAvatar(
                      backgroundColor: colors.primaryContainer,
                      child: Text(name.characters.first.toUpperCase()),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              Text(
                'Hola, $name',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const Text('Tu espacio de bienestar y salud.'),

              const SizedBox(height: 24),

              if (loading) const LinearProgressIndicator(),

              if (error != null) ...[
                Text(error!),
                TextButton(
                  onPressed: loadDashboard,
                  child: const Text('Reintentar'),
                ),
              ],

              if (!loading && error == null)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        goal == 'PREVENTION'
                            ? Icons.shield_outlined
                            : Icons.monitor_heart_outlined,
                        size: 40,
                        color: colors.onPrimary,
                      ),

                      const SizedBox(height: 16),

                      Text(
                        'Mi objetivo de salud',
                        style: TextStyle(color: colors.onPrimary),
                      ),

                      Text(
                        goalTitle,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        goalDescription,
                        style: TextStyle(color: colors.onPrimary),
                      ),

                      const SizedBox(height: 12),

                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.onPrimary,
                          side: BorderSide(color: colors.onPrimary),
                        ),
                        onPressed: () => context.go('/health-profile'),
                        child: Text(
                          healthProfile == null
                              ? 'Configurar perfil'
                              : 'Editar objetivo',
                        ),
                      ),
                    ],
                  ),
                ),

              if (!loading && error == null && goal != 'PREVENTION') ...[
                const SizedBox(height: 16),

                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Icon(
                      Icons.water_drop_outlined,
                      color: colors.primary,
                      size: 32,
                    ),
                    title: const Text('Último registro de glucosa'),
                    subtitle: Text(
                      lastGlucose == null
                          ? 'Sin registros'
                          : '${lastGlucose!["value"]} mg/dL',
                      style: theme.textTheme.titleLarge,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/records'),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              Text(
                'Mis herramientas',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                mainAxisExtent: 185,
                children: [
                  if (goal == 'PREVENTION') ...[
                    productsOption(),
                    nutritionOption(),
                    profileOption(),
                    glucoseOption(),
                    medicationOption(),
                  ] else if (goal == 'CONTROL') ...[
                    medicationOption(),
                    glucoseOption(),
                    productsOption(),
                    nutritionOption(),
                    profileOption(),
                  ] else ...[
                    glucoseOption(),
                    medicationOption(),
                    productsOption(),
                    nutritionOption(),
                    profileOption(),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
