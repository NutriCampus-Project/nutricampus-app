import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/comunes.dart';
import 'recuperar_contrasena_page.dart';
import 'registro_page.dart';
import 'verificar_correo_page.dart';

/// Inicio de sesión (RF02).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _password = TextEditingController();
  bool _ocultar = true;

  @override
  void dispose() {
    _correo.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_correo.text, _password.text);
    final porVerificar = auth.correoPorVerificar;
    if (!ok && mounted && porVerificar != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VerificarCorreoPage(
            correo: porVerificar,
            reenviarAlAbrir: true,
          ),
        ),
      );
    } else if (!ok && mounted) {
      mostrarMensaje(
        context,
        auth.error ?? 'No se pudo iniciar sesión.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final alto = MediaQuery.sizeOf(context).height;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              // ---------- Encabezado con gradiente ----------
              SizedBox(
                height: (alto * 0.40).clamp(300.0, 380.0),
                child: FondoMarca(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(40),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Stack(
                      children: [
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const LogoNutriCampus(tamano: 92)
                                  .animate()
                                  .scale(
                                    begin: const Offset(0.5, 0.5),
                                    duration: 700.ms,
                                    curve: Curves.elasticOut,
                                  )
                                  .fadeIn(duration: 300.ms),
                              const SizedBox(height: 18),
                              const Text(
                                'NutriCampus',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                ),
                              ).entrada(2),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: const Text(
                                  'Comedor y nutrición inteligente · UNA Puno',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ).entrada(3),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ---------- Formulario ----------
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: Form(
                      key: _form,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              '¡Hola de nuevo!',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ).entrada(3),
                            const SizedBox(height: 4),
                            Text(
                              'Ingresa con tu cuenta institucional para ver el menú y analizar tus platos.',
                              style: TextStyle(
                                color: context.nc.tintaSuave,
                                height: 1.4,
                              ),
                            ).entrada(4),
                            const SizedBox(height: 24),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 250),
                              child: auth.error != null && !auth.ocupado
                                  ? Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 16,
                                      ),
                                      child: _AvisoError(auth.error!),
                                    )
                                  : const SizedBox(width: double.infinity),
                            ),
                            TextFormField(
                              controller: _correo,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Correo institucional',
                                hintText: 'usuario@est.unap.edu.pe',
                                prefixIcon: Icon(Icons.alternate_email_rounded),
                              ),
                              validator: (v) => (v == null || !v.contains('@'))
                                  ? 'Ingresa un correo válido.'
                                  : null,
                            ).entrada(5),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              obscureText: _ocultar,
                              autofillHints: const [AutofillHints.password],
                              onFieldSubmitted: (_) => _entrar(),
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: IconButton(
                                  icon: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    child: Icon(
                                      _ocultar
                                          ? Icons.visibility_rounded
                                          : Icons.visibility_off_rounded,
                                      key: ValueKey(_ocultar),
                                    ),
                                  ),
                                  onPressed: () =>
                                      setState(() => _ocultar = !_ocultar),
                                ),
                              ),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? 'Ingresa tu contraseña.'
                                  : null,
                            ).entrada(6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: auth.ocupado
                                    ? null
                                    : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              RecuperarContrasenaPage(
                                                correoInicial: _correo.text
                                                    .trim(),
                                              ),
                                        ),
                                      ),
                                child: const Text('¿Olvidaste tu contraseña?'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            BotonGradiente(
                              texto: 'Iniciar sesión',
                              icono: Icons.arrow_forward_rounded,
                              cargando: auth.ocupado,
                              onPressed: _entrar,
                            ).entrada(7),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    '¿Eres nuevo?',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ).entrada(8),
                            const SizedBox(height: 18),
                            OutlinedButton.icon(
                              onPressed: auth.ocupado
                                  ? null
                                  : () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const RegistroPage(),
                                      ),
                                    ),
                              icon: const Icon(Icons.person_add_alt_1_rounded),
                              label: const Text('Crear una cuenta'),
                            ).entrada(9),
                            const SizedBox(height: 24),
                            Text(
                              'Universidad Nacional del Altiplano · Puno',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: context.nc.tintaSuave,
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _AvisoError extends StatelessWidget {
  final String texto;
  const _AvisoError(this.texto);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: NcColores.error.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: NcColores.error.withValues(alpha: 0.25)),
    ),
    child: Row(
      children: [
        const Icon(Icons.error_outline_rounded, color: NcColores.error),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
              color: NcColores.error,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  ).animate().shakeX(hz: 4, amount: 4, duration: 400.ms);
}
