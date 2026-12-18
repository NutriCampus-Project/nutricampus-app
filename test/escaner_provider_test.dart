import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutri_campus/core/api_client.dart';
import 'package:nutri_campus/geolocalizacion/zona_campus.dart';
import 'package:nutri_campus/providers/escaner_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _analisis() => {
      'id': 7,
      'fecha': '2026-12-11T12:30:00-05:00',
      'imagen_url': 'http://10.0.2.2:8000/storage/analisis/1/a.jpg',
      'calorias': 431,
      'proteinas': 30,
      'carbohidratos': 45,
      'proveedor_ia': 'gemini',
      'tiempo_ms': 2300,
      'alimentos': [
        {'nombre': 'Arroz blanco', 'porcion': '150 g', 'calorias': 195, 'proteinas': 4, 'carbohidratos': 42},
        {'nombre': 'Trucha frita', 'porcion': '120 g', 'calorias': 236, 'proteinas': 26, 'carbohidratos': 3},
      ],
    };

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('P08/P09: envía la foto con las coordenadas y recibe el reporte', () async {
    late http.BaseRequest enviada;
    final api = ApiClient(cliente: MockClient((req) async {
      enviada = req;
      return http.Response.bytes(
          utf8.encode(jsonEncode({'estado': 'OK', 'analisis': _analisis()})), 201);
    }));
    final p = EscanerProvider(api);

    final r = await p.analizar(
        bytes: [1, 2, 3], nombreArchivo: 'plato.jpg', latitud: -15.824, longitud: -70.0159);

    expect(enviada.url.path, endsWith('/analisis'));
    expect(enviada.method, 'POST');
    expect(r, isNotNull);
    expect(r!.calorias, 431);
    expect(r.proteinas, 30);
    expect(r.carbohidratos, 45);
    expect(r.alimentos.first.nombre, 'Arroz blanco');
    expect(p.etapa, EtapaEscaner.listo);
    // RF10: el análisis queda en el historial local
    expect(p.historial.first.id, 7);
  });

  test('P06: el servidor rechaza una ubicación fuera del campus', () async {
    final api = ApiClient(
        cliente: MockClient((_) async => http.Response(
            jsonEncode({
              'estado': 'FUERA_DEL_CAMPUS',
              'mensaje': 'El escáner nutricional solo está disponible dentro del campus de la UNA Puno.'
            }),
            403)));
    final p = EscanerProvider(api);
    final r = await p.analizar(bytes: [1], nombreArchivo: 'x.jpg', latitud: -15.84, longitud: -70.017);

    expect(r, isNull);
    expect(p.etapa, EtapaEscaner.error);
    expect(p.estadoError, 'FUERA_DEL_CAMPUS');
  });

  test('Sin conexión se usa el polígono del campus incluido en la app', () async {
    final api = ApiClient(cliente: MockClient((_) async => throw http.ClientException('sin red')));
    final zona = await EscanerProvider(api).zona();
    expect(zona.vertices.length, ZonaCampus.unaPuno.vertices.length);
    expect(zona.permiteUbicacion(-15.824007, -70.015913), isTrue);
  });

  test('La zona se descarga de la API', () async {
    final api = ApiClient(
        cliente: MockClient((_) async => http.Response(
            jsonEncode({
              'estado': 'OK',
              'zona': {
                'margen_metros': 20,
                'vertices': [
                  {'lat': -15.0, 'lng': -70.0},
                  {'lat': -15.0, 'lng': -69.0},
                  {'lat': -16.0, 'lng': -69.0},
                ]
              }
            }),
            200)));
    final zona = await EscanerProvider(api).zona();
    expect(zona.vertices.length, 3);
    expect(zona.margenMetros, 20);
  });

  test('P10: historial y resumen del día', () async {
    final api = ApiClient(
        cliente: MockClient((_) async => http.Response.bytes(
            utf8.encode(jsonEncode({
              'estado': 'OK',
              'resumen_hoy': {'cantidad': 1, 'calorias': 431, 'proteinas': 30, 'carbohidratos': 45},
              'analisis': [_analisis()],
            })),
            200)));
    final p = EscanerProvider(api);
    await p.cargarHistorial();
    expect(p.historial, hasLength(1));
    expect(p.resumenHoy.calorias, 431);
    expect(p.errorHistorial, isNull);
  });

  group('API con contrato de nutricampus-api', () {
    test('si /analisis no existe usa /escaneos y lee el reporte', () async {
      final rutas = <String>[];
      final api = ApiClient(cliente: MockClient((req) async {
        rutas.add(req.url.path);
        if (req.url.path.endsWith('/analisis')) {
          return http.Response('{"message":"Not Found"}', 404);
        }
        return http.Response(
            jsonEncode({
              'estado': 'OK',
              'analisis_id': 12,
              'reporte': {
                'proveedor': 'motor-vision-unap',
                'calorias_kcal': 528.1,
                'proteinas_g': 36.7,
                'carbohidratos_g': 54,
                'alimentos': [
                  {'nombre': 'trucha_frita', 'porcion_g': 150, 'calorias_kcal': 285, 'proteinas_g': 31.5, 'carbohidratos_g': 0}
                ]
              }
            }),
            200);
      }));
      final p = EscanerProvider(api);
      final r = await p.analizar(
          bytes: [1, 2, 3], nombreArchivo: 'plato.jpg', latitud: -15.82, longitud: -70.01);
      expect(rutas.last, endsWith('/escaneos'));
      expect(r!.id, 12);
      expect(r.calorias, closeTo(528.1, 0.01));
      expect(r.alimentos.single.nombre, 'Trucha frita');
      expect(r.alimentos.single.porcion, '150 g');
      expect(p.etapa, EtapaEscaner.listo);
    });

    test('historial con la clave "historial" y zona desde /zonas-campus', () async {
      final hoy = DateTime.now().toIso8601String();
      final api = ApiClient(cliente: MockClient((req) async {
        final ruta = req.url.path;
        if (ruta.endsWith('/zona-campus')) return http.Response('{}', 404);
        if (ruta.endsWith('/zonas-campus')) {
          return http.Response(
              jsonEncode({
                'estado': 'OK',
                'zona': {
                  'poligono': [
                    {'lat': -15.8265, 'lng': -70.0200},
                    {'lat': -15.8265, 'lng': -70.0135},
                    {'lat': -15.8215, 'lng': -70.0135},
                  ],
                  'margen_error_m': 20
                }
              }),
              200);
        }
        return http.Response(
            jsonEncode({
              'estado': 'OK',
              'historial': [
                {'id': 3, 'proveedor': 'x', 'calorias_kcal': 400, 'proteinas_g': 20, 'carbohidratos_g': 50, 'alimentos': [], 'created_at': hoy}
              ]
            }),
            200);
      }));
      final p = EscanerProvider(api);
      await p.cargarHistorial();
      expect(p.errorHistorial, isNull);
      expect(p.historial.single.calorias, 400);
      expect(p.resumenHoy.cantidad, 1);
      final z = await p.zona();
      expect(z.vertices.length, 3);
      expect(z.margenMetros, 20);
    });

    test('una respuesta inesperada no deja el historial cargando', () async {
      final api = ApiClient(cliente: MockClient((_) async =>
          http.Response(jsonEncode({'estado': 'OK', 'analisis': 'raro'}), 200)));
      final p = EscanerProvider(api);
      await p.cargarHistorial();
      expect(p.cargandoHistorial, isFalse);
      expect(p.errorHistorial, isNotNull);
    });
  });

  group('Interruptor de GPS de la API', () {
    test('geofence_activo=false: no exige estar en el campus', () async {
      final api = ApiClient(cliente: MockClient((req) async => http.Response(
          jsonEncode({'estado': 'OK', 'dentro_campus': true, 'geofence_activo': false}), 200)));
      expect(await EscanerProvider(api).gpsObligatorio(), isFalse);
    });

    test('geofence_activo=true o API sin el campo: exige GPS', () async {
      final activa = ApiClient(cliente: MockClient((req) async => http.Response(
          jsonEncode({'estado': 'OK', 'dentro_campus': false, 'geofence_activo': true}), 200)));
      expect(await EscanerProvider(activa).gpsObligatorio(), isTrue);
      final antigua = ApiClient(cliente: MockClient((req) async =>
          http.Response('{"message":"Not Found"}', 404)));
      expect(await EscanerProvider(antigua).gpsObligatorio(), isTrue);
    });

    test('lee todas las zonas activas', () async {
      final api = ApiClient(cliente: MockClient((req) async {
        if (req.url.path.endsWith('/zona-campus')) return http.Response('{}', 404);
        Map<String, dynamic> z(int id, double lat) => {
              'id': id,
              'poligono': [
                {'lat': lat, 'lng': -70.02},
                {'lat': lat, 'lng': -70.01},
                {'lat': lat + 0.005, 'lng': -70.01},
              ],
              'margen_error_m': 15,
              'activa': true,
            };
        return http.Response(
            jsonEncode({'estado': 'OK', 'zona': z(1, -15.83), 'zonas': [z(1, -15.83), z(2, -15.70)]}), 200);
      }));
      final p = EscanerProvider(api);
      await p.zona();
      expect(p.zonasExtra.length, 1);
    });

    test('sin coordenadas no se envían latitud ni longitud', () async {
      late String cuerpo;
      final api = ApiClient(cliente: MockClient((req) async {
        cuerpo = req.body;
        return http.Response.bytes(
            utf8.encode(jsonEncode({'estado': 'OK', 'analisis': _analisis()})), 201);
      }));
      await EscanerProvider(api).analizar(bytes: [1], nombreArchivo: 'p.jpg');
      expect(cuerpo, isNot(contains('name="latitud"')));
    });
  });
}
