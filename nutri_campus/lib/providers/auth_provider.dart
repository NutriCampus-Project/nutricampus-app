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

  /// Correo que se registró pero aún no confirma su código de 6 dígitos.
  String? correoPorVerificar;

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
    } catch (_) {
      // Respuesta inesperada: nunca quedarse en la pantalla de carga.
      await api.guardarToken(null);
      estado = EstadoSesion.sinSesion;
    }
    notifyListeners();
  }

  Future<bool> login(String correo, String password) => _ejecutar(() async {
    correoPorVerificar = null;
    try {
      final r = await api.post('/login', {
        'correo': correo.trim().toLowerCase(),
        'password': password,
      });
      await _abrirSesion(r);
    } on ApiException catch (e) {
      // Cuenta creada pero sin verificar: la pantalla de login abrirá la
      // de verificación.
      if (e.cuerpo?['verificacion_pendiente'] == true) {
        correoPorVerificar = correo.trim().toLowerCase();
      }
      rethrow;
    }
  });

  Future<bool> registrar({
    required String nombres,
    required String apellidos,
    required String correo,
    required String rol,
    required String password,
    String? codigoEncargado,
  }) => _ejecutar(() async {
    final r = await api.post('/register', {
      'nombres': nombres.trim(),
      'apellidos': apellidos.trim(),
      'correo': correo.trim().toLowerCase(),
      'rol': rol,
      'password': password,
      if (codigoEncargado != null && codigoEncargado.trim().isNotEmpty)
        'codigo_encargado': codigoEncargado.trim(),
    });
    if (r['token'] == null) {
      // La API envió un código al correo: falta verificarlo.
      correoPorVerificar = correo.trim().toLowerCase();
      return;
    }
    correoPorVerificar = null;
    await _abrirSesion(r);
  });

  /// Confirma el código de 6 dígitos enviado al correo e inicia sesión.
  Future<bool> verificarCodigo(String correo, String codigo) =>
      _ejecutar(() async {
        final r = await api.post('/verify-email', {
          'correo': correo,
          'codigo': codigo,
        });
        correoPorVerificar = null;
        if (r['token'] == null) {
          throw ApiException(
            'Correo verificado. Ahora inicia sesión con tu contraseña.',
          );
        }
        await _abrirSesion(r);
      });

  /// Pide a la API un código nuevo.
  Future<bool> reenviarCodigo(String correo) => _ejecutar(() async {
    await api.post('/resend-code', {'correo': correo});
  });

  // ---------------- Contraseña olvidada ----------------

  /// Pide a la API un código para cambiar la contraseña.
  Future<bool> olvideContrasena(String correo) => _ejecutar(() async {
    await api.post('/forgot-password', {'correo': correo.trim().toLowerCase()});
  });

  /// Cambia la contraseña con el código del correo e inicia sesión.
  Future<bool> restablecerContrasena({
    required String correo,
    required String codigo,
    required String password,
  }) => _ejecutar(() async {
    final r = await api.post('/reset-password', {
      'correo': correo.trim().toLowerCase(),
      'codigo': codigo,
      'password': password,
    });
    if (r['token'] == null) {
      throw ApiException(
        'Contraseña actualizada. Ahora inicia sesión con la nueva.',
      );
    }
    await _abrirSesion(r);
  });

  // ---------------- Cuenta ----------------

  Future<bool> actualizarPerfil(String nombres, String apellidos) =>
      _ejecutar(() async {
        final r = await api.put('/me', {
          'nombres': nombres.trim(),
          'apellidos': apellidos.trim(),
        });
        if (r['usuario'] is Map<String, dynamic>) {
          final nuevo = Usuario.fromJson(r['usuario']);
          // Se respeta cómo escribió nombres y apellidos.
          usuario = Usuario(
            id: nuevo.id,
            nombres: nombres.trim(),
            apellidos: apellidos.trim(),
            correo: nuevo.correo,
            rol: nuevo.rol,
          );
        }
      });

  Future<bool> cambiarContrasena(String actual, String nueva) =>
      _ejecutar(() async {
        await api.put('/me/password', {
          'password_actual': actual,
          'password': nueva,
        });
      });

  /// Elimina la cuenta y todos sus datos en el servidor.
  Future<bool> eliminarCuenta(String password) async {
    final ok = await _ejecutar(() async {
      await api.deleteConCuerpo('/me', {'password': password});
    });
    if (ok) {
      await api.guardarToken(null);
      usuario = null;
      estado = EstadoSesion.sinSesion;
      notifyListeners();
    }
    return ok;
  }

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
    } catch (_) {
      error = 'La respuesta del servidor no es válida. Inténtalo nuevamente.';
      return false;
    } finally {
      ocupado = false;
      notifyListeners();
    }
  }
}
