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

/// Cliente HTTP (componente ApiClient del diseño): envía las peticiones a la
/// API REST con el token Bearer de Sanctum y traduce las respuestas JSON.
class ApiClient {
  static const _claveToken = 'token_sesion';

  final http.Client _http;
  String? _token;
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
      _enviar(() => _http.get(_uri(ruta, query), headers: _cabeceras));

  Future<Map<String, dynamic>> post(String ruta, [Object? cuerpo]) => _enviar(
    () => _http.post(
      _uri(ruta),
      headers: {..._cabeceras, 'Content-Type': 'application/json'},
      body: jsonEncode(cuerpo ?? {}),
    ),
  );

  Future<Map<String, dynamic>> put(String ruta, Object cuerpo) => _enviar(
    () => _http.put(
      _uri(ruta),
      headers: {..._cabeceras, 'Content-Type': 'application/json'},
      body: jsonEncode(cuerpo),
    ),
  );

  Future<Map<String, dynamic>> deleteConCuerpo(String ruta, Object cuerpo) =>
      _enviar(
        () => _http.delete(
          _uri(ruta),
          headers: {..._cabeceras, 'Content-Type': 'application/json'},
          body: jsonEncode(cuerpo),
        ),
      );

  Future<Map<String, dynamic>> delete(String ruta) =>
      _enviar(() => _http.delete(_uri(ruta), headers: _cabeceras));

  /// Envío multipart de la fotografía del alimento (RF08).
  Future<Map<String, dynamic>> subirImagen(
    String ruta, {
    required List<int> bytes,
    required String nombreArchivo,
    required Map<String, String> campos,
    String campoArchivo = 'imagen',
  }) {
    return _enviar(() async {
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
    }, timeout: const Duration(seconds: 45));
  }

  Future<Map<String, dynamic>> _enviar(
    Future<http.Response> Function() peticion, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    http.Response r;
    try {
      r = await peticion().timeout(timeout);
    } on TimeoutException {
      throw ApiException(
        'El servidor tardó demasiado en responder. Revisa tu conexión.',
      );
    } on SocketException {
      throw ApiException(
        'No se pudo conectar con el servidor. Revisa tu conexión a internet.',
      );
    } on http.ClientException {
      throw ApiException(
        'No se pudo conectar con el servidor. Revisa tu conexión a internet.',
      );
    } on Exception {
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
