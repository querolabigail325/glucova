import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../auth/data/session.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/notifications/reminder_sync_service.dart';

// Comunicación con el backend.
Future<dynamic> trackingRequest(
  String path, {
  String method = 'GET',
  Object? data,
}) async {
  final token = await session.storage.read(key: 'access_token');

  try {
    return (await session.api.request(
      '/tracking/$path',
      data: data,
      options: Options(
        method: method,
        headers: {'Authorization': 'Bearer $token'},
      ),
    )).data;
  } on DioException catch (e) {
    if (e.response?.statusCode == 401) {
      await session.logout();
    }

    rethrow;
  }
}

// Pantalla principal.
class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, this.reminders = false});

  final bool reminders;

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  List<Map<String, dynamic>> rows = [];

  bool loading = true;
  String? error;

  int days = 7;

  String get path => widget.reminders ? 'reminders' : 'glucose';

  @override
  void initState() {
    super.initState();
    load();
  }

  // Consultar registros.
  Future<void> load() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    final userId = session.user?['id'];

    try {
      final data = await trackingRequest(path) as List;

      final records = data
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      if (!mounted || session.user?['id'] != userId) {
        return;
      }

      setState(() {
        rows = records;
      });

      if (widget.reminders) {
        try {
          await reminderSyncService.synchronize(records);

          final hasActive = records.any((row) => row['enabled'] == true);

          if (hasActive && !await notificationService.hasPermission()) {
            showMessage(
              'Hay recordatorios habilitados, pero '
              'Android no tiene permiso para mostrar '
              'las notificaciones.',
            );
          }
        } catch (_) {
          showMessage(
            'Los horarios se guardaron, pero no se '
            'pudieron programar las notificaciones.',
          );
        }
      }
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

  // Mostrar mensajes.
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Mostrar errores.
  void report(Object e) {
    showMessage(Session.message(e));
  }

  // Registrar o editar un elemento.
  Future<void> edit([Map<String, dynamic>? row]) async {
    if (loading) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _TrackingDialog(reminders: widget.reminders, row: row),
    );

    if (result == null || !mounted) return;

    setState(() {
      loading = true;
    });

    try {
      await trackingRequest(
        row == null ? path : '$path/${row['id']}',
        method: row == null ? 'POST' : 'PATCH',
        data: result,
      );

      await load();

      if (error == null) {
        showMessage(
          row == null
              ? 'Registro guardado correctamente.'
              : 'Registro actualizado correctamente.',
        );
      }
    } catch (e) {
      report(e);
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // Eliminar un registro.
  Future<void> remove(Map<String, dynamic> row) async {
    if (loading) return;

    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar registro?'),
        content: Text(
          widget.reminders
              ? 'Se eliminará el medicamento y '
                    'su recordatorio programado.'
              : 'Se eliminará este registro de glucosa.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx, false);
            },
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx, true);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (yes != true || !mounted) return;

    setState(() {
      loading = true;
    });

    try {
      await trackingRequest('$path/${row['id']}', method: 'DELETE');

      await load();

      if (error == null) {
        showMessage('Registro eliminado correctamente.');
      }
    } catch (e) {
      report(e);
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // Activar o desactivar notificaciones.
  Future<void> toggleReminder(Map<String, dynamic> row, bool enabled) async {
    if (loading) return;

    setState(() {
      loading = true;
    });

    try {
      if (enabled) {
        if (!notificationService.supported) {
          showMessage(
            'Las notificaciones están disponibles '
            'en Android.',
          );
          return;
        }

        final granted = await notificationService.requestPermission();

        if (!mounted) return;

        if (!granted) {
          showMessage(
            'Debes permitir las notificaciones '
            'en Android.',
          );
          return;
        }
      }

      if (!mounted) return;

      await trackingRequest(
        'reminders/${row['id']}/status',
        method: 'PATCH',
        data: {'enabled': enabled},
      );

      await load();
    } catch (e) {
      report(e);
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // Tarjeta de medicamentos.
  Widget medicationCard(Map<String, dynamic> row) {
    final enabled = row['enabled'] == true;
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: colors.primaryContainer,
                child: Icon(
                  Icons.medication_outlined,
                  color: colors.onPrimaryContainer,
                ),
              ),
              title: Text(
                '${row['name']}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${formatReminder('${row['time']}')}\n'
                'Todos los días',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Editar',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: loading ? null : () => edit(row),
                  ),
                  IconButton(
                    tooltip: 'Eliminar',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: loading ? null : () => remove(row),
                  ),
                ],
              ),
            ),

            const Divider(),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                enabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                color: enabled ? colors.primary : colors.onSurfaceVariant,
              ),
              title: Text(
                enabled
                    ? 'Recordatorio habilitado'
                    : 'Recordatorio desactivado',
              ),
              subtitle: const Text('Notificación diaria'),
              value: enabled,
              onChanged: loading
                  ? null
                  : (value) {
                      toggleReminder(row, value);
                    },
            ),
          ],
        ),
      ),
    );
  }

  // Tarjeta de glucosa.
  Widget glucoseCard(Map<String, dynamic> row) {
    final date = DateTime.parse(row['recordedAt'] as String).toLocal();

    final notes = row['notes']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(top: 10),
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            Icons.water_drop_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(
          '${row['value']} mg/dL',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${date.toString().substring(0, 16)}'
          '${notes.isEmpty ? '' : '\n$notes'}',
        ),
        onTap: loading ? null : () => edit(row),
        trailing: IconButton(
          tooltip: 'Eliminar',
          icon: const Icon(Icons.delete_outline),
          onPressed: loading ? null : () => remove(row),
        ),
      ),
    );
  }

  // Resumen y gráfica de glucosa.
  Widget glucoseSummary(List<Map<String, dynamic>> visible) {
    final average =
        visible.fold<double>(
          0,
          (sum, row) => sum + (row['value'] as num).toDouble(),
        ) /
        visible.length;

    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(top: 16, bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Promedio histórico',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),

            const SizedBox(height: 8),

            Text(
              '${average.toStringAsFixed(1)} mg/dL',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: colors.primary,
              ),
            ),

            Text(
              '${visible.length} registros en '
              'los últimos $days días',
            ),

            const SizedBox(height: 20),

            SizedBox(
              height: 150,
              width: double.infinity,
              child: CustomPaint(
                painter: _Trend(
                  visible.reversed
                      .map((row) => (row['value'] as num).toDouble())
                      .toList(),
                  colors.primary,
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'La gráfica representa los valores '
              'registrados por el usuario.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  // Interfaz principal.
  @override
  Widget build(BuildContext context) {
    final visible = widget.reminders
        ? rows
        : rows.where((row) {
            final date = DateTime.parse(row['recordedAt'] as String);

            return date.isAfter(DateTime.now().subtract(Duration(days: days)));
          }).toList();

    final activeReminders = rows.where((row) => row['enabled'] == true).length;

    final colors = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.reminders ? 'Mis medicamentos' : 'Registros de glucosa',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Text(
            widget.reminders
                ? 'Organiza tus horarios y '
                      'recordatorios diarios.'
                : 'Consulta y administra tu '
                      'historial de glucosa.',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),

          const SizedBox(height: 16),

          // Resumen de medicamentos.
          if (widget.reminders) ...[
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 32,
                      color: colors.onPrimaryContainer,
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$activeReminders '
                            'recordatorios habilitados',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colors.onPrimaryContainer,
                            ),
                          ),

                          Text(
                            '${rows.length} medicamentos '
                            'registrados',
                            style: TextStyle(color: colors.onPrimaryContainer),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Las alertas pueden retrasarse según '
              'la configuración de Android.',
              style: TextStyle(fontSize: 12),
            ),

            const SizedBox(height: 12),
          ],

          // Botón para agregar.
          FilledButton.icon(
            onPressed: loading ? null : () => edit(),
            icon: const Icon(Icons.add),
            label: Text(
              widget.reminders ? 'Agregar medicamento' : 'Registrar glucosa',
            ),
          ),

          const SizedBox(height: 16),

          // Indicador de carga.
          if (loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),

          // Mensajes de error.
          if (error != null) ...[
            Card(
              color: colors.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(Icons.error_outline, color: colors.onErrorContainer),

                    const SizedBox(height: 8),

                    Text(
                      error!,
                      style: TextStyle(color: colors.onErrorContainer),
                    ),

                    TextButton(
                      onPressed: load,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Filtros de glucosa.
          if (!widget.reminders) ...[
            const Text(
              'Periodo del historial',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),

            const SizedBox(height: 10),

            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 días')),
                ButtonSegment(value: 30, label: Text('30 días')),
              ],
              selected: {days},
              onSelectionChanged: (value) {
                setState(() {
                  days = value.first;
                });
              },
            ),

            if (visible.isNotEmpty) glucoseSummary(visible),
          ],

          // Mensaje cuando no hay registros.
          if (!loading && error == null && visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 35),
              child: Column(
                children: [
                  Icon(
                    widget.reminders
                        ? Icons.medication_outlined
                        : Icons.water_drop_outlined,
                    size: 65,
                    color: colors.outline,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    widget.reminders
                        ? 'No tienes medicamentos '
                              'registrados'
                        : 'No hay registros de glucosa '
                              'en este periodo',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    widget.reminders
                        ? 'Agrega un medicamento para '
                              'organizar tus horarios.'
                        : 'Agrega un registro para '
                              'consultar tu historial.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

          // Listado de registros.
          for (final row in visible)
            if (widget.reminders) medicationCard(row) else glucoseCard(row),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// Gráfica de registros de glucosa.
class _Trend extends CustomPainter {
  _Trend(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final max = values.fold<double>(1, (a, b) => a > b ? a : b);

    final gridPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = 8 + (size.height - 16) * i / 4;

      canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), gridPaint);
    }

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final pointPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    Offset point(int i) {
      final x =
          8 +
          (size.width - 16) *
              (values.length == 1 ? 0.5 : i / (values.length - 1));

      final y = size.height - 8 - (size.height - 16) * values[i] / max;

      return Offset(x, y);
    }

    for (var i = 0; i < values.length; i++) {
      if (i > 0) {
        canvas.drawLine(point(i - 1), point(i), linePaint);
      }

      canvas.drawCircle(point(i), 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Trend oldDelegate) {
    return true;
  }
}

// Convertir formato de 24 horas a AM/PM.
String formatReminder(String value) {
  final parts = value.split(':');

  if (parts.length != 2) {
    return value;
  }

  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);

  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return value;
  }

  final formattedHour = hour % 12 == 0 ? 12 : hour % 12;

  final formattedMinute = minute.toString().padLeft(2, '0');

  final period = hour < 12 ? 'a. m.' : 'p. m.';

  return '$formattedHour:$formattedMinute $period';
}

// Formulario para agregar o editar.
class _TrackingDialog extends StatefulWidget {
  const _TrackingDialog({required this.reminders, this.row});

  final bool reminders;
  final Map<String, dynamic>? row;

  @override
  State<_TrackingDialog> createState() => _TrackingDialogState();
}

class _TrackingDialogState extends State<_TrackingDialog> {
  final form = GlobalKey<FormState>();

  late final TextEditingController first;
  late final TextEditingController notes;

  late DateTime date;
  late TimeOfDay time;

  @override
  void initState() {
    super.initState();

    final row = widget.row;

    first = TextEditingController(
      text: row?[widget.reminders ? 'name' : 'value']?.toString() ?? '',
    );

    notes = TextEditingController(text: row?['notes']?.toString() ?? '');

    date =
        DateTime.tryParse(row?['recordedAt']?.toString() ?? '')?.toLocal() ??
        DateTime.now();

    final parts = (row?['time']?.toString() ?? '08:00').split(':');

    time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  @override
  void dispose() {
    first.dispose();
    notes.dispose();
    super.dispose();
  }

  String get clock =>
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';

  // Selector de horario AM/PM.
  Future<TimeOfDay?> pickTime(TimeOfDay initial) {
    return showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) {
        return MediaQuery(
          data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
  }

  // Seleccionar fecha y hora.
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

    final selectedTime = await pickTime(TimeOfDay.fromDateTime(date));

    if (selectedTime != null && mounted) {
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
            content: Text(
              'Selecciona una fecha y hora '
              'que no sean futuras.',
            ),
          ),
        );
        return;
      }

      setState(() {
        date = selected;
      });
    }
  }

  // Guardar formulario.
  void save() {
    if (!form.currentState!.validate()) {
      return;
    }

    if (widget.reminders) {
      Navigator.pop(context, {'name': first.text.trim(), 'time': clock});
    } else {
      Navigator.pop(context, {
        'value': double.parse(first.text.trim()),
        'notes': notes.text.trim(),
        'recordedAt': date.toUtc().toIso8601String(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.row != null;

    return AlertDialog(
      title: Text(
        widget.reminders
            ? editing
                  ? 'Editar medicamento'
                  : 'Agregar medicamento'
            : editing
            ? 'Editar registro'
            : 'Registrar glucosa',
      ),

      content: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: first,
                decoration: InputDecoration(
                  labelText: widget.reminders
                      ? 'Nombre del medicamento'
                      : 'Glucosa (mg/dL)',
                  prefixIcon: Icon(
                    widget.reminders
                        ? Icons.medication_outlined
                        : Icons.water_drop_outlined,
                  ),
                  border: const OutlineInputBorder(),
                ),
                keyboardType: widget.reminders
                    ? TextInputType.text
                    : const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  final text = value?.trim() ?? '';

                  if (widget.reminders) {
                    if (text.isEmpty || text.length > 100) {
                      return 'Nombre inválido';
                    }

                    return null;
                  }

                  final number = double.tryParse(text);

                  if (number == null ||
                      !number.isFinite ||
                      number < 0 ||
                      number > 10000) {
                    return 'Valor inválido';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              // Formulario de medicamentos.
              if (widget.reminders) ...[
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.access_time),
                    title: const Text('Hora del recordatorio'),
                    subtitle: Text(formatReminder(clock)),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () async {
                      final selected = await pickTime(time);

                      if (selected != null && mounted) {
                        setState(() {
                          time = selected;
                        });
                      }
                    },
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Registra únicamente un horario '
                  'previamente indicado para ti. '
                  'Puedes habilitar la alerta después '
                  'de guardar.',
                  style: TextStyle(fontSize: 12),
                ),
              ],

              // Formulario de glucosa.
              if (!widget.reminders) ...[
                TextFormField(
                  controller: notes,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Observaciones',
                    prefixIcon: Icon(Icons.notes_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if ((value?.length ?? 0) > 500) {
                      return 'Máximo 500 caracteres';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: const Text('Fecha y hora'),
                    subtitle: Text(date.toString().substring(0, 16)),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: selectDate,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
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
