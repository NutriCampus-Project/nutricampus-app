import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias del usuario guardadas en el dispositivo
/// (tema claro/oscuro y meta diaria de calorías).
class ConfigProvider extends ChangeNotifier {
  static const _claveTema = 'pref_tema';
  static const _claveMeta = 'pref_meta_kcal';

  static const metaMinima = 1200;
  static const metaMaxima = 4000;

  ThemeMode _modoTema = ThemeMode.system;
  int _metaCalorias = 2000;

  ThemeMode get modoTema => _modoTema;
  int get metaCalorias => _metaCalorias;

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
}
