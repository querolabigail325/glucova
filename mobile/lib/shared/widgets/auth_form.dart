import '../../features/auth/data/session.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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

  @override
  Widget build(BuildContext context) {
    final register = widget.mode == AuthMode.register;
    final recovery = widget.mode == AuthMode.recovery;
    final title = recovery
        ? 'Recuperar contraseña'
        : register
        ? 'Crear cuenta'
        : 'Iniciar sesión';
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
                const Text(
                  'Entorno de pruebas. Usa únicamente datos ficticios.',
                ),
                const SizedBox(height: 24),
                if (register) ...[
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de prueba',
                    ),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Ingresa un nombre' : null,
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo de prueba',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) =>
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                          .hasMatch((v ?? '').trim())
                      ? null
                      : 'Ingresa un correo válido',
                ),
                if (!recovery) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: password,
                    obscureText: hidden,
                    decoration: InputDecoration(
                      labelText: 'Contraseña de prueba',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => hidden = !hidden),
                        icon: Icon(
                          hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (v) => (v ?? '').length < 8
                        ? 'Usa al menos 8 caracteres'
                        : null,
                  ),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          if (recovery) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Simulación: no se envió ningún correo.',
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
                            if (mounted)
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(Session.message(e))),
                              );
                          } finally {
                            if (mounted) setState(() => busy = false);
                          }
                        },
                  child: Text(
                    busy
                        ? 'Procesando...'
                        : recovery
                        ? 'Simular recuperación'
                        : register
                        ? 'Crear cuenta'
                        : 'Iniciar sesión',
                  ),
                ),
                if (!register && !recovery)
                  TextButton(
                    onPressed: () => context.push('/recovery'),
                    child: const Text('Olvidé mi contraseña'),
                  ),
                if (!register && !recovery)
                  TextButton(
                    onPressed: () => context.push('/register'),
                    child: const Text('Crear cuenta'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
