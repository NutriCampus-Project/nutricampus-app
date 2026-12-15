import 'package:shared_preferences/shared_preferences.dart';

/// Configuración de la conexión con la API Laravel.
///
/// La URL se puede definir al compilar:
///   flutter run --dart-define=API_URL=https://mi-servidor.com/api
/// o cambiarla desde la app (pantalla de inicio de sesión > ícono de engranaje).
class AppConfig {
  static const String _claveUrl = 'api_url';

  /// Servidor de producción en AWS. Para pruebas locales con el emulador
  /// se puede usar http://10.0.2.2:8000/api desde la pantalla "Servidor".
  static const String urlPorDefecto = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://13-185-33-65.sslip.io/api',
  );

  /// Valor por defecto de versiones anteriores (solo emulador).
  static const String _urlAntigua = 'http://10.0.2.2:8000/api';

  static Future<String> leerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final guardada = prefs.getString(_claveUrl);
    if (guardada == null || guardada == _urlAntigua) return urlPorDefecto;
    return guardada;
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
