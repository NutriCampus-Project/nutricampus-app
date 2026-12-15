import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Preferencias del usuario guardadas en el dispositivo: tema, meta diaria
/// de calorías, foto de perfil y vasos de agua del día.
class ConfigProvider extends ChangeNotifier {
  static const _claveTema = 'pref_tema';
  static const _claveMeta = 'pref_meta_kcal';
  static const _claveFoto = 'pref_foto_';
  static const _claveAgua = 'pref_agua';

  static const metaMinima = 1200;
  static const metaMaxima = 4000;
  static const metaAgua = 8;

  ThemeMode _modoTema = ThemeMode.system;
  int _metaCalorias = 2000;
  final Map<String, Uint8List?> _fotos = {};
  int _vasosAgua = 0;
  String _fechaAgua = '';

  ThemeMode get modoTema => _modoTema;
  int get metaCalorias => _metaCalorias;

  int get vasosAgua => _fechaAgua == _hoy() ? _vasosAgua : 0;

  static String _hoy() {
    final h = ahoraPeru();
    return '${h.year}-${h.month}-${h.day}';
  }

  Future<void> cargar() async {
    final prefs = await SharedPreferences.getInstance();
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
    notifyListeners();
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
  }

  // ---------------- Foto de perfil (por correo) ----------------

  /// Foto guardada para el usuario, o null si no tiene.
  Uint8List? foto(String correo) {
    if (!_fotos.containsKey(correo)) {
      _fotos[correo] = null;
      _leerFoto(correo);
    }
    return _fotos[correo];
  }

  Future<void> _leerFoto(String correo) async {
    final prefs = await SharedPreferences.getInstance();
    final b64 = prefs.getString('$_claveFoto$correo');
    if (b64 == null) return;
    _fotos[correo] = base64Decode(b64);
    notifyListeners();
  }

  Future<void> guardarFoto(String correo, Uint8List? bytes) async {
    _fotos[correo] = bytes;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (bytes == null) {
      await prefs.remove('$_claveFoto$correo');
    } else {
      await prefs.setString('$_claveFoto$correo', base64Encode(bytes));
    }
  }

  // ---------------- Agua ----------------

  Future<void> cambiarAgua(int vasos) async {
    _fechaAgua = _hoy();
    _vasosAgua = vasos.clamp(0, 20);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveAgua, '$_fechaAgua|$_vasosAgua');
  }
}
