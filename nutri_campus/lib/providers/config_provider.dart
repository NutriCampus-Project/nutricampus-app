import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../core/notificaciones.dart';

/// Hora oficial del Perú (UTC-5, sin horario de verano).
DateTime ahoraPeru() =>
    DateTime.now().toUtc().subtract(const Duration(hours: 5));

/// Saludo según la hora de Lima: días (5 a 11), tardes (12 a 18) o noches.
String saludoSegunHora([DateTime? hora]) {
  final h = (hora ?? ahoraPeru()).hour;
  if (h >= 5 && h < 12) return 'Buenos días';
  if (h >= 12 && h < 19) return 'Buenas tardes';
  return 'Buenas noches';
}

/// Preferencias del usuario: tema, meta diaria de calorías, vasos de agua del
/// día y recordatorio del menú. Se guardan en el teléfono y, con la sesión
/// iniciada, la meta y el agua también se guardan en el servidor (RF17, RF18).
class ConfigProvider extends ChangeNotifier {
  /// Cliente de la API para sincronizar la meta y el agua (opcional).
  ApiClient? api;

  /// Recordatorio del menú; se puede reemplazar en las pruebas.
  NotificacionesMenu? notificaciones;

  ConfigProvider({this.api, this.notificaciones});

  static const _claveRecordatorio = 'pref_recordatorio_menu';
  static const _claveHoraRecordatorio = 'pref_hora_recordatorio';

  static const _claveTema = 'pref_tema';
  static const _claveMeta = 'pref_meta_kcal';
  static const _claveAgua = 'pref_agua';
  static const _claveAvatar = 'pref_avatar_';

  static const metaMinima = 1200;
  static const metaMaxima = 4000;
  static const metaAgua = 8;

  ThemeMode _modoTema = ThemeMode.system;
  int _metaCalorias = 2000;
  int _vasosAgua = 0;
  String _fechaAgua = '';
  final Map<String, int> _avatares = {};
  bool _recordatorio = false;
  int _minutosRecordatorio = 7 * 60; // 7:00 a. m.
  SharedPreferences? _prefs;

  ThemeMode get modoTema => _modoTema;
  int get metaCalorias => _metaCalorias;

  int get vasosAgua => _fechaAgua == _hoy() ? _vasosAgua : 0;
  bool get recordatorioMenu => _recordatorio;
  TimeOfDay get horaRecordatorio => TimeOfDay(
    hour: _minutosRecordatorio ~/ 60,
    minute: _minutosRecordatorio % 60,
  );

  static String _hoy() {
    final h = ahoraPeru();
    return '${h.year}-${h.month}-${h.day}';
  }

  static String _hoyIso() {
    final h = ahoraPeru();
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${h.year}-${dos(h.month)}-${dos(h.day)}';
  }

  Future<void> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    _modoTema = ThemeMode.values.firstWhere(
      (m) => m.name == prefs.getString(_claveTema),
      orElse: () => ThemeMode.system,
    );
    _metaCalorias = (prefs.getInt(_claveMeta) ?? 2000).clamp(
      metaMinima,
      metaMaxima,
    );
    final agua = prefs.getString(_claveAgua)?.split('|');
    if (agua != null && agua.length == 2) {
      _fechaAgua = agua[0];
      _vasosAgua = int.tryParse(agua[1]) ?? 0;
    }
    _recordatorio = prefs.getBool(_claveRecordatorio) ?? false;
    _minutosRecordatorio =
        prefs.getInt(_claveHoraRecordatorio) ?? _minutosRecordatorio;
    notifyListeners();
    if (_recordatorio) {
      await notificaciones?.programarDiario(
        horaRecordatorio.hour,
        horaRecordatorio.minute,
      );
    }
  }

  // ---------------- Sincronización con el servidor ----------------

  bool get _conSesion => api?.tieneToken ?? false;

  /// Trae la meta y el agua de hoy guardadas en el servidor. Si el servidor
  /// aún no tiene datos, sube los del teléfono. Una API antigua sin estas
  /// rutas (404) se ignora y todo sigue guardándose en el teléfono.
  Future<void> sincronizar() async {
    final cliente = api;
    if (cliente == null || !cliente.tieneToken) return;
    try {
      final r = await cliente.get('/me/preferencias');
      final meta = (r['preferencias'] as Map?)?['meta_kcal'];
      if (meta is num) {
        _metaCalorias = meta.toInt().clamp(metaMinima, metaMaxima);
        (await SharedPreferences.getInstance()).setInt(
          _claveMeta,
          _metaCalorias,
        );
      } else {
        await cliente.put('/me/preferencias', {'meta_kcal': _metaCalorias});
      }
    } catch (_) {
      // Sin conexión o API sin esta ruta: se usa la meta del teléfono.
    }
    try {
      final r = await cliente.get('/agua', query: {'fecha': _hoyIso()});
      final servidor = (r['vasos'] as num?)?.toInt() ?? 0;
      if (servidor > vasosAgua) {
        _fechaAgua = _hoy();
        _vasosAgua = servidor.clamp(0, 20);
        (await SharedPreferences.getInstance()).setString(
          _claveAgua,
          '$_fechaAgua|$_vasosAgua',
        );
      } else if (vasosAgua > servidor) {
        await cliente.put('/agua', {'fecha': _hoyIso(), 'vasos': vasosAgua});
      }
    } catch (_) {
      // Igual que arriba: el agua queda guardada en el teléfono.
    }
    notifyListeners();
  }

  Future<void> _subir(String ruta, Map<String, Object> cuerpo) async {
    if (!_conSesion) return;
    try {
      await api!.put(ruta, cuerpo);
    } catch (_) {
      // Se reintentará en la próxima sincronización.
    }
  }

  // ---------------- Recordatorio del menú ----------------

  Future<bool> cambiarRecordatorio(bool activo) async {
    if (activo) {
      final permitido = await notificaciones?.pedirPermiso() ?? false;
      if (!permitido) return false;
    }
    _recordatorio = activo;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_claveRecordatorio, activo);
    if (activo) {
      await notificaciones?.programarDiario(
        horaRecordatorio.hour,
        horaRecordatorio.minute,
      );
    } else {
      await notificaciones?.cancelarTodo();
    }
    return true;
  }

  Future<void> cambiarHoraRecordatorio(TimeOfDay hora) async {
    _minutosRecordatorio = hora.hour * 60 + hora.minute;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_claveHoraRecordatorio, _minutosRecordatorio);
    if (_recordatorio) {
      await notificaciones?.programarDiario(hora.hour, hora.minute);
    }
  }

  /// Con el menú de hoy descargado, el aviso de hoy muestra los platos.
  Future<void> avisarMenuDeHoy(Map<String, List<String>> platos) async {
    if (!_recordatorio) return;
    await notificaciones?.avisarMenuDeHoy(
      horaRecordatorio.hour,
      horaRecordatorio.minute,
      platos,
    );
  }

  Future<void> cambiarTema(ThemeMode modo) async {
    if (modo == _modoTema) return;
    _modoTema = modo;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveTema, modo.name);
  }

  Future<void> cambiarMeta(int kcal) async {
    _metaCalorias = kcal.clamp(metaMinima, metaMaxima);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_claveMeta, _metaCalorias);
    await _subir('/me/preferencias', {'meta_kcal': _metaCalorias});
  }

  // ---------------- Agua ----------------

  Future<void> cambiarAgua(int vasos) async {
    _fechaAgua = _hoy();
    _vasosAgua = vasos.clamp(0, 20);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveAgua, '$_fechaAgua|$_vasosAgua');
    await _subir('/agua', {'fecha': _hoyIso(), 'vasos': _vasosAgua});
  }

  // ---------------- Avatar ----------------

  /// Ícono elegido por el usuario de [correo], o null si aún no eligió
  /// (entonces se usa uno asignado al azar a partir del correo).
  int? avatarDe(String correo) =>
      _avatares[correo] ?? _prefs?.getInt('$_claveAvatar$correo');

  Future<void> cambiarAvatar(String correo, int indice) async {
    _avatares[correo] = indice;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_claveAvatar$correo', indice);
  }
}
