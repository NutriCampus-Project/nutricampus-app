import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../providers/escaner_provider.dart';
import '../widgets/comunes.dart';

/// Mide en el teléfono los tiempos de respuesta de la API y su disponibilidad
/// (RNF01: menú en menos de 3 s; RNF02: análisis en menos de 8 s;
/// RNF07: servidor disponible).
class DiagnosticoPage extends StatefulWidget {
  const DiagnosticoPage({super.key});

  @override
  State<DiagnosticoPage> createState() => _DiagnosticoPageState();
}

class _DiagnosticoPageState extends State<DiagnosticoPage> {
  bool _probando = false;
  Duration? _salud;
  Duration? _menu;
  String? _error;

  Future<void> _probar() async {
    final api = context.read<ApiClient>();
    setState(() {
      _probando = true;
      _error = null;
    });
    final reloj = Stopwatch()..start();
    try {
      await api.get('/health');
      _salud = reloj.elapsed;
      reloj
        ..reset()
        ..start();
      await api.get('/menus/hoy');
      _menu = reloj.elapsed;
    } on ApiException catch (e) {
      _error = e.mensaje;
    } catch (_) {
      _error = 'No se pudo completar la prueba.';
    }
    if (mounted) setState(() => _probando = false);
  }

  @override
  Widget build(BuildContext context) {
    final api = context.read<ApiClient>();
    final escaneo = context.watch<EscanerProvider>().duracion;
    final mediciones = api.mediciones;
    // Respondida = el servidor contestó sin error interno (código < 500).
    final respondidas = mediciones
        .where((m) => m.codigo != null && m.codigo! < 500)
        .length;
    final disponibilidad = mediciones.isEmpty
        ? null
        : respondidas / mediciones.length * 100;

    return Scaffold(
      appBar: barraSecundaria(context, 'Rendimiento'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          const TituloSeccion('Tiempos frente a los objetivos'),
          NcTarjeta(
            child: Column(
              children: [
                _Fila(titulo: 'Servidor (salud)', meta: null, valor: _salud),
                _Fila(
                  titulo: 'Cargar el menú del día',
                  meta: const Duration(seconds: 3),
                  valor: _menu,
                ),
                _Fila(
                  titulo: 'Último análisis de un plato',
                  meta: const Duration(seconds: 8),
                  valor: escaneo,
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: NcColores.error),
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _probando ? null : _probar,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: _probando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.speed_rounded),
                  label: Text(_probando ? 'Midiendo…' : 'Medir ahora'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const TituloSeccion('Disponibilidad en esta sesión'),
          NcTarjeta(
            child: Text(
              disponibilidad == null
                  ? 'Aún no hay solicitudes registradas.'
                  : '${disponibilidad.toStringAsFixed(1)} % de '
                        '${mediciones.length} solicitudes respondidas por el '
                        'servidor (meta: 95 %).',
            ),
          ),
          const SizedBox(height: 22),
          const TituloSeccion('Últimas solicitudes'),
          NcTarjeta(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                if (mediciones.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Sin datos todavía.'),
                  ),
                for (final m in mediciones.take(20))
                  ListTile(
                    dense: true,
                    leading: Icon(
                      m.exitosa
                          ? Icons.check_circle_rounded
                          : Icons.error_rounded,
                      color: m.exitosa ? NcColores.verde : NcColores.error,
                    ),
                    title: Text('${m.metodo} ${m.ruta}'),
                    subtitle: Text(
                      m.codigo == null
                          ? 'Sin respuesta'
                          : 'HTTP ${m.codigo}'
                                '${m.servidorMs != null ? ' · servidor ${m.servidorMs!.toStringAsFixed(0)} ms' : ''}',
                    ),
                    trailing: Text(
                      '${m.duracion.inMilliseconds} ms',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  final String titulo;
  final Duration? meta;
  final Duration? valor;
  const _Fila({required this.titulo, required this.meta, required this.valor});

  @override
  Widget build(BuildContext context) {
    final cumple = valor != null && (meta == null || valor! <= meta!);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            valor == null
                ? Icons.remove_circle_outline_rounded
                : cumple
                ? Icons.check_circle_rounded
                : Icons.warning_rounded,
            color: valor == null
                ? context.nc.tintaSuave
                : cumple
                ? NcColores.verde
                : NcColores.aviso,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (meta != null)
                  Text(
                    'Objetivo: menos de ${meta!.inSeconds} s',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          Text(
            valor == null
                ? '—'
                : '${(valor!.inMilliseconds / 1000).toStringAsFixed(2)} s',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
