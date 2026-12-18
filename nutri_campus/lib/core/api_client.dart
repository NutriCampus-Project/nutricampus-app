import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'app_config.dart';

/// Error devuelto por la API o por la red, con un mensaje listo para mostrar.
class ApiException implements Exception {
  final String mensaje;
  final int? codigo;
  final String? estado;
  final Map<String, dynamic>? cuerpo;

  ApiException(this.mensaje, {this.codigo, this.estado, this.cuerpo});

  bool get noAutorizado => codigo == 401;

  @override
  String toString() => mensaje;
}

/// Tiempo de una solicitud a la API (evidencia de RNF01, RNF02 y RNF07).
class MedicionApi {
  final String metodo;
  final String ruta;
  final int? codigo;
  final Duration duracion;
  final double? servidorMs;
  final DateTime fecha;

  const MedicionApi({
    required this.metodo,
    required this.ruta,
    required this.codigo,
    required this.duracion,
    required this.servidorMs,
    required this.fecha,
  });

  bool get exitosa => codigo != null && codigo! >= 200 && codigo! < 300;
}

/// Cliente HTTP (componente ApiClient del diseño): envía las peticiones a la
/// API REST con el token Bearer de Sanctum y traduce las respuestas JSON.
class ApiClient {
  static const _claveToken = 'token_sesion';

  final http.Client _http;
  String? _token;

  /// Últimas solicitudes con su duración (pantalla de diagnóstico).
  final List<MedicionApi> mediciones = [];
  final String _baseUrl = AppConfig.urlPorDefecto;

  /// Se invoca cuando la API responde 401 (token vencido o revocado).
  void Function()? onSesionExpirada;

  ApiClient({http.Client? cliente}) : _http = cliente ?? http.Client();

  String get baseUrl => _baseUrl;
  bool get tieneToken => _token != null;

  Future<void> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_claveToken);
    // Limpia la URL personalizada que guardaban versiones anteriores.
    await AppConfig.limpiarUrlAntigua();
  }

  Future<void> guardarToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_claveToken);
    } else {
      await prefs.setString(_claveToken, token);
    }
  }

  Map<String, String> get _cabeceras => {
    'Accept': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Uri _uri(String ruta, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$ruta').replace(queryParameters: query);

  Future<Map<String, dynamic>> get(String ruta, {Map<String, String>? query}) =>
      _enviar(
        () => _http.get(_uri(ruta, query), headers: _cabeceras),
        metodo: 'GET',
        ruta: ruta,
      );

  Future<Map<String, dynamic>> post(String ruta, [Object? cuerpo]) => _enviar(
    () => _http.post(
      _uri(ruta),
      headers: {..._cabeceras, 'Content-Type': 'application/json'},
      body: jsonEncode(cuerpo ?? {}),
    ),
    metodo: 'POST',
    ruta: ruta,
  );

  Future<Map<String, dynamic>> put(String ruta, Object cuerpo) => _enviar(
    () => _http.put(
      _uri(ruta),
      headers: {..._cabeceras, 'Content-Type': 'application/json'},
      body: jsonEncode(cuerpo),
    ),
    metodo: 'PUT',
    ruta: ruta,
  );

  Future<Map<String, dynamic>> deleteConCuerpo(String ruta, Object cuerpo) =>
      _enviar(
        () => _http.delete(
          _uri(ruta),
          headers: {..._cabeceras, 'Content-Type': 'application/json'},
          body: jsonEncode(cuerpo),
        ),
        metodo: 'DELETE',
        ruta: ruta,
      );

  Future<Map<String, dynamic>> delete(String ruta) => _enviar(
    () => _http.delete(_uri(ruta), headers: _cabeceras),
    metodo: 'DELETE',
    ruta: ruta,
  );

  /// Envío multipart de la fotografía del alimento (RF08).
  Future<Map<String, dynamic>> subirImagen(
    String ruta, {
    required List<int> bytes,
    required String nombreArchivo,
    required Map<String, String> campos,
    String campoArchivo = 'imagen',
  }) {
    return _enviar(
      () async {
        final req = http.MultipartRequest('POST', _uri(ruta))
          ..headers.addAll(_cabeceras)
          ..fields.addAll(campos)
          ..files.add(
            http.MultipartFile.fromBytes(
              campoArchivo,
              bytes,
              filename: nombreArchivo,
            ),
          );
        return http.Response.fromStream(await _http.send(req));
      },
      timeout: const Duration(seconds: 45),
      metodo: 'POST',
      ruta: ruta,
    );
  }

  void _medir(String metodo, String ruta, int? codigo, Duration d, String? h) {
    mediciones.insert(
      0,
      MedicionApi(
        metodo: metodo,
        ruta: ruta,
        codigo: codigo,
        duracion: d,
        servidorMs: double.tryParse(h ?? ''),
        fecha: DateTime.now(),
      ),
    );
    if (mediciones.length > 50) mediciones.removeLast();
  }

  Future<Map<String, dynamic>> _enviar(
    Future<http.Response> Function() peticion, {
    Duration timeout = const Duration(seconds: 15),
    String metodo = 'GET',
    String ruta = '',
  }) async {
    http.Response r;
    final reloj = Stopwatch()..start();
    try {
      r = await peticion().timeout(timeout);
      _medir(
        metodo,
        ruta,
        r.statusCode,
        reloj.elapsed,
        r.headers['x-response-time-ms'],
      );
    } on TimeoutException {
      _medir(metodo, ruta, null, reloj.elapsed, null);
      throw ApiException(
        'El servidor tardó demasiado en responder. Revisa tu conexión.',
      );
    } on SocketException {
      _medir(metodo, ruta, null, reloj.elapsed, null);
      throw ApiException(
        'No se pudo conectar con el servidor. Revisa tu conexión a internet.',
      );
    } on http.ClientException {
      _medir(metodo, ruta, null, reloj.elapsed, null);
      throw ApiException(
        'No se pudo conectar con el servidor. Revisa tu conexión a internet.',
      );
    } on Exception {
      _medir(metodo, ruta, null, reloj.elapsed, null);
      // Certificados, DNS u otros fallos de red: nunca dejar la app cargando.
      throw ApiException(
        'No se pudo conectar con el servidor. Inténtalo nuevamente.',
      );
    }

    Map<String, dynamic> json = {};
    if (r.body.isNotEmpty) {
      try {
        String texto;
        try {
          texto = utf8.decode(r.bodyBytes);
        } on FormatException {
          texto = r.body;
        }
        final decod = jsonDecode(texto);
        if (decod is Map<String, dynamic>) json = decod;
      } on FormatException {
        // respuesta no JSON (por ejemplo, una página de error HTML)
      }
    }

    if (r.statusCode >= 200 && r.statusCode < 300) return json;

    if (r.statusCode == 401 && _token != null) {
      onSesionExpirada?.call();
    }
    throw ApiException(
      (json['mensaje'] ??
              json['message'] ??
              'Error del servidor (${r.statusCode}).')
          .toString(),
      codigo: r.statusCode,
      estado: json['estado']?.toString(),
      cuerpo: json,
    );
  }
}
