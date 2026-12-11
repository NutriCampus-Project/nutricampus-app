import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nutri_campus/core/api_client.dart';
import 'package:nutri_campus/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('Sin sesión se muestra la pantalla de inicio de sesión',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final api = ApiClient(cliente: MockClient((_) async => http.Response('{}', 200)));
    await tester.pumpWidget(NutriCampusApp(api: api));
    await tester.pumpAndSettle();

    expect(find.text('NutriCampus'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Crear una cuenta'), findsOneWidget);
  });

  testWidgets('P02/P04: login correcto abre el menú del día', (tester) async {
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
    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.text('Trucha frita'), findsOneWidget);
    // RNF05: el escáner está a un toque desde la pantalla principal.
    expect(find.text('Escanear alimento'), findsOneWidget);
  });

  testWidgets('P02: credenciales incorrectas muestran el mensaje de error',
      (tester) async {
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
}
