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

  /// Otras zonas activas que envía la API (además de la principal).
  List<ZonaCampus> zonasExtra = [];

  static ZonaCampus _leerZona(Map<String, dynamic> z) {
    final puntos = (z['vertices'] ?? z['poligono']) as List;
    return ZonaCampus(
      vertices: puntos
          .map(
            (v) => PuntoGeo(
              (v['lat'] as num).toDouble(),
              (v['lng'] as num).toDouble(),
            ),
          )
          .toList(),
      margenMetros:
          ((z['margen_metros'] ?? z['margen_error_m']) as num?)?.toDouble() ??
          15,
    );
  }

  /// Polígono del campus. Se descarga de la API (tabla zonas_campus) y, si no
  /// hay conexión, se usa el polígono incluido en la app.
  Future<ZonaCampus> zona() async {
    if (_zona != null) return _zona!;
    try {
      Map<String, dynamic> r;
      try {
        r = await api.get('/zona-campus');
      } on ApiException catch (e) {
        if (e.codigo != 404) rethrow;
        r = await api.get('/zonas-campus');
      }
      _zona = _leerZona(r['zona'] as Map<String, dynamic>);
      final principalId = (r['zona'] as Map)['id'];
      zonasExtra = ((r['zonas'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .where((z) => z['id'] == null || z['id'] != principalId)
          .where((z) => z['activa'] != false)
          .map(_leerZona)
          .toList();
    } catch (_) {
      _zona = ZonaCampus.unaPuno;
    }
    return _zona!;
  }

  bool? _gpsObligatorio;
  DateTime? _gpsConsultado;

  /// ¿El servidor exige estar dentro del campus para escanear?
  /// La API nueva tiene un interruptor (NUTRICAMPUS_CAMPUS_GEOFENCE_ENABLED)
  /// y lo informa en `geofence_activo`. Si la API no lo informa o no responde,
  /// se mantiene la validación por GPS.
  Future<bool> gpsObligatorio() async {
    final vigente =
        _gpsConsultado != null &&
        DateTime.now().difference(_gpsConsultado!) < const Duration(minutes: 5);
    if (_gpsObligatorio != null && vigente) return _gpsObligatorio!;
    try {
      final centro = ZonaCampus.unaPuno.vertices.first;
      final r = await api.post('/zonas-campus/validar', {
        'latitud': centro.lat,
        'longitud': centro.lng,
      });
      _gpsObligatorio = r['geofence_activo'] != false;
      _gpsConsultado = DateTime.now();
    } catch (_) {
      return _gpsObligatorio ?? true;
    }
    return _gpsObligatorio!;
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
    double? latitud,
    double? longitud,
  }) async {
    etapa = EtapaEscaner.analizando;
    error = null;
    estadoError = null;
    resultado = null;
    notifyListeners();
    final reloj = Stopwatch()..start();
    try {
      final campos = {
        if (latitud != null) 'latitud': '$latitud',
        if (longitud != null) 'longitud': '$longitud',
      };
      Map<String, dynamic> r;
      try {
        r = await api.subirImagen(
          '/analisis',
          bytes: bytes,
          nombreArchivo: nombreArchivo,
          campos: campos,
        );
      } on ApiException catch (e) {
        if (e.codigo != 404 && e.codigo != 405) rethrow;
        // Versión de la API con POST /escaneos (campo "foto").
        r = await api.subirImagen(
          '/escaneos',
          bytes: bytes,
          nombreArchivo: nombreArchivo,
          campoArchivo: 'foto',
          campos: {
            ...campos,
            'archivo': nombreArchivo,
            'tamano_kb': '${(bytes.length / 1024).ceil()}',
          },
        );
      }
      final datos = r['analisis'] is Map<String, dynamic>
          ? r['analisis'] as Map<String, dynamic>
          : {
              ...(r['reporte'] as Map<String, dynamic>),
              'id': r['analisis_id'] ?? 0,
              'imagen_url': r['imagen_url'],
              'fecha': r['fecha'],
            };
      resultado = AnalisisNutricional.fromJson(datos);
      etapa = EtapaEscaner.listo;
      historial.insert(0, resultado!);
      _actualizarResumen(resultado!);
      return resultado;
    } on ApiException catch (e) {
      error = e.mensaje;
      estadoError = e.estado;
      etapa = EtapaEscaner.error;
      return null;
    } catch (_) {
      error = 'La respuesta del servidor no es válida. Inténtalo nuevamente.';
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
      final r = await api.get(
        '/historial',
        query: {'por_pagina': '50', 'limite': '50'},
      );
      final lista = (r['analisis'] ?? r['historial']) as List? ?? [];
      historial = lista
          .map((a) => AnalisisNutricional.fromJson(a as Map<String, dynamic>))
          .toList();
      resumenHoy = r['resumen_hoy'] is Map<String, dynamic>
          ? ResumenDia.fromJson(r['resumen_hoy'])
          : _resumenLocal();
    } on ApiException catch (e) {
      errorHistorial = e.mensaje;
    } catch (_) {
      errorHistorial = 'No se pudo leer tu historial. Inténtalo nuevamente.';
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

  /// Resumen de hoy calculado con el historial (si la API no lo envía).
  ResumenDia _resumenLocal() {
    final hoy = DateTime.now();
    var r = const ResumenDia();
    for (final a in historial) {
      if (a.fecha.year == hoy.year &&
          a.fecha.month == hoy.month &&
          a.fecha.day == hoy.day) {
        r = ResumenDia(
          cantidad: r.cantidad + 1,
          calorias: r.calorias + a.calorias,
          proteinas: r.proteinas + a.proteinas,
          carbohidratos: r.carbohidratos + a.carbohidratos,
        );
      }
    }
    return r;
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
