import 'package:shared_preferences/shared_preferences.dart';

/// Configuración de la conexión con la API Laravel.
///
/// La URL es fija para los usuarios finales (servidor de producción en AWS).
/// Solo se puede cambiar al compilar:
///   flutter build apk --dart-define=API_URL=https://mi-servidor.com/api
class AppConfig {
  static const String _claveUrl = 'api_url';

  static const String urlPorDefecto = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://13-185-33-65.sslip.io/api',
  );

  /// Versiones anteriores permitían cambiar la URL desde la app; se descarta.
  static Future<void> limpiarUrlAntigua() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(_claveUrl)) await prefs.remove(_claveUrl);
  }
}
