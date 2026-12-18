import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nutri_campus/core/api_client.dart';
import 'package:nutri_campus/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pantalla de un celular típico (1080 x 2340 px, densidad 3).
void _pantallaCelular(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('Sin sesión se muestra la pantalla de inicio de sesión',
      (tester) async {
    _pantallaCelular(tester);
    SharedPreferences.setMockInitialValues({});
    final api = ApiClient(cliente: MockClient((_) async => http.Response('{}', 200)));
    await tester.pumpWidget(NutriCampusApp(api: api));
    await tester.pumpAndSettle();

    expect(find.text('NutriCampus'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Crear una cuenta'), findsOneWidget);
  });

  testWidgets('P02/P04: login correcto abre el menú del día', (tester) async {
    _pantallaCelular(tester);
    SharedPreferences.setMockInitialValues({});
    final hoy = DateTime.now();
    final f =
        '${hoy.year}-${hoy.month.toString().padLeft(2, '0')}-${hoy.day.toString().padLeft(2, '0')}';
    final api = ApiClient(cliente: MockClient((req) async {
      final ruta = req.url.path;
      if (ruta.endsWith('/login')) {
        return http.Response(
            jsonEncode({
              'estado': 'OK',
              'token': '1|abc',
              'usuario': {
                'id': 1,
                'nombres': 'Ana',
                'apellidos': 'Quispe',
                'correo': 'ana@unap.edu.pe',
                'rol': 'Estudiante'
              }
            }),
            200);
      }
      if (ruta.endsWith('/menus')) {
        return http.Response.bytes(
            utf8.encode(jsonEncode({
              'estado': 'OK',
              'fecha': f,
              'menus': [
                {
                  'id': 1,
                  'fecha': f,
                  'turno': 'Almuerzo',
                  'platos': [
                    {'id': 1, 'nombre': 'Trucha frita', 'ingredientes': 'Trucha, arroz'}
                  ]
                }
              ]
            })),
            200);
      }
      if (ruta.endsWith('/historial')) {
        return http.Response(jsonEncode({'estado': 'OK', 'analisis': []}), 200);
      }
      return http.Response('{}', 404);
    }));

    await tester.pumpWidget(NutriCampusApp(api: api));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'ana@unap.edu.pe');
    await tester.enterText(find.byType(TextFormField).at(1), 'Secreta2026');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(find.text('Menú del día'), findsOneWidget);
    // El menú está debajo del consejo y del contador de agua.
    await tester.scrollUntilVisible(
      find.text('Trucha frita'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.text('Trucha frita'), findsOneWidget);
    // RNF05: el escáner está a un toque desde la pantalla principal.
    expect(find.text('Escanear alimento'), findsOneWidget);
  });

  testWidgets('P02: credenciales incorrectas muestran el mensaje de error',
      (tester) async {
    _pantallaCelular(tester);
    SharedPreferences.setMockInitialValues({});
    final api = ApiClient(
        cliente: MockClient((_) async => http.Response(
            jsonEncode({
              'estado': 'ERROR',
              'mensaje': 'Acceso denegado: correo o contraseña incorrectos.'
            }),
            401)));
    await tester.pumpWidget(NutriCampusApp(api: api));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'ana@unap.edu.pe');
    await tester.enterText(find.byType(TextFormField).at(1), 'mala');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Acceso denegado'), findsWidgets);
    expect(find.text('Menú del día'), findsNothing);
  });

  testWidgets('Cuenta sin verificar: pide el código y luego inicia sesión',
      (tester) async {
    _pantallaCelular(tester);
    SharedPreferences.setMockInitialValues({});
    final rutas = <String>[];
    final api = ApiClient(cliente: MockClient((req) async {
      final ruta = req.url.path;
      rutas.add(ruta.split('/').last);
      if (ruta.endsWith('/login')) {
        return http.Response(
            jsonEncode({
              'estado': 'ERROR',
              'verificacion_pendiente': true,
              'mensaje': 'Debe verificar su correo institucional.'
            }),
            403);
      }
      if (ruta.endsWith('/resend-code')) {
        return http.Response(jsonEncode({'estado': 'OK'}), 200);
      }
      if (ruta.endsWith('/verify-email')) {
        final cuerpo = jsonDecode(req.body) as Map<String, dynamic>;
        if (cuerpo['codigo'] != '123456') {
          return http.Response(
              jsonEncode({'estado': 'ERROR', 'mensaje': 'Código incorrecto.'}),
              422);
        }
        return http.Response(
            jsonEncode({
              'estado': 'OK',
              'token': '2|xyz',
              'usuario': {
                'id': 2,
                'nombre_completo': 'Luis Mamani',
                'correo': '2023@est.unap.edu.pe',
                'rol': 'Estudiante'
              }
            }),
            200);
      }
      if (ruta.endsWith('/menus')) {
        return http.Response(jsonEncode({'estado': 'OK', 'menus': []}), 200);
      }
      if (ruta.endsWith('/historial')) {
        return http.Response(jsonEncode({'estado': 'OK', 'analisis': []}), 200);
      }
      return http.Response('{}', 404);
    }));

    Future<void> esperar() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(NutriCampusApp(api: api));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField).at(0), '2023@est.unap.edu.pe');
    await tester.enterText(find.byType(TextFormField).at(1), 'Secreta2026');
    await tester.tap(find.text('Iniciar sesión'));
    await esperar();

    expect(find.text('Verifica tu correo'), findsOneWidget);
    expect(rutas, contains('resend-code'));

    await tester.enterText(find.byType(TextField).last, '111111');
    await esperar();
    expect(find.textContaining('Código incorrecto'), findsWidgets);
    expect(find.text('Verifica tu correo'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '123456');
    await esperar();
    expect(find.text('Verifica tu correo'), findsNothing);
    expect(find.text('Menú del día'), findsOneWidget);
  });
}
