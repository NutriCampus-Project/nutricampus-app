import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/comunes.dart';
import 'verificar_correo_page.dart';

/// "¿Olvidaste tu contraseña?": se envía un código al correo y con él se
/// elige una contraseña nueva. Al terminar se inicia sesión.
class RecuperarContrasenaPage extends StatefulWidget {
  final String correoInicial;
  const RecuperarContrasenaPage({super.key, this.correoInicial = ''});

  @override
  State<RecuperarContrasenaPage> createState() =>
      _RecuperarContrasenaPageState();
}

class _RecuperarContrasenaPageState extends State<RecuperarContrasenaPage> {
  static const _esperaReenvio = 60;

  final _formCorreo = GlobalKey<FormState>();
  final _formClave = GlobalKey<FormState>();
  late final _correo = TextEditingController(text: widget.correoInicial);
  final _codigo = TextEditingController();
  final _foco = FocusNode();
  final _password = TextEditingController();
  final _confirmar = TextEditingController();
  bool _codigoEnviado = false;
  bool _ocultar = true;
  int _errores = 0;
  int _segundos = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _codigo.addListener(() => setState(() {}));
    _foco.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_correo, _codigo, _password, _confirmar]) {
      c.dispose();
    }
    _foco.dispose();
    super.dispose();
  }

  void _iniciarCuenta() {
    _timer?.cancel();
    setState(() => _segundos = _esperaReenvio);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_segundos <= 1) t.cancel();
      setState(() => _segundos--);
    });
  }

  Future<void> _enviarCodigo() async {
    if (!_codigoEnviado && !_formCorreo.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.olvideContrasena(_correo.text);
    if (!mounted) return;
    if (ok) {
      HapticFeedback.mediumImpact();
      setState(() => _codigoEnviado = true);
      _codigo.clear();
      _iniciarCuenta();
      mostrarMensaje(context, 'Te enviamos un código a tu correo.');
    } else {
      mostrarMensaje(
        context,
        auth.error ?? 'No se pudo enviar el código.',
        error: true,
      );
    }
  }

  Future<void> _cambiar() async {
    if (_codigo.text.length != 6) {
      _foco.requestFocus();
      return;
    }
    if (!_formClave.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.restablecerContrasena(
      correo: _correo.text,
      codigo: _codigo.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      setState(() => _errores++);
      _codigo.clear();
      mostrarMensaje(
        context,
        auth.error ?? 'No se pudo cambiar la contraseña.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nc = context.nc;
    return Scaffold(
      appBar: barraSecundaria(context, 'Recuperar contraseña'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: !_codigoEnviado
                    ? Form(
                        key: _formCorreo,
                        child: Column(
                          key: const ValueKey('correo'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Icon(
                              Icons.lock_reset_rounded,
                              size: 72,
                              color: NcColores.verde,
                            ).animate().scale(
                              begin: const Offset(0.6, 0.6),
                              duration: 600.ms,
                              curve: Curves.elasticOut,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Escribe tu correo institucional y te enviaremos '
                              'un código para crear una contraseña nueva.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: nc.tintaSuave,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 24),
                            TextFormField(
                              controller: _correo,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(
                                labelText: 'Correo institucional',
                                prefixIcon: Icon(Icons.alternate_email_rounded),
                              ),
                              validator: (v) =>
                                  RegExp(
                                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                  ).hasMatch((v ?? '').trim())
                                  ? null
                                  : 'Ingresa un correo válido.',
                              onFieldSubmitted: (_) => _enviarCodigo(),
                            ),
                            const SizedBox(height: 22),
                            BotonGradiente(
                              texto: 'Enviar código',
                              icono: Icons.send_rounded,
                              cargando: auth.ocupado,
                              onPressed: _enviarCodigo,
                            ),
                          ],
                        ),
                      )
                    : Form(
                        key: _formClave,
                        child: Column(
                          key: const ValueKey('clave'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text.rich(
                              TextSpan(
                                text: 'Ingresa el código que enviamos a\n',
                                children: [
                                  TextSpan(
                                    text: _correo.text.trim().toLowerCase(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: nc.tinta,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: nc.tintaSuave,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 20),
                            CasillasCodigo(
                              key: ValueKey(_errores),
                              controlador: _codigo,
                              foco: _foco,
                              largo: 6,
                              conError: _errores > 0 && _codigo.text.isEmpty,
                              alCompletar: () =>
                                  FocusScope.of(context).nextFocus(),
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _password,
                              obscureText: _ocultar,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.newPassword],
                              decoration: InputDecoration(
                                labelText: 'Contraseña nueva',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _ocultar
                                        ? Icons.visibility_rounded
                                        : Icons.visibility_off_rounded,
                                  ),
                                  onPressed: () =>
                                      setState(() => _ocultar = !_ocultar),
                                ),
                              ),
                              validator: (v) => (v ?? '').length < 8
                                  ? 'Debe tener mínimo 8 caracteres.'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _confirmar,
                              obscureText: _ocultar,
                              decoration: const InputDecoration(
                                labelText: 'Repite la contraseña',
                                prefixIcon: Icon(Icons.lock_rounded),
                              ),
                              validator: (v) => v != _password.text
                                  ? 'Las contraseñas no coinciden.'
                                  : null,
                              onFieldSubmitted: (_) => _cambiar(),
                            ),
                            const SizedBox(height: 22),
                            BotonGradiente(
                              texto: 'Cambiar e iniciar sesión',
                              icono: Icons.check_rounded,
                              cargando: auth.ocupado,
                              onPressed: _cambiar,
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  '¿No te llegó?',
                                  style: TextStyle(color: nc.tintaSuave),
                                ),
                                TextButton(
                                  onPressed: _segundos > 0 || auth.ocupado
                                      ? null
                                      : _enviarCodigo,
                                  child: Text(
                                    _segundos > 0
                                        ? 'Reenviar en ${_segundos}s'
                                        : 'Reenviar código',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
