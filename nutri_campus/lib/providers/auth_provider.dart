import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/usuario.dart';

enum EstadoSesion { cargando, sinSesion, autenticado }

/// Estado de la sesión (patrón Observer: las pantallas se redibujan al cambiar).
/// RF01 (registro) y RF02 (inicio de sesión).
class AuthProvider extends ChangeNotifier {
  final ApiClient api;

  AuthProvider(this.api) {
    api.onSesionExpirada = _expirar;
  }

  EstadoSesion estado = EstadoSesion.cargando;
  Usuario? usuario;
  bool ocupado = false;
  String? error;

  Future<void> iniciar() async {
    await api.cargar();
    if (!api.tieneToken) {
      estado = EstadoSesion.sinSesion;
      notifyListeners();
      return;
    }
    try {
      final r = await api.get('/me');
      usuario = Usuario.fromJson(r['usuario']);
      estado = EstadoSesion.autenticado;
    } on ApiException catch (e) {
      if (e.noAutorizado) await api.guardarToken(null);
      // Sin conexión: se pide iniciar sesión nuevamente.
      estado = EstadoSesion.sinSesion;
    }
    notifyListeners();
  }

  Future<bool> login(String correo, String password) => _ejecutar(() async {
        final r = await api.post('/login', {
          'correo': correo.trim().toLowerCase(),
          'password': password,
        });
        await _abrirSesion(r);
      });

  Future<bool> registrar({
    required String nombres,
    required String apellidos,
    required String correo,
    required String rol,
    required String password,
  }) =>
      _ejecutar(() async {
        final r = await api.post('/register', {
          'nombres': nombres.trim(),
          'apellidos': apellidos.trim(),
          'correo': correo.trim().toLowerCase(),
          'rol': rol,
          'password': password,
        });
        await _abrirSesion(r);
      });

  Future<void> logout() async {
    try {
      await api.post('/logout');
    } on ApiException {
      // aunque falle la red, se cierra la sesión local
    }
    await api.guardarToken(null);
    usuario = null;
    estado = EstadoSesion.sinSesion;
    notifyListeners();
  }

  Future<void> _abrirSesion(Map<String, dynamic> r) async {
    await api.guardarToken(r['token'] as String);
    usuario = Usuario.fromJson(r['usuario']);
    estado = EstadoSesion.autenticado;
  }

  void _expirar() {
    api.guardarToken(null);
    usuario = null;
    estado = EstadoSesion.sinSesion;
    error = 'Tu sesión expiró. Inicia sesión nuevamente.';
    notifyListeners();
  }

  Future<bool> _ejecutar(Future<void> Function() accion) async {
    ocupado = true;
    error = null;
    notifyListeners();
    try {
      await accion();
      return true;
    } on ApiException catch (e) {
      error = e.mensaje;
      return false;
    } finally {
      ocupado = false;
      notifyListeners();
    }
  }
}
