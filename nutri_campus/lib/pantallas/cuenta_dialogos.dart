import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/comunes.dart';

/// Diálogo para editar nombres y apellidos.
Future<void> editarPerfil(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final u = auth.usuario;
  if (u == null) return;
  final nombres = TextEditingController(text: u.nombres);
  final apellidos = TextEditingController(text: u.apellidos);
  final form = GlobalKey<FormState>();

  final guardado = await showDialog<bool>(
    context: context,
    builder: (ctx) => _DialogoOcupado(
      titulo: 'Editar perfil',
      icono: Icons.edit_rounded,
      textoAccion: 'Guardar',
      form: form,
      accion: () => auth.actualizarPerfil(nombres.text, apellidos.text),
      campos: [
        TextFormField(
          controller: nombres,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nombres'),
          validator: _requerido,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: apellidos,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Apellidos'),
          validator: _requerido,
        ),
      ],
    ),
  );
  if (guardado == true && context.mounted) {
    mostrarMensaje(context, 'Perfil actualizado.');
  }
}

/// Diálogo para cambiar la contraseña.
Future<void> cambiarContrasena(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final actual = TextEditingController();
  final nueva = TextEditingController();
  final repetir = TextEditingController();
  final form = GlobalKey<FormState>();

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => _DialogoOcupado(
      titulo: 'Cambiar contraseña',
      icono: Icons.password_rounded,
      textoAccion: 'Cambiar',
      form: form,
      accion: () => auth.cambiarContrasena(actual.text, nueva.text),
      campos: [
        TextFormField(
          controller: actual,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Contraseña actual'),
          validator: _requerido,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: nueva,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Contraseña nueva'),
          validator: (v) =>
              (v ?? '').length < 8 ? 'Debe tener mínimo 8 caracteres.' : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: repetir,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Repite la nueva'),
          validator: (v) =>
              v != nueva.text ? 'Las contraseñas no coinciden.' : null,
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    mostrarMensaje(context, 'Contraseña actualizada.');
  }
}

/// Confirmación con contraseña para eliminar la cuenta (requisito de Play).
Future<void> eliminarCuenta(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final clave = TextEditingController();
  final form = GlobalKey<FormState>();

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => _DialogoOcupado(
      titulo: '¿Eliminar tu cuenta?',
      icono: Icons.delete_forever_rounded,
      peligro: true,
      textoAccion: 'Eliminar',
      form: form,
      accion: () => auth.eliminarCuenta(clave.text),
      campos: [
        Text(
          'Se borrarán tu cuenta, tu historial y las fotos de tus platos. '
          'Esta acción no se puede deshacer.',
          style: TextStyle(color: ctx.nc.tintaSuave, height: 1.4),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: clave,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Escribe tu contraseña para confirmar',
          ),
          validator: _requerido,
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    Navigator.of(context).popUntil((r) => r.isFirst);
  }
}

String? _requerido(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Campo obligatorio.' : null;

/// Diálogo con formulario que muestra el error de la API sin cerrarse.
class _DialogoOcupado extends StatefulWidget {
  final String titulo;
  final IconData icono;
  final String textoAccion;
  final GlobalKey<FormState> form;
  final Future<bool> Function() accion;
  final List<Widget> campos;
  final bool peligro;

  const _DialogoOcupado({
    required this.titulo,
    required this.icono,
    required this.textoAccion,
    required this.form,
    required this.accion,
    required this.campos,
    this.peligro = false,
  });

  @override
  State<_DialogoOcupado> createState() => _DialogoOcupadoState();
}

class _DialogoOcupadoState extends State<_DialogoOcupado> {
  bool _ocupado = false;
  String? _error;

  Future<void> _confirmar() async {
    if (!widget.form.currentState!.validate()) return;
    setState(() {
      _ocupado = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final ok = await widget.accion();
    if (!mounted) return;
    if (ok) {
      HapticFeedback.mediumImpact();
      Navigator.pop(context, true);
    } else {
      setState(() {
        _ocupado = false;
        _error = auth.error ?? 'No se pudo completar.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.peligro ? NcColores.error : NcColores.verde;
    return AlertDialog(
      icon: Icon(widget.icono, color: color),
      title: Text(widget.titulo),
      content: SingleChildScrollView(
        child: Form(
          key: widget.form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...widget.campos,
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: NcColores.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _ocupado ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: _ocupado ? null : _confirmar,
          child: _ocupado
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(widget.textoAccion),
        ),
      ],
    );
  }
}
