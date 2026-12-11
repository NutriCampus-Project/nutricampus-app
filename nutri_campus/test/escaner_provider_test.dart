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
}
