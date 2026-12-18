import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Recordatorio diario del menú del comedor (notificaciones locales).
///
/// - Todos los días, a la hora elegida, avisa que revise el menú.
/// - Si la app ya descargó el menú de hoy antes de esa hora, el aviso de hoy
///   muestra los platos publicados.
///
/// Las notificaciones se programan en el teléfono: no necesitan servidor de
/// notificaciones push.
class NotificacionesMenu {
  NotificacionesMenu._();
  static final NotificacionesMenu instancia = NotificacionesMenu._();

  static const _idDiario = 100;
  static const _idHoy = 101;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _listo = false;
  tz.Location? _lima;

  static const _detalles = NotificationDetails(
    android: AndroidNotificationDetails(
      'menu_del_dia',
      'Menú del día',
      channelDescription: 'Recordatorio diario con el menú del comedor',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: 'ic_notificacion',
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<bool> _iniciar() async {
    if (_listo) return true;
    if (kIsWeb) return false;
    try {
      tzdata.initializeTimeZones();
      _lima = tz.getLocation('America/Lima');
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notificacion'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _listo = true;
    } catch (e) {
      debugPrint('Notificaciones no disponibles: $e');
    }
    return _listo;
  }

  /// Pide permiso para mostrar notificaciones (Android 13+ e iOS).
  Future<bool> pedirPermiso() async {
    if (!await _iniciar()) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
    } catch (e) {
      debugPrint('Permiso de notificaciones: $e');
    }
    return false;
  }

  tz.TZDateTime _proxima(int hora, int minuto, {bool desdeManana = false}) {
    final ahora = tz.TZDateTime.now(_lima!);
    var t = tz.TZDateTime(
      _lima!,
      ahora.year,
      ahora.month,
      ahora.day,
      hora,
      minuto,
    );
    if (desdeManana || !t.isAfter(ahora)) t = t.add(const Duration(days: 1));
    return t;
  }

  /// Programa (o reprograma) el recordatorio diario.
  Future<void> programarDiario(
    int hora,
    int minuto, {
    bool desdeManana = false,
  }) async {
    if (!await _iniciar()) return;
    try {
      await _plugin.cancel(id: _idDiario);
      await _plugin.zonedSchedule(
        id: _idDiario,
        title: 'Menú del comedor',
        body: 'Revisa el desayuno y el almuerzo de hoy en NutriCampus.',
        scheduledDate: _proxima(hora, minuto, desdeManana: desdeManana),
        notificationDetails: _detalles,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('No se pudo programar el recordatorio: $e');
    }
  }

  /// Con el menú de hoy ya descargado, el aviso de hoy muestra los platos.
  Future<void> avisarMenuDeHoy(
    int hora,
    int minuto,
    Map<String, List<String>> platosPorTurno,
  ) async {
    if (platosPorTurno.isEmpty || !await _iniciar()) return;
    final ahora = tz.TZDateTime.now(_lima!);
    final hoy = tz.TZDateTime(
      _lima!,
      ahora.year,
      ahora.month,
      ahora.day,
      hora,
      minuto,
    );
    if (!hoy.isAfter(ahora)) return; // ya pasó la hora del aviso
    final texto = platosPorTurno.entries
        .map((e) => '${e.key}: ${e.value.join(', ')}')
        .join('\n');
    try {
      await _plugin.cancel(id: _idHoy);
      await _plugin.zonedSchedule(
        id: _idHoy,
        title: 'Menú de hoy en el comedor',
        body: texto,
        scheduledDate: hoy,
        notificationDetails: _detalles,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      // El recordatorio genérico sigue desde mañana para no repetir el aviso.
      await programarDiario(hora, minuto, desdeManana: true);
    } catch (e) {
      debugPrint('No se pudo programar el aviso del menú: $e');
    }
  }

  Future<void> cancelarTodo() async {
    if (!await _iniciar()) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
