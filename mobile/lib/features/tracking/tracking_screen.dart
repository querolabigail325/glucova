import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../auth/data/session.dart';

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
    if (e.response?.statusCode == 401) await session.logout();
    rethrow;
  }
}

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

  Future<void> load() async {
    if (!mounted) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await trackingRequest(path) as List;
      if (mounted)
        setState(() {
          rows = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        });
    } catch (e) {
      if (mounted) setState(() => error = Session.message(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> edit([Map<String, dynamic>? row]) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _TrackingDialog(reminders: widget.reminders, row: row),
    );
    if (result == null || !mounted) return;
    try {
      await trackingRequest(
        row == null ? path : '$path/${row['id']}',
        method: row == null ? 'POST' : 'PATCH',
        data: result,
      );
      await load();
    } catch (e) {
      report(e);
    }
  }

  void report(Object e) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(Session.message(e))));
  }

  Future<void> remove(Map<String, dynamic> row) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar registro?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await trackingRequest('$path/${row['id']}', method: 'DELETE');
      await load();
    } catch (e) {
      report(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.reminders
        ? rows
        : rows
              .where(
                (r) =>
                    DateTime.parse(r['recordedAt'] as String)
                        .isAfter(DateTime.now().subtract(Duration(days: days))),
              )
              .toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          widget.reminders
              ? 'Recordatorios de medicamentos'
              : 'Registros de glucosa',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const Text('Demostración: utiliza únicamente datos ficticios.'),
        if (widget.reminders)
          const Text(
            'Horarios guardados; todavía no se envían notificaciones.',
          ),
        FilledButton.icon(
          onPressed: loading ? null : () => edit(),
          icon: const Icon(Icons.add),
          label: const Text('Agregar'),
        ),
        if (loading) const Center(child: CircularProgressIndicator()),
        if (error != null) ...[
          Text(error!),
          TextButton(onPressed: load, child: const Text('Reintentar')),
        ],
        if (!widget.reminders) ...[
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('7 días')),
              ButtonSegment(value: 30, label: Text('30 días')),
            ],
            selected: {days},
            onSelectionChanged: (v) => setState(() => days = v.first),
          ),
          if (visible.isNotEmpty) ...[
            Text(
              'Promedio histórico: ${(visible.fold<double>(0, (a, r) => a + (r['value'] as num).toDouble()) / visible.length).toStringAsFixed(1)} mg/dL',
            ),
            SizedBox(
              height: 150,
              child: CustomPaint(
                painter: _Trend(
                  visible.reversed
                      .map((r) => (r['value'] as num).toDouble())
                      .toList(),
                  Theme.of(context).colorScheme.primary,
                ),
                size: Size.infinite,
              ),
            ),
          ],
        ],
        if (!loading && error == null && visible.isEmpty)
          const Text('Sin registros'),
        for (final row in visible)
          Card(
            child: ListTile(
              title: Text(
                widget.reminders ? '${row['name']}' : '${row['value']} mg/dL',
              ),
              subtitle: Text(
                widget.reminders
                    ? formatReminder('${row['time']}')
                    : '${DateTime.parse(row['recordedAt'] as String).toLocal().toString().substring(0, 16)}\n${row['notes']}',
              ),
              onTap: () => edit(row),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => remove(row),
              ),
            ),
          ),
      ],
    );
  }
}

class _Trend extends CustomPainter {
  _Trend(this.values, this.color);
  final List<double> values;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final max = values.fold<double>(1, (a, b) => a > b ? a : b);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    Offset point(int i) => Offset(
      8 +
          (size.width - 16) *
              (values.length == 1 ? 0.5 : i / (values.length - 1)),
      size.height - 8 - (size.height - 16) * values[i] / max,
    );
    for (var i = 0; i < values.length; i++) {
      if (i > 0) canvas.drawLine(point(i - 1), point(i), paint);
      canvas.drawCircle(point(i), 3, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _Trend oldDelegate) => true;
}

String formatReminder(String value) {
  final parts = value.split(':');
  final h = int.tryParse(parts.first);
  if (parts.length != 2 || h == null || h < 0 || h > 23) return value;
  return '${h % 12 == 0 ? 12 : h % 12}:${parts[1]} ${h < 12 ? 'a. m.' : 'p. m.'}';
}

class _TrackingDialog extends StatefulWidget {
  const _TrackingDialog({required this.reminders, this.row});
  final bool reminders;
  final Map<String, dynamic>? row;
  @override
  State<_TrackingDialog> createState() => _TrackingDialogState();
}

class _TrackingDialogState extends State<_TrackingDialog> {
  final form = GlobalKey<FormState>();
  late final TextEditingController first, notes;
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
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  Future<TimeOfDay?> pickTime(TimeOfDay initial) => showTimePicker(
    context: context,
    initialTime: initial,
    builder: (ctx, child) => MediaQuery(
      data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: false),
      child: child!,
    ),
  );
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.reminders
          ? 'Medicamento de prueba'
          : 'Registro de glucosa de prueba',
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
                    : 'Glucosa de prueba (mg/dL)',
              ),
              keyboardType: widget.reminders
                  ? TextInputType.text
                  : const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final s = v?.trim() ?? '';
                final n = double.tryParse(s);
                return widget.reminders
                    ? (s.isEmpty || s.length > 100 ? 'Nombre inválido' : null)
                    : (n == null || !n.isFinite || n < 0 || n > 10000
                          ? 'Valor inválido'
                          : null);
              },
            ),
            if (widget.reminders)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hora'),
                subtitle: Text(formatReminder(clock)),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final t = await pickTime(time);
                  if (t != null && mounted) setState(() => time = t);
                },
              ),
            if (!widget.reminders) ...[
              TextFormField(
                controller: notes,
                decoration: const InputDecoration(
                  labelText: 'Observaciones ficticias',
                ),
                validator: (v) =>
                    (v?.length ?? 0) > 500 ? 'Máximo 500 caracteres' : null,
              ),
              TextButton(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (d == null || !mounted) return;
                  final t = await pickTime(TimeOfDay.fromDateTime(date));
                  if (t != null && mounted)
                    setState(
                      () => date = DateTime(
                        d.year,
                        d.month,
                        d.day,
                        t.hour,
                        t.minute,
                      ),
                    );
                },
                child: Text(date.toString().substring(0, 16)),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate())
            Navigator.pop(
              context,
              widget.reminders
                  ? {'name': first.text.trim(), 'time': clock}
                  : {
                      'value': double.parse(first.text),
                      'notes': notes.text,
                      'recordedAt': date.toUtc().toIso8601String(),
                    },
            );
        },
        child: const Text('Guardar'),
      ),
    ],
  );
}
