import 'package:shared_preferences/shared_preferences.dart';

/// Configuración de la conexión con la API Laravel.
///
/// La URL se puede definir al compilar:
///   flutter run --dart-define=API_URL=https://mi-servidor.com/api
/// o cambiarla desde la app (pantalla de inicio de sesión > ícono de engranaje).
class AppConfig {
  static const String _claveUrl = 'api_url';

  /// 10.0.2.2 es la IP de la PC vista desde el emulador de Android.
  static const String urlPorDefecto = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  static Future<String> leerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_claveUrl) ?? urlPorDefecto;
  }

  static Future<void> guardarUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    var limpia = url.trim();
    while (limpia.endsWith('/')) {
      limpia = limpia.substring(0, limpia.length - 1);
    }
    await prefs.setString(_claveUrl, limpia);
  }
}
