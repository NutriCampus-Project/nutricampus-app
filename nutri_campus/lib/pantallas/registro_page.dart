import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/usuario.dart';
import '../providers/auth_provider.dart';
import '../widgets/comunes.dart';

/// Registro de usuarios (RF01).
class RegistroPage extends StatefulWidget {
  const RegistroPage({super.key});

  @override
  State<RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends State<RegistroPage> {
  final _form = GlobalKey<FormState>();
  final _nombres = TextEditingController();
  final _apellidos = TextEditingController();
  final _correo = TextEditingController();
  final _password = TextEditingController();
  final _confirmar = TextEditingController();
  String _rol = 'Estudiante';
  bool _ocultar = true;

  @override
  void dispose() {
    for (final c in [_nombres, _apellidos, _correo, _password, _confirmar]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.registrar(
      nombres: _nombres.text,
      apellidos: _apellidos.text,
      correo: _correo.text,
      rol: _rol,
      password: _password.text,
    );
    if (!mounted) return;
    if (ok) {
      mostrarMensaje(context, 'Cuenta creada. ¡Bienvenido(a) a NutriCampus!');
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      mostrarMensaje(context, auth.error ?? 'No se pudo registrar.',
          error: true);
    }
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio.' : null;

  @override
  Widget build(BuildContext context) {
    final ocupado = context.watch<AuthProvider>().ocupado;
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _nombres,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    labelText: 'Nombres', prefixIcon: Icon(Icons.person)),
                validator: _requerido,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _apellidos,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    labelText: 'Apellidos',
                    prefixIcon: Icon(Icons.person_outline)),
                validator: _requerido,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo institucional',
                  hintText: 'usuario@est.unap.edu.pe',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (v) {
                  final t = (v ?? '').trim().toLowerCase();
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                    return 'Ingresa un correo válido.';
                  }
                  // Acepta @unap.edu.pe y sus subdominios (@est.unap.edu.pe).
                  final dominio = t.substring(t.lastIndexOf('@') + 1);
                  if (dominio != 'unap.edu.pe' &&
                      !dominio.endsWith('.unap.edu.pe')) {
                    return 'Usa tu correo institucional (usuario@est.unap.edu.pe).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _rol,
                decoration: const InputDecoration(
                    labelText: 'Rol en la universidad',
                    prefixIcon: Icon(Icons.badge_outlined)),
                items: Usuario.roles
                    .map((r) => DropdownMenuItem(
                        value: r,
                        child: Text(r == 'Encargado'
                            ? 'Encargado del comedor'
                            : r)))
                    .toList(),
                onChanged: (v) => setState(() => _rol = v ?? _rol),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: _ocultar,
                decoration: InputDecoration(
                  labelText: 'Contraseña (mínimo 8 caracteres)',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                        _ocultar ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _ocultar = !_ocultar),
                  ),
                ),
                validator: (v) => (v ?? '').length < 8
                    ? 'La contraseña debe tener mínimo 8 caracteres.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmar,
                obscureText: _ocultar,
                decoration: const InputDecoration(
                    labelText: 'Confirmar contraseña',
                    prefixIcon: Icon(Icons.lock_reset)),
                validator: (v) => v != _password.text
                    ? 'Las contraseñas no coinciden.'
                    : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: ocupado ? null : _registrar,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
                child: ocupado
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white))
                    : const Text('Registrarme'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
