import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/session.dart';
import 'brand.dart';

enum AuthMode { login, register, recovery }

class AuthForm extends StatefulWidget {
  const AuthForm({super.key, required this.mode});

  final AuthMode mode;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final form = GlobalKey<FormState>();

  bool hidden = true;
  bool busy = false;

  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;

    final register = widget.mode == AuthMode.register;
    final recovery = widget.mode == AuthMode.recovery;

    if (recovery) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La recuperación por correo todavía no está disponible.',
          ),
        ),
      );
      return;
    }

    setState(() => busy = true);

    try {
      await session.authenticate(
        email.text.trim(),
        password.text,
        name: register ? name.text.trim() : null,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(Session.message(e))));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final register = widget.mode == AuthMode.register;
    final recovery = widget.mode == AuthMode.recovery;

    final title = recovery
        ? 'Recuperar contraseña'
        : register
        ? 'Crear cuenta'
        : 'Iniciar sesión';

    final description = recovery
        ? 'Consulta las opciones para recuperar tu cuenta.'
        : register
        ? 'Crea tu cuenta para comenzar.'
        : 'Accede a tu espacio personal de salud.';

    return Scaffold(
      appBar: AppBar(),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Brand(),

                const SizedBox(height: 28),

                Text(title, style: Theme.of(context).textTheme.headlineMedium),

                const SizedBox(height: 8),

                Text(description),

                const SizedBox(height: 24),

                if (register) ...[
                  TextFormField(
                    controller: name,
                    enabled: !busy,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';

                      if (text.length < 2 || text.length > 100) {
                        return 'Introduce un nombre válido';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),
                ],

                TextFormField(
                  controller: email,
                  enabled: !busy,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';

                    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
                      return 'Ingresa un correo válido';
                    }

                    return null;
                  },
                ),

                if (!recovery) ...[
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: password,
                    enabled: !busy,
                    obscureText: hidden,
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => hidden = !hidden),
                        icon: Icon(
                          hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if ((value ?? '').length < 8) {
                        return 'Usa al menos 8 caracteres';
                      }

                      return null;
                    },
                  ),
                ],

                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: busy ? null : submit,
                  child: Text(
                    busy
                        ? 'Procesando...'
                        : recovery
                        ? 'Consultar recuperación'
                        : register
                        ? 'Crear cuenta'
                        : 'Iniciar sesión',
                  ),
                ),

                if (!register && !recovery)
                  TextButton(
                    onPressed: busy ? null : () => context.push('/recovery'),
                    child: const Text('Olvidé mi contraseña'),
                  ),

                if (!register && !recovery)
                  TextButton(
                    onPressed: busy ? null : () => context.push('/register'),
                    child: const Text('Crear cuenta'),
                  ),

                const SizedBox(height: 16),

                Text(
                  'Versión de evaluación · Usa datos ficticios',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
