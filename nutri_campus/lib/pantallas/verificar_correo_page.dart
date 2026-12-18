import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/comunes.dart';

/// Verificación del correo institucional con el código de 6 dígitos que la
/// API envía al crear la cuenta. Al confirmarlo se inicia sesión.
class VerificarCorreoPage extends StatefulWidget {
  final String correo;

  /// Si es true, pide un código nuevo al abrir (por ejemplo, al llegar desde
  /// el inicio de sesión con una cuenta sin verificar).
  final bool reenviarAlAbrir;

  const VerificarCorreoPage({
    super.key,
    required this.correo,
    this.reenviarAlAbrir = false,
  });

  @override
  State<VerificarCorreoPage> createState() => _VerificarCorreoPageState();
}

class _VerificarCorreoPageState extends State<VerificarCorreoPage> {
  static const _largo = 6;
  static const _esperaReenvio = 60;

  final _codigo = TextEditingController();
  final _foco = FocusNode();
  Timer? _timer;
  int _segundos = _esperaReenvio;
  int _errores = 0;
  bool _reenviando = false;

  @override
  void initState() {
    super.initState();
    _codigo.addListener(() => setState(() {}));
    _foco.addListener(() => setState(() {}));
    _iniciarCuenta();
    if (widget.reenviarAlAbrir) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _reenviar(avisar: false),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codigo.dispose();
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

  Future<void> _verificar() async {
    if (_codigo.text.length != _largo) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.verificarCodigo(widget.correo, _codigo.text);
    if (!mounted) return;
    if (ok) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      HapticFeedback.vibrate();
      setState(() => _errores++);
      _codigo.clear();
      _foco.requestFocus();
      mostrarMensaje(
        context,
        auth.error ?? 'No se pudo verificar el código.',
        error: true,
      );
    }
  }

  Future<void> _reenviar({bool avisar = true}) async {
    setState(() => _reenviando = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.reenviarCodigo(widget.correo);
    if (!mounted) return;
    setState(() => _reenviando = false);
    if (ok) {
      _codigo.clear();
      _iniciarCuenta();
      if (avisar) mostrarMensaje(context, 'Te enviamos un código nuevo.');
    } else {
      mostrarMensaje(
        context,
        auth.error ?? 'No se pudo reenviar el código.',
        error: true,
      );
    }
  }

  Future<void> _pegar() async {
    final datos = await Clipboard.getData(Clipboard.kTextPlain);
    final digitos = (datos?.text ?? '').replaceAll(RegExp(r'\D'), '');
    if (digitos.length < _largo) {
      if (mounted) {
        mostrarMensaje(context, 'No hay un código de 6 dígitos copiado.');
      }
      return;
    }
    _codigo.text = digitos.substring(0, _largo);
    _verificar();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final alto = MediaQuery.sizeOf(context).height;
    final completo = _codigo.text.length == _largo;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              // ---------- Encabezado ----------
              SizedBox(
                height: (alto * 0.34).clamp(260.0, 320.0),
                child: FondoMarca(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(40),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 4,
                          top: 4,
                          child: IconButton(
                            tooltip: 'Volver',
                            onPressed: () => Navigator.maybePop(context),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                    width: 96,
                                    height: 96,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.18,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.mark_email_unread_rounded,
                                      color: Colors.white,
                                      size: 48,
                                    ),
                                  )
                                  .animate(
                                    onPlay: (c) => c.repeat(reverse: true),
                                  )
                                  .scaleXY(
                                    begin: 1,
                                    end: 1.08,
                                    duration: 1200.ms,
                                    curve: Curves.easeInOut,
                                  ),
                              const SizedBox(height: 16),
                              const Text(
                                'Verifica tu correo',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ).entrada(1),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ---------- Código ----------
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text.rich(
                          TextSpan(
                            text:
                                'Ingresa el código de 6 dígitos que '
                                'enviamos a\n',
                            children: [
                              TextSpan(
                                text: widget.correo,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: context.nc.tinta,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.nc.tintaSuave,
                            height: 1.5,
                          ),
                        ).entrada(2),
                        const SizedBox(height: 6),
                        Text(
                          'Revisa también la carpeta de spam.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.nc.tintaSuave,
                            fontSize: 12.5,
                          ),
                        ).entrada(2),
                        const SizedBox(height: 26),
                        _CasillasCodigo(
                          key: ValueKey(_errores),
                          controlador: _codigo,
                          foco: _foco,
                          largo: _largo,
                          conError: _errores > 0 && _codigo.text.isEmpty,
                          alCompletar: _verificar,
                        ).entrada(3),
                        Align(
                          child: TextButton.icon(
                            onPressed: auth.ocupado ? null : _pegar,
                            icon: const Icon(
                              Icons.content_paste_rounded,
                              size: 18,
                            ),
                            label: const Text('Pegar código'),
                          ),
                        ),
                        const SizedBox(height: 14),
                        BotonGradiente(
                          texto: 'Verificar e iniciar sesión',
                          icono: Icons.verified_rounded,
                          cargando: auth.ocupado && !_reenviando,
                          onPressed: completo && !auth.ocupado
                              ? _verificar
                              : null,
                        ).entrada(4),
                        const SizedBox(height: 18),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '¿No te llegó?',
                              style: TextStyle(color: context.nc.tintaSuave),
                            ),
                            TextButton(
                              onPressed: _segundos > 0 || auth.ocupado
                                  ? null
                                  : _reenviar,
                              child: _reenviando
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _segundos > 0
                                          ? 'Reenviar en ${_segundos}s'
                                          : 'Reenviar código',
                                    ),
                            ),
                          ],
                        ).entrada(5),
                        TextButton(
                          onPressed: () => Navigator.maybePop(context),
                          child: const Text('Usar otro correo'),
                        ),
                      ],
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

/// Seis casillas para el código, con un campo de texto invisible detrás que
/// recibe el teclado (también admite autocompletar el código desde el SMS o
/// correo en Android).
class _CasillasCodigo extends StatelessWidget {
  final TextEditingController controlador;
  final FocusNode foco;
  final int largo;
  final bool conError;
  final VoidCallback alCompletar;

  const _CasillasCodigo({
    super.key,
    required this.controlador,
    required this.foco,
    required this.largo,
    required this.conError,
    required this.alCompletar,
  });

  @override
  Widget build(BuildContext context) {
    final texto = controlador.text;
    final primario = Theme.of(context).colorScheme.primary;
    final casillas = Row(
      children: [
        for (var i = 0; i < largo; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.nc.superficie,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  width: i == texto.length && foco.hasFocus ? 2.2 : 1.4,
                  color: conError
                      ? NcColores.error
                      : i < texto.length
                      ? primario
                      : i == texto.length && foco.hasFocus
                      ? primario.withValues(alpha: 0.7)
                      : context.nc.borde,
                ),
                boxShadow: i < texto.length
                    ? [
                        BoxShadow(
                          color: primario.withValues(alpha: 0.15),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                transitionBuilder: (c, a) =>
                    ScaleTransition(scale: a, child: c),
                child: Text(
                  i < texto.length ? texto[i] : '',
                  key: ValueKey('$i-${i < texto.length ? texto[i] : ''}'),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: context.nc.tinta,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );

    Widget resultado = GestureDetector(
      onTap: () => foco.requestFocus(),
      child: Stack(
        children: [
          casillas,
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: controlador,
                focusNode: foco,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: largo,
                showCursor: false,
                enableInteractiveSelection: false,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
                onChanged: (v) {
                  if (v.length == largo) alCompletar();
                },
              ),
            ),
          ),
        ],
      ),
    );
    if (conError) {
      resultado = resultado.animate().shakeX(
        hz: 5,
        amount: 6,
        duration: 450.ms,
      );
    }
    return resultado;
  }
}
