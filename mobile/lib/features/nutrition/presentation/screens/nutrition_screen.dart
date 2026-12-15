import 'package:flutter/material.dart';

import '../../../auth/data/session.dart';
import '../../data/nutrition_repository.dart';

const mealTypes = {
  'BREAKFAST': 'Desayuno',
  'LUNCH': 'Comida',
  'DINNER': 'Cena',
  'SNACK': 'Colación',
};

IconData mealIcon(String type) {
  switch (type) {
    case 'BREAKFAST':
      return Icons.free_breakfast_outlined;

    case 'LUNCH':
      return Icons.restaurant_outlined;

    case 'DINNER':
      return Icons.nightlight_outlined;

    case 'SNACK':
      return Icons.apple_outlined;

    default:
      return Icons.restaurant_menu;
  }
}

String formatMealDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;

  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour < 12 ? 'a. m.' : 'p. m.';

  return '$day/$month/${date.year} - $hour:$minute $period';
}

class NutritionScreen extends StatelessWidget {
  const NutritionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.restaurant_menu,
                    color: colors.onPrimaryContainer,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Alimentación y nutrición',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),

                      const Text('Alimentación, bienestar y aprendizaje.'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.restaurant_outlined),
                text: 'Mi alimentación',
              ),
              Tab(icon: Icon(Icons.menu_book_outlined), text: 'Ideas'),
              Tab(icon: Icon(Icons.school_outlined), text: 'Aprende'),
            ],
          ),

          const Expanded(
            child: TabBarView(
              children: [
                MealHistoryScreen(),
                MealIdeasScreen(),
                NutritionEducationScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// REGISTRO E HISTORIAL DE ALIMENTACIÓN
// ==========================================

class MealHistoryScreen extends StatefulWidget {
  const MealHistoryScreen({super.key});

  @override
  State<MealHistoryScreen> createState() => _MealHistoryScreenState();
}

class _MealHistoryScreenState extends State<MealHistoryScreen> {
  List<Map<String, dynamic>> meals = [];

  bool loading = true;
  String? error;

  String filter = 'ALL';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final records = await nutritionRepository.getMeals();

      if (!mounted) return;

      setState(() {
        meals = records;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = Session.message(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> edit([Map<String, dynamic>? meal]) async {
    if (loading) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => MealDialog(meal: meal),
    );

    if (result == null || !mounted) return;

    setState(() {
      loading = true;
    });

    try {
      if (meal == null) {
        await nutritionRepository.addMeal(result);
      } else {
        await nutritionRepository.updateMeal(meal['id'].toString(), result);
      }

      await load();

      if (error == null) {
        showMessage(
          meal == null
              ? 'Comida registrada correctamente.'
              : 'Registro actualizado correctamente.',
        );
      }
    } catch (e) {
      showMessage(Session.message(e));
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  Future<void> remove(Map<String, dynamic> meal) async {
    if (loading) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar registro'),
        content: const Text('¿Deseas eliminar esta comida del historial?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() {
      loading = true;
    });

    try {
      await nutritionRepository.deleteMeal(meal['id'].toString());

      await load();

      if (error == null) {
        showMessage('Registro eliminado.');
      }
    } catch (e) {
      showMessage(Session.message(e));
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get visibleMeals {
    if (filter == 'ALL') {
      return meals;
    }

    if (filter == 'TODAY') {
      final now = DateTime.now();

      return meals.where((meal) {
        final date = DateTime.parse(meal['recordedAt'].toString()).toLocal();

        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      }).toList();
    }

    return meals.where((meal) {
      return meal['mealType'] == filter;
    }).toList();
  }

  Widget mealCard(Map<String, dynamic> meal) {
    final colors = Theme.of(context).colorScheme;
    final type = meal['mealType'].toString();

    final date = DateTime.parse(meal['recordedAt'].toString()).toLocal();

    final notes = meal['notes']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(mealIcon(type), color: colors.onPrimaryContainer),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mealTypes[type] ?? 'Comida',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      Text(
                        formatMealDate(date),
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  tooltip: 'Editar',
                  onPressed: loading ? null : () => edit(meal),
                  icon: const Icon(Icons.edit_outlined),
                ),

                IconButton(
                  tooltip: 'Eliminar',
                  onPressed: loading ? null : () => remove(meal),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Text(
              meal['foods'].toString(),
              style: const TextStyle(fontSize: 15),
            ),

            if (notes.isNotEmpty) ...[
              const Divider(),

              Text(
                'Observaciones: $notes',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final visible = visibleMeals;

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.restaurant_outlined,
                  color: colors.onPrimary,
                  size: 40,
                ),

                const SizedBox(height: 12),

                Text(
                  'Mi alimentación',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: colors.onPrimary,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Consulta tus comidas cuando lo necesites. '
                  'El registro es completamente opcional.',
                  style: TextStyle(color: colors.onPrimary),
                ),

                const SizedBox(height: 16),

                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.onPrimary,
                    foregroundColor: colors.primary,
                  ),
                  onPressed: loading ? null : () => edit(),
                  icon: const Icon(Icons.add),
                  label: const Text('Registrar comida'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Text(
            'Historial de alimentación',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            initialValue: filter,
            decoration: const InputDecoration(
              labelText: 'Filtrar registros',
              prefixIcon: Icon(Icons.filter_list),
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(
                value: 'ALL',
                child: Text('Todos los registros'),
              ),

              const DropdownMenuItem(value: 'TODAY', child: Text('Hoy')),

              for (final type in mealTypes.entries)
                DropdownMenuItem(value: type.key, child: Text(type.value)),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  filter = value;
                });
              }
            },
          ),

          const SizedBox(height: 16),

          if (loading) const Center(child: CircularProgressIndicator()),

          if (error != null) ...[
            Text(error!),

            TextButton(onPressed: load, child: const Text('Reintentar')),
          ],

          if (!loading && error == null && visible.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Column(
                children: [
                  Icon(Icons.restaurant_menu, size: 60),

                  SizedBox(height: 12),

                  Text(
                    'No hay comidas registradas.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

          for (final meal in visible) mealCard(meal),
        ],
      ),
    );
  }
}

// ==========================================
// FORMULARIO DE ALIMENTACIÓN
// ==========================================

class MealDialog extends StatefulWidget {
  const MealDialog({super.key, this.meal});

  final Map<String, dynamic>? meal;

  @override
  State<MealDialog> createState() => _MealDialogState();
}

class _MealDialogState extends State<MealDialog> {
  final form = GlobalKey<FormState>();

  late TextEditingController foods;
  late TextEditingController notes;

  late String mealType;
  late DateTime date;

  @override
  void initState() {
    super.initState();

    final meal = widget.meal;

    foods = TextEditingController(text: meal?['foods']?.toString() ?? '');

    notes = TextEditingController(text: meal?['notes']?.toString() ?? '');

    mealType = meal?['mealType']?.toString() ?? 'BREAKFAST';

    date =
        DateTime.tryParse(meal?['recordedAt']?.toString() ?? '')?.toLocal() ??
        DateTime.now();
  }

  @override
  void dispose() {
    foods.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> selectDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null || !mounted) {
      return;
    }

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(date),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );

    if (selectedTime == null || !mounted) {
      return;
    }

    final selected = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    if (selected.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona una fecha y hora que no sean futuras.'),
        ),
      );

      return;
    }

    setState(() {
      date = selected;
    });
  }

  void save() {
    if (!form.currentState!.validate()) {
      return;
    }

    Navigator.pop(context, {
      'mealType': mealType,
      'foods': foods.text.trim(),
      'notes': notes.text.trim(),
      'recordedAt': date.toUtc().toIso8601String(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.meal == null ? 'Registrar comida' : 'Editar comida'),

      content: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: mealType,
                decoration: const InputDecoration(
                  labelText: 'Tipo de comida',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final type in mealTypes.entries)
                    DropdownMenuItem(value: type.key, child: Text(type.value)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      mealType = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: foods,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Alimentos',
                  hintText: 'Describe tu comida',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';

                  if (text.isEmpty) {
                    return 'Escribe los alimentos.';
                  }

                  if (text.length > 1000) {
                    return 'Máximo 1000 caracteres.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: notes,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Observaciones opcionales',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if ((value?.length ?? 0) > 500) {
                    return 'Máximo 500 caracteres.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month_outlined),
                title: const Text('Fecha y hora'),
                subtitle: Text(formatMealDate(date)),
                trailing: const Icon(Icons.edit_outlined),
                onTap: selectDate,
              ),
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),

        FilledButton.icon(
          onPressed: save,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Guardar'),
        ),
      ],
    );
  }
}

// ==========================================
// IDEAS DE ALIMENTACIÓN
// ==========================================

class MealIdeasScreen extends StatelessWidget {
  const MealIdeasScreen({super.key});

  Widget ideaCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<String> ideas,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(icon, color: colors.onPrimaryContainer),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            for (final idea in ideas)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.restaurant_outlined, color: colors.primary),
                title: Text(idea),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Ideas de comidas variadas',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 10),

        const Text(
          'Explora diferentes combinaciones de alimentos. '
          'Puedes adaptarlas a tus gustos, necesidades '
          'y disponibilidad.',
        ),

        const SizedBox(height: 20),

        ideaCard(
          context,
          title: 'Desayunos',
          icon: Icons.free_breakfast_outlined,
          ideas: const [
            'Avena con leche, fruta y nueces.',
            'Huevos con tortillas, frijoles y verduras.',
            'Yogur con fruta, cereal y semillas.',
            'Quesadillas acompañadas de fruta.',
          ],
        ),

        ideaCard(
          context,
          title: 'Comidas',
          icon: Icons.restaurant_outlined,
          ideas: const [
            'Pollo con arroz y verduras.',
            'Tacos de pescado con aguacate y ensalada.',
            'Lentejas con arroz y verduras.',
            'Pasta con pollo, tomate y queso.',
          ],
        ),

        ideaCard(
          context,
          title: 'Cenas',
          icon: Icons.nightlight_outlined,
          ideas: const [
            'Sándwich de queso con verduras y fruta.',
            'Tostadas de frijoles con aguacate.',
            'Sopa de verduras con pan y queso.',
            'Tortillas con huevo y verduras.',
          ],
        ),

        ideaCard(
          context,
          title: 'Colaciones',
          icon: Icons.apple_outlined,
          ideas: const [
            'Fruta con yogur.',
            'Pan con queso.',
            'Nueces y fruta.',
            'Galletas con leche.',
          ],
        ),

        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Estas ideas son ejemplos educativos, '
              'no un plan alimenticio personalizado. '
              'Las personas con diabetes pueden consultar '
              'a su equipo de salud sobre sus necesidades.',
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// EDUCACIÓN NUTRICIONAL
// ==========================================

class NutritionEducationScreen extends StatelessWidget {
  const NutritionEducationScreen({super.key});

  Widget topic({
    required String title,
    required IconData icon,
    required String description,
    required String examples,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Text(description),

          const SizedBox(height: 12),

          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              examples,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Aprende sobre nutrición',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        const Text(
          'Conoce los nutrientes y su importancia '
          'para el funcionamiento del organismo.',
        ),

        const SizedBox(height: 20),

        topic(
          title: 'Carbohidratos',
          icon: Icons.grain,
          description:
              'Son una fuente importante de energía. '
              'El organismo transforma muchos de ellos '
              'en glucosa. En la diabetes, comprender '
              'su relación con la glucosa puede ayudar '
              'a conversar con el equipo de salud.',
          examples:
              'Ejemplos: tortillas, arroz, avena, '
              'frutas, pan y legumbres.',
        ),

        topic(
          title: 'Proteínas',
          icon: Icons.egg_outlined,
          description:
              'Participan en el crecimiento, la reparación '
              'de tejidos y diferentes funciones '
              'del organismo.',
          examples:
              'Ejemplos: huevo, pescado, pollo, '
              'frijoles, lentejas y productos lácteos.',
        ),

        topic(
          title: 'Fibra',
          icon: Icons.eco_outlined,
          description:
              'Contribuye al funcionamiento digestivo. '
              'Algunos tipos de fibra también pueden '
              'influir en la absorción de glucosa.',
          examples:
              'Ejemplos: frutas, verduras, avena, '
              'frijoles y cereales integrales.',
        ),

        topic(
          title: 'Grasas',
          icon: Icons.water_drop_outlined,
          description:
              'Aportan energía, forman parte de las '
              'células y ayudan a absorber determinadas '
              'vitaminas.',
          examples:
              'Ejemplos: aguacate, aceite de oliva, '
              'nueces, semillas y pescado.',
        ),

        topic(
          title: 'Hidratación',
          icon: Icons.local_drink_outlined,
          description:
              'El agua participa en la regulación de '
              'la temperatura, el transporte de nutrientes '
              'y otras funciones del organismo.',
          examples:
              'Las necesidades de hidratación varían '
              'según la persona y sus actividades.',
        ),

        topic(
          title: 'Vitaminas y minerales',
          icon: Icons.spa_outlined,
          description:
              'Son nutrientes necesarios para funciones '
              'como el crecimiento, la salud ósea y '
              'el funcionamiento del sistema inmunitario.',
          examples:
              'Se encuentran en alimentos variados, '
              'como frutas, verduras, lácteos y legumbres.',
        ),

        topic(
          title: 'Etiquetas nutricionales',
          icon: Icons.fact_check_outlined,
          description:
              'Las etiquetas permiten conocer los '
              'ingredientes y nutrientes de un producto. '
              'Son una herramienta informativa para '
              'comprender su composición.',
          examples:
              'Consulta ingredientes, carbohidratos, '
              'proteínas, fibra, grasas y sodio.',
        ),

        topic(
          title: 'Alimentación y diabetes',
          icon: Icons.monitor_heart_outlined,
          description:
              'La alimentación forma parte del cuidado '
              'de la salud. Las necesidades pueden variar '
              'según el tipo de diabetes, el tratamiento '
              'y las características de cada persona.',
          examples:
              'GLUCOVA proporciona información educativa '
              'y no modifica tratamientos ni prescribe dietas.',
        ),
      ],
    );
  }
}
