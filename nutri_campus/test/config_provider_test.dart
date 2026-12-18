import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutri_campus/core/api_client.dart';
import 'package:nutri_campus/models/usuario.dart';
import 'package:nutri_campus/providers/config_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('solo existen los modos Estudiante y Encargado', () {
    expect(Usuario.roles, ['Estudiante', 'Encargado']);
  });

  group('meta y agua en el servidor', () {
    test('trae la meta del servidor y sube el agua del teléfono', () async {
      SharedPreferences.setMockInitialValues({'token_sesion': '1|t'});
      final enviados = <String, Map<String, dynamic>>{};
      final api = ApiClient(
        cliente: MockClient((req) async {
          final ruta = req.url.path.replaceFirst(RegExp(r'^.*/api'), '');
          if (req.method == 'PUT') {
            enviados[ruta] = jsonDecode(req.body) as Map<String, dynamic>;
            return http.Response(jsonEncode({'estado': 'OK'}), 200);
          }
          if (ruta == '/me/preferencias') {
            return http.Response(
              jsonEncode({
                'estado': 'OK',
                'preferencias': {'meta_kcal': 2400, 'meta_vasos_agua': 8},
              }),
              200,
            );
          }
          return http.Response(jsonEncode({'estado': 'OK', 'vasos': 1}), 200);
        }),
      );
      await api.cargar();
      final config = ConfigProvider(api: api);
      await config.cargar();
      await config.cambiarAgua(4);
      enviados.clear();

      await config.sincronizar();

      expect(config.metaCalorias, 2400);
      expect(config.vasosAgua, 4);
      expect(enviados['/agua']!['vasos'], 4);
    });

    test('los cambios se guardan en el servidor con sesión', () async {
      SharedPreferences.setMockInitialValues({'token_sesion': '1|t'});
      final enviados = <String, Map<String, dynamic>>{};
      final api = ApiClient(
        cliente: MockClient((req) async {
          final ruta = req.url.path.replaceFirst(RegExp(r'^.*/api'), '');
          enviados[ruta] = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'estado': 'OK'}), 200);
        }),
      );
      await api.cargar();
      final config = ConfigProvider(api: api);
      await config.cargar();

      await config.cambiarMeta(2100);
      await config.cambiarAgua(3);

      expect(enviados['/me/preferencias']!['meta_kcal'], 2100);
      expect(enviados['/agua']!['vasos'], 3);
    });

    test('una API sin estas rutas (404) no rompe nada', () async {
      SharedPreferences.setMockInitialValues({'token_sesion': '1|t'});
      final api = ApiClient(
        cliente: MockClient(
          (_) async => http.Response(jsonEncode({'mensaje': 'No'}), 404),
        ),
      );
      await api.cargar();
      final config = ConfigProvider(api: api);
      await config.cargar();
      await config.cambiarMeta(2200);
      await config.cambiarAgua(2);
      await config.sincronizar();

      expect(config.metaCalorias, 2200);
      expect(config.vasosAgua, 2);
    });

    test('sin sesión no llama al servidor', () async {
      SharedPreferences.setMockInitialValues({});
      var llamadas = 0;
      final api = ApiClient(
        cliente: MockClient((_) async {
          llamadas++;
          return http.Response('{}', 200);
        }),
      );
      await api.cargar();
      final config = ConfigProvider(api: api);
      await config.cargar();
      await config.cambiarAgua(5);
      await config.sincronizar();
      expect(llamadas, 0);
    });
  });

  test('el cliente registra el tiempo de cada solicitud', () async {
    SharedPreferences.setMockInitialValues({});
    final api = ApiClient(
      cliente: MockClient(
        (_) async => http.Response(
          jsonEncode({'estado': 'OK'}),
          200,
          headers: {'x-response-time-ms': '12.5'},
        ),
      ),
    );
    await api.get('/health');
    expect(api.mediciones, hasLength(1));
    expect(api.mediciones.first.ruta, '/health');
    expect(api.mediciones.first.exitosa, isTrue);
    expect(api.mediciones.first.servidorMs, 12.5);
  });
}
