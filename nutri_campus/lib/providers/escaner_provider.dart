import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../geolocalizacion/zona_campus.dart';
import '../models/analisis.dart';

enum EtapaEscaner { inactivo, analizando, listo, error }

/// Estado del escáner nutricional (RF07 a RF09) y del historial (RF10).
/// Las pantallas observan este provider y se actualizan cuando llega el
/// resultado de la IA (patrón Observer).
class EscanerProvider extends ChangeNotifier {
  final ApiClient api;
  EscanerProvider(this.api);

  // ---------------- Zona del campus ----------------
  ZonaCampus? _zona;

  /// Polígono del campus. Se descarga de la API (tabla zonas_campus) y, si no
  /// hay conexión, se usa el polígono incluido en la app.
  Future<ZonaCampus> zona() async {
    if (_zona != null) return _zona!;
    try {
      final r = await api.get('/zona-campus');
      final z = r['zona'] as Map<String, dynamic>;
      _zona = ZonaCampus(
        vertices: (z['vertices'] as List)
            .map((v) => PuntoGeo(
                (v['lat'] as num).toDouble(), (v['lng'] as num).toDouble()))
            .toList(),
        margenMetros: (z['margen_metros'] as num?)?.toDouble() ?? 15,
      );
    } on ApiException {
      _zona = ZonaCampus.unaPuno;
    }
    return _zona!;
  }

  // ---------------- Análisis ----------------
  EtapaEscaner etapa = EtapaEscaner.inactivo;
  AnalisisNutricional? resultado;
  String? error;
  String? estadoError;
  Duration? duracion; // evidencia de RNF02

  Future<AnalisisNutricional?> analizar({
    required List<int> bytes,
    required String nombreArchivo,
    required double latitud,
    required double longitud,
  }) async {
    etapa = EtapaEscaner.analizando;
    error = null;
    estadoError = null;
    resultado = null;
    notifyListeners();
    final reloj = Stopwatch()..start();
    try {
      final r = await api.subirImagen(
        '/analisis',
        bytes: bytes,
        nombreArchivo: nombreArchivo,
        campos: {'latitud': '$latitud', 'longitud': '$longitud'},
      );
      resultado = AnalisisNutricional.fromJson(r['analisis']);
      etapa = EtapaEscaner.listo;
      historial.insert(0, resultado!);
      _actualizarResumen(resultado!);
      return resultado;
    } on ApiException catch (e) {
      error = e.mensaje;
      estadoError = e.estado;
      etapa = EtapaEscaner.error;
      return null;
    } finally {
      duracion = reloj.elapsed;
      notifyListeners();
    }
  }

  void reiniciar() {
    etapa = EtapaEscaner.inactivo;
    resultado = null;
    error = null;
    notifyListeners();
  }

  // ---------------- Historial (RF10) ----------------
  List<AnalisisNutricional> historial = [];
  ResumenDia resumenHoy = const ResumenDia();
  bool cargandoHistorial = false;
  String? errorHistorial;

  Future<void> cargarHistorial() async {
    cargandoHistorial = true;
    errorHistorial = null;
    notifyListeners();
    try {
      final r = await api.get('/historial', query: {'por_pagina': '50'});
      historial = ((r['analisis'] as List?) ?? [])
          .map((a) => AnalisisNutricional.fromJson(a as Map<String, dynamic>))
          .toList();
      resumenHoy = ResumenDia.fromJson(r['resumen_hoy']);
    } on ApiException catch (e) {
      errorHistorial = e.mensaje;
    } finally {
      cargandoHistorial = false;
      notifyListeners();
    }
  }

  Future<String?> eliminar(AnalisisNutricional a) async {
    try {
      await api.delete('/historial/${a.id}');
      historial.removeWhere((x) => x.id == a.id);
      await cargarHistorial();
      return null;
    } on ApiException catch (e) {
      return e.mensaje;
    }
  }

  void _actualizarResumen(AnalisisNutricional a) {
    final hoy = DateTime.now();
    if (a.fecha.year == hoy.year &&
        a.fecha.month == hoy.month &&
        a.fecha.day == hoy.day) {
      resumenHoy = ResumenDia(
        cantidad: resumenHoy.cantidad + 1,
        calorias: resumenHoy.calorias + a.calorias,
        proteinas: resumenHoy.proteinas + a.proteinas,
        carbohidratos: resumenHoy.carbohidratos + a.carbohidratos,
      );
    }
  }

  /// Limpia los datos al cerrar sesión.
  void limpiar() {
    historial = [];
    resumenHoy = const ResumenDia();
    reiniciar();
  }
}
