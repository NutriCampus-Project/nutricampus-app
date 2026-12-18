import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/notificaciones.dart';
import 'pantallas/inicio_page.dart';
import 'pantallas/login_page.dart';
import 'providers/auth_provider.dart';
import 'providers/config_provider.dart';
import 'providers/escaner_provider.dart';
import 'providers/menu_provider.dart';
import 'widgets/comunes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  runApp(
    NutriCampusApp(
      api: ApiClient(),
      notificaciones: NotificacionesMenu.instancia,
    ),
  );
}

class NutriCampusApp extends StatelessWidget {
  final ApiClient api;
  final NotificacionesMenu? notificaciones;
  const NutriCampusApp({super.key, required this.api, this.notificaciones});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider(
          create: (_) =>
              ConfigProvider(api: api, notificaciones: notificaciones)
                ..cargar(),
        ),
        ChangeNotifierProvider(create: (_) => AuthProvider(api)..iniciar()),
        ChangeNotifierProvider(create: (_) => MenuProvider(api)),
        ChangeNotifierProvider(create: (_) => EscanerProvider(api)),
      ],
      child: Consumer<ConfigProvider>(
        builder: (context, config, _) => MaterialApp(
          title: 'NutriCampus - UNA Puno',
          debugShowCheckedModeBanner: false,
          locale: const Locale('es', 'PE'),
          supportedLocales: const [Locale('es', 'PE'), Locale('es')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: NcTema.claro(),
          darkTheme: NcTema.oscuro(),
          themeMode: config.modoTema,
          themeAnimationDuration: const Duration(milliseconds: 400),
          home: const _Raiz(),
        ),
      ),
    );
  }
}

/// Decide la pantalla según el estado de la sesión (Observer sobre AuthProvider).
class _Raiz extends StatelessWidget {
  const _Raiz();

  @override
  Widget build(BuildContext context) {
    final estado = context.select<AuthProvider, EstadoSesion>((a) => a.estado);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 0.98, end: 1.0).animate(a),
          child: c,
        ),
      ),
      child: switch (estado) {
        EstadoSesion.cargando => const _Bienvenida(key: ValueKey('carga')),
        EstadoSesion.sinSesion => const LoginPage(key: ValueKey('login')),
        EstadoSesion.autenticado => const InicioPage(key: ValueKey('inicio')),
      },
    );
  }
}

/// Pantalla de arranque animada mientras se restaura la sesión.
class _Bienvenida extends StatelessWidget {
  const _Bienvenida({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FondoMarca(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LogoNutriCampus(tamano: 112, conSombra: false)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(
                    begin: 0.94,
                    end: 1.04,
                    duration: 900.ms,
                    curve: Curves.easeInOut,
                  ),
              const SizedBox(height: 24),
              const Text(
                'NutriCampus',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ).entrada(1),
              Text(
                'Nutrición inteligente · UNA Puno',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
              ).entrada(2),
            ],
          ),
        ),
      ),
    );
  }
}
