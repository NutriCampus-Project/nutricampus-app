import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/usuario.dart';
import '../providers/auth_provider.dart';
import '../widgets/comunes.dart';
import 'info_legal_page.dart';
import 'verificar_correo_page.dart';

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
  final _codigoEncargado = TextEditingController();
  String _rol = 'Estudiante';
  bool _ocultar = true;

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [
      _nombres,
      _apellidos,
      _correo,
      _password,
      _confirmar,
      _codigoEncargado,
    ]) {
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
      codigoEncargado: _rol == 'Encargado' ? _codigoEncargado.text : null,
    );
    if (!mounted) return;
    final porVerificar = auth.correoPorVerificar;
    if (ok && porVerificar != null) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => VerificarCorreoPage(correo: porVerificar),
        ),
      );
    } else if (ok) {
      HapticFeedback.heavyImpact();
      mostrarMensaje(context, 'Cuenta creada. ¡Bienvenido(a) a NutriCampus!');
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      mostrarMensaje(
        context,
        auth.error ?? 'No se pudo registrar.',
        error: true,
      );
    }
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio.' : null;

  /// 0 a 4 según la fortaleza de la contraseña.
  int get _fortaleza {
    final p = _password.text;
    if (p.isEmpty) return 0;
    var n = 0;
    if (p.length >= 8) n++;
    if (p.length >= 12) n++;
    if (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p)) n++;
    if (RegExp(r'[0-9]').hasMatch(p) || RegExp(r'[^A-Za-z0-9]').hasMatch(p)) {
      n++;
    }
    return n.clamp(1, 4);
  }

  static const _iconosRol = {
    'Estudiante': Icons.school_rounded,
    'Encargado': Icons.storefront_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final ocupado = context.watch<AuthProvider>().ocupado;
    final nc = context.nc;
    var i = 0;
    return Scaffold(
      appBar: barraSecundaria(context, ''),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
            children: [
              Text(
                'Crear cuenta',
                style: Theme.of(context).textTheme.headlineMedium,
              ).entrada(i++),
              const SizedBox(height: 4),
              Text(
                'Únete a NutriCampus con tu correo institucional de la UNA Puno.',
                style: TextStyle(color: nc.tintaSuave, height: 1.4),
              ).entrada(i++),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nombres,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nombres',
                        prefixIcon: Icon(Icons.person_rounded),
                      ),
                      validator: _requerido,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _apellidos,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Apellidos'),
                      validator: _requerido,
                    ),
                  ),
                ],
              ).entrada(i++),
              const SizedBox(height: 14),
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Correo institucional',
                  hintText: 'usuario@est.unap.edu.pe',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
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
              ).entrada(i++),
              const SizedBox(height: 20),
              Text(
                'Modo de uso',
                style: TextStyle(fontWeight: FontWeight.w600, color: nc.tinta),
              ).entrada(i++),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in Usuario.roles)
                    ChoiceChip(
                      avatar: Icon(
                        _iconosRol[r],
                        size: 18,
                        color: _rol == r ? Colors.white : NcColores.verde,
                      ),
                      label: Text(
                        r == 'Encargado' ? 'Encargado del comedor' : r,
                      ),
                      selected: _rol == r,
                      showCheckmark: false,
                      selectedColor: NcColores.verde,
                      labelStyle: TextStyle(
                        color: _rol == r ? Colors.white : nc.tinta,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _rol = r);
                      },
                    ),
                ],
              ).entrada(i++),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Docentes y personal administrativo usan el modo Estudiante.',
                  style: TextStyle(fontSize: 12, color: nc.tintaSuave),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: _rol != 'Encargado'
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: TextFormField(
                          controller: _codigoEncargado,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Código de Encargado',
                            helperText:
                                'Lo entrega la administración del comedor.',
                            prefixIcon: Icon(Icons.vpn_key_rounded),
                          ),
                          validator: (v) =>
                              _rol == 'Encargado' && (v ?? '').trim().isEmpty
                              ? 'Ingresa el código de Encargado.'
                              : null,
                        ),
                      ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _password,
                obscureText: _ocultar,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Contraseña (mínimo 8 caracteres)',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _ocultar
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                    ),
                    onPressed: () => setState(() => _ocultar = !_ocultar),
                  ),
                ),
                validator: (v) => (v ?? '').length < 8
                    ? 'La contraseña debe tener mínimo 8 caracteres.'
                    : null,
              ).entrada(i++),
              _MedidorFortaleza(nivel: _fortaleza),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmar,
                obscureText: _ocultar,
                onFieldSubmitted: (_) => _registrar(),
                decoration: const InputDecoration(
                  labelText: 'Confirmar contraseña',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
                validator: (v) => v != _password.text
                    ? 'Las contraseñas no coinciden.'
                    : null,
              ).entrada(i++),
              const SizedBox(height: 28),
              BotonGradiente(
                texto: 'Registrarme',
                icono: Icons.how_to_reg_rounded,
                cargando: ocupado,
                onPressed: _registrar,
              ).entrada(i++),
              const SizedBox(height: 14),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const InfoLegalPage(info: InfoLegal.privacidad),
                    ),
                  ),
                  child: Text(
                    'Al registrarte aceptas nuestra Política de privacidad',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: nc.tintaSuave,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedidorFortaleza extends StatelessWidget {
  final int nivel;
  const _MedidorFortaleza({required this.nivel});

  @override
  Widget build(BuildContext context) {
    const colores = [
      NcColores.error,
      Color(0xFFF97316),
      Color(0xFFEAB308),
      NcColores.verde,
    ];
    const textos = ['Débil', 'Regular', 'Buena', 'Excelente'];
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      child: nivel == 0
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 10, left: 4, right: 4),
              child: Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 5,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: BoxDecoration(
                          color: i < nivel
                              ? colores[nivel - 1]
                              : context.nc.relleno,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 64,
                    child: Text(
                      textos[nivel - 1],
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colores[nivel - 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
