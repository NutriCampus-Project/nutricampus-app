import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'pantallas/inicio_page.dart';
import 'pantallas/login_page.dart';
import 'providers/auth_provider.dart';
import 'providers/escaner_provider.dart';
import 'providers/menu_provider.dart';
import 'widgets/comunes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  runApp(NutriCampusApp(api: ApiClient()));
}

class NutriCampusApp extends StatelessWidget {
  final ApiClient api;
  const NutriCampusApp({super.key, required this.api});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        ChangeNotifierProvider(create: (_) => AuthProvider(api)..iniciar()),
        ChangeNotifierProvider(create: (_) => MenuProvider(api)),
        ChangeNotifierProvider(create: (_) => EscanerProvider(api)),
      ],
      child: MaterialApp(
        title: 'NutriCampus - UNA Puno',
        debugShowCheckedModeBanner: false,
        locale: const Locale('es', 'PE'),
        supportedLocales: const [Locale('es', 'PE'), Locale('es')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: NcColores.verde),
          useMaterial3: true,
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
          ),
        ),
        home: const _Raiz(),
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
    return switch (estado) {
      EstadoSesion.cargando => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      EstadoSesion.sinSesion => const LoginPage(),
      EstadoSesion.autenticado => const InicioPage(),
    };
  }
}
