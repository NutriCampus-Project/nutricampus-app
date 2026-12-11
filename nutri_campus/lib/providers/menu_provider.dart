import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/menu.dart';

/// Estado del menú diario: consulta (RF04) y gestión por el encargado (RF03).
class MenuProvider extends ChangeNotifier {
  final ApiClient api;
  MenuProvider(this.api);

  DateTime fecha = DateTime.now();
  List<MenuDiario> menus = [];
  bool cargando = false;
  String? error;
  Duration? ultimaDuracion; // evidencia de RNF01

  static String formato(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> cargar([DateTime? nuevaFecha]) async {
    if (nuevaFecha != null) fecha = nuevaFecha;
    cargando = true;
    error = null;
    notifyListeners();
    final reloj = Stopwatch()..start();
    try {
      final r = await api.get('/menus', query: {'fecha': formato(fecha)});
      menus = ((r['menus'] as List?) ?? [])
          .map((m) => MenuDiario.fromJson(m as Map<String, dynamic>))
          .toList();
    } on ApiException catch (e) {
      error = e.mensaje;
    } finally {
      ultimaDuracion = reloj.elapsed;
      cargando = false;
      notifyListeners();
    }
  }

  MenuDiario? delTurno(String turno) {
    for (final m in menus) {
      if (m.turno == turno) return m;
    }
    return null;
  }

  /// Registra o actualiza el menú de una fecha y turno. Devuelve null si todo
  /// salió bien o el mensaje de error.
  Future<String?> guardar({
    required DateTime fecha,
    required String turno,
    required List<Plato> platos,
    String? observacion,
  }) async {
    try {
      await api.post('/menus', {
        'fecha': formato(fecha),
        'turno': turno,
        'observacion': observacion,
        'platos': platos.map((p) => p.toJson()).toList(),
      });
      if (formato(fecha) == formato(this.fecha)) await cargar();
      return null;
    } on ApiException catch (e) {
      return e.mensaje;
    }
  }

  Future<String?> eliminar(MenuDiario menu) async {
    try {
      await api.delete('/menus/${menu.id}');
      await cargar();
      return null;
    } on ApiException catch (e) {
      return e.mensaje;
    }
  }
}
