import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/health_profile_repository.dart';
import '../../../auth/data/session.dart';

class HealthProfileScreen extends StatefulWidget {
  const HealthProfileScreen({super.key});

  @override
  State<HealthProfileScreen> createState() => _HealthProfileScreenState();
}

class _HealthProfileScreenState extends State<HealthProfileScreen> {
  String? diabetesStatus;
  String? healthGoal;

  String familyHistory = 'unknown';

  bool loading = true;
  bool saving = false;

  String? error;

  final statuses = {
    'TYPE_1': 'Diabetes tipo 1',
    'TYPE_2': 'Diabetes tipo 2',
    'GESTATIONAL': 'Diabetes gestacional',
    'PREDIABETES': 'Prediabetes',
    'NO_DIAGNOSIS': 'Sin diagnóstico de diabetes',
    'UNKNOWN': 'No sé / Prefiero no responder',
  };

  final goals = {
    'MONITORING': 'Monitoreo',
    'CONTROL': 'Control',
    'PREVENTION': 'Prevención',
  };

  final descriptions = {
    'MONITORING': 'Consultar mis registros de salud.',
    'CONTROL': 'Organizar mis cuidados cotidianos.',
    'PREVENTION': 'Aprender sobre salud y hábitos saludables.',
  };

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  void finishSetup() {
    session.finishHealthSetup();
    context.go('/dashboard');
  }

  Future<void> loadProfile() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final profile = await healthProfileRepository.getProfile();

      if (!mounted) return;

      if (profile != null) {
        setState(() {
          diabetesStatus = profile['diabetesStatus'] as String?;

          healthGoal = profile['healthGoal'] as String?;

          familyHistory = profile['familyHistory'] == true
              ? 'yes'
              : profile['familyHistory'] == false
              ? 'no'
              : 'unknown';
        });
      }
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

  Future<void> saveProfile() async {
    if (diabetesStatus == null || healthGoal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona tu condición y objetivo.')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      await healthProfileRepository.saveProfile(
        diabetesStatus: diabetesStatus!,
        healthGoal: healthGoal!,
        familyHistory: familyHistory == 'unknown'
            ? null
            : familyHistory == 'yes',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil guardado correctamente')),
      );

      finishSetup();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(Session.message(e))));
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !saving && !session.needsHealthSetup,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Perfil de salud'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: saving ? null : finishSetup,
          ),
        ),

        body: loading
            ? const Center(child: CircularProgressIndicator())
            : error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error!),

                    TextButton(
                      onPressed: loadProfile,
                      child: const Text('Reintentar'),
                    ),

                    TextButton(
                      onPressed: finishSetup,
                      child: const Text('Continuar'),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.health_and_safety_outlined,
                          size: 65,
                          color: colors.onPrimaryContainer,
                        ),

                        const SizedBox(height: 16),

                        Text(
                          'Conozcamos un poco sobre ti',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'Personaliza GLUCOVA de acuerdo '
                          'con tus necesidades.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  sectionTitle('¿Cuál es tu condición de salud?'),

                  const Text(
                    'Selecciona tu diagnóstico conocido '
                    'o elige no responder.',
                  ),

                  for (final item in statuses.entries)
                    Card(
                      child: ListTile(
                        enabled: !saving,
                        selected: diabetesStatus == item.key,
                        title: Text(item.value),
                        leading: Icon(
                          diabetesStatus == item.key
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                        ),
                        onTap: () => setState(() => diabetesStatus = item.key),
                      ),
                    ),

                  sectionTitle('¿Cuál es tu objetivo principal?'),

                  for (final item in goals.entries)
                    Card(
                      child: ListTile(
                        enabled: !saving,
                        selected: healthGoal == item.key,
                        title: Text(item.value),
                        subtitle: Text(descriptions[item.key] ?? ''),
                        leading: Icon(
                          item.key == 'MONITORING'
                              ? Icons.monitor_heart_outlined
                              : item.key == 'CONTROL'
                              ? Icons.assignment_outlined
                              : Icons.shield_outlined,
                        ),
                        trailing: Icon(
                          healthGoal == item.key
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                        ),
                        onTap: () => setState(() => healthGoal = item.key),
                      ),
                    ),

                  sectionTitle(
                    '¿Tienes antecedentes familiares '
                    'de diabetes?',
                  ),

                  DropdownButtonFormField<String>(
                    initialValue: familyHistory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'yes', child: Text('Sí')),
                      DropdownMenuItem(value: 'no', child: Text('No')),
                      DropdownMenuItem(
                        value: 'unknown',
                        child: Text('No sé / Prefiero no responder'),
                      ),
                    ],
                    onChanged: saving
                        ? null
                        : (value) {
                            setState(() {
                              familyHistory = value ?? 'unknown';
                            });
                          },
                  ),

                  const SizedBox(height: 24),

                  FilledButton.icon(
                    onPressed: saving ? null : saveProfile,
                    icon: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(saving ? 'Guardando...' : 'Guardar perfil'),
                  ),

                  TextButton(
                    onPressed: saving ? null : finishSetup,
                    child: const Text('Continuar sin configurar'),
                  ),
                ],
              ),
      ),
    );
  }
}
