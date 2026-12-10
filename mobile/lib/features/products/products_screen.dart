import 'package:flutter/material.dart';

import '../tracking/tracking_screen.dart';
import '../auth/data/session.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final code = TextEditingController();
  bool busy = false;
  String? error;
  Map<String, dynamic>? product;
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> search() async {
    final value = code.text.trim();
    if (!RegExp(r'^\d{8,14}$').hasMatch(value)) {
      setState(() => error = 'Introduce un código de 8 a 14 dígitos.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
      product = null;
    });
    try {
      final result = await trackingRequest('products/$value');
      if (mounted)
        setState(() => product = Map<String, dynamic>.from(result as Map));
    } catch (e) {
      if (mounted) setState(() => error = Session.message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'Consulta de productos',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const Text('Consulta informativa de etiquetas. Fuente: Open Food Facts.'),
      TextField(
        controller: code,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Código de barras'),
      ),
      FilledButton(
        onPressed: busy ? null : search,
        child: const Text('Consultar'),
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!),
      if (product != null)
        Card(
          child: ListTile(
            title: Text('${product!['name']}'),
            subtitle: Text(
              'Marca: ${product!['brand']}\nIngredientes: ${product!['ingredients']}',
            ),
          ),
        ),
      const Text(
        'Verifica siempre la etiqueta original. Los datos pueden estar incompletos.',
      ),
    ],
  );
}
