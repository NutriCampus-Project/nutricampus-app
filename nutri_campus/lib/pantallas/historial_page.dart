import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/analisis.dart';
import '../providers/config_provider.dart';
import '../providers/escaner_provider.dart';
import '../widgets/comunes.dart';
import 'reporte_nutricional_page.dart';

/// Historial de análisis nutricionales del usuario (RF10).
class HistorialPage extends StatefulWidget {
  const HistorialPage({super.key});

  @override
  State<HistorialPage> createState() => _HistorialPageState();
}

class _HistorialPageState extends State<HistorialPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<EscanerProvider>().cargarHistorial(),
    );
  }

  /// Agrupa los análisis por día ("Hoy", "Ayer" o la fecha).
  List<(String, List<AnalisisNutricional>)> _agrupar(
    List<AnalisisNutricional> lista,
  ) {
    final hoy = DateTime.now();
    final grupos = <String, List<AnalisisNutricional>>{};
    for (final a in lista) {
      final d = DateTime(
        a.fecha.year,
        a.fecha.month,
        a.fecha.day,
      ).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
      final clave = switch (d) {
        0 => 'Hoy',
        -1 => 'Ayer',
        _ => () {
          final t = DateFormat("EEEE d 'de' MMMM", 'es').format(a.fecha);
          return '${t[0].toUpperCase()}${t.substring(1)}';
        }(),
      };
      grupos.putIfAbsent(clave, () => []).add(a);
    }
    return grupos.entries.map((e) => (e.key, e.value)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final ep = context.watch<EscanerProvider>();
    final meta = context.watch<ConfigProvider>().metaCalorias;
    final r = ep.resumenHoy;

    final hijos = <Widget>[];
    if (ep.cargandoHistorial && ep.historial.isEmpty) {
      hijos.add(const ListaEsqueleto(cantidad: 4, alto: 92));
    } else if (ep.errorHistorial != null) {
      hijos.add(
        MensajeVacio(
          icono: Icons.cloud_off_rounded,
          titulo: 'No se pudo cargar el historial',
          detalle: ep.errorHistorial,
          textoBoton: 'Reintentar',
          onBoton: ep.cargarHistorial,
          color: NcColores.error,
        ),
      );
    } else if (ep.historial.isEmpty) {
      hijos.add(
        const MensajeVacio(
          icono: Icons.document_scanner_rounded,
          titulo: 'Todavía no tienes análisis',
          detalle:
              'Usa el escáner dentro del campus para registrar tu primer plato.',
        ),
      );
    } else {
      var orden = 0;
      hijos.add(const TituloSeccion('Últimos 7 días').entrada(orden++));
      hijos.add(
        _GraficoSemana(historial: ep.historial, meta: meta).entrada(orden++),
      );
      hijos.add(const SizedBox(height: 22));
      for (final (titulo, items) in _agrupar(ep.historial)) {
        hijos.add(TituloSeccion(titulo).entrada(orden++));
        for (final a in items) {
          hijos.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ItemHistorial(analisis: a).entrada(orden++),
            ),
          );
        }
        hijos.add(const SizedBox(height: 8));
      }
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: RefreshIndicator(
          edgeOffset: 120,
          onRefresh: ep.cargarHistorial,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.zero,
            children: [
              _ResumenHoy(resumen: r, meta: meta),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: hijos,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumenHoy extends StatelessWidget {
  final ResumenDia resumen;
  final int meta;
  const _ResumenHoy({required this.resumen, required this.meta});

  @override
  Widget build(BuildContext context) {
    final consumido = resumen.calorias;
    final avance = meta <= 0 ? 0.0 : (consumido / meta).clamp(0.0, 1.0);
    final blanco80 = Colors.white.withValues(alpha: 0.8);
    return FondoMarca(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Mi historial nutricional',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ).entrada(0),
              Text(
                'Consumo registrado hoy · ${resumen.cantidad} análisis',
                style: TextStyle(color: blanco80, fontSize: 13),
              ).entrada(1),
              const SizedBox(height: 20),
              Row(
                children: [
                  AnilloMacros(
                    tamano: 132,
                    grosor: 13,
                    fondo: Colors.white.withValues(alpha: 0.18),
                    segmentos: [
                      SegmentoAnillo(avance, Colors.white),
                      SegmentoAnillo(1 - avance, Colors.transparent),
                    ],
                    centro: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ContadorAnimado(
                          valor: consumido,
                          estilo: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'de $meta kcal',
                          style: TextStyle(color: blanco80, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ).entrada(2),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(
                      children: [
                        _BarraMacro(
                          etiqueta: 'Proteínas',
                          valor: resumen.proteinas,
                          maximo: meta * 0.15 / 4, // ~15 % de la energía
                          color: const Color(0xFF93C5FD),
                        ),
                        const SizedBox(height: 14),
                        _BarraMacro(
                          etiqueta: 'Carbohidratos',
                          valor: resumen.carbohidratos,
                          maximo: meta * 0.55 / 4, // ~55 % de la energía
                          color: const Color(0xFFC4B5FD),
                        ),
                        const SizedBox(height: 14),
                        _BarraMacro(
                          etiqueta: 'Meta diaria',
                          valor: avance * 100,
                          maximo: 100,
                          unidad: '%',
                          color: const Color(0xFFFDBA74),
                        ),
                      ],
                    ).entrada(3),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarraMacro extends StatelessWidget {
  final String etiqueta;
  final double valor;
  final double maximo;
  final Color color;
  final String unidad;

  const _BarraMacro({
    required this.etiqueta,
    required this.valor,
    required this.maximo,
    required this.color,
    this.unidad = 'g',
  });

  @override
  Widget build(BuildContext context) {
    final p = maximo <= 0 ? 0.0 : (valor / maximo).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                etiqueta,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12.5,
                ),
              ),
            ),
            Text(
              '${valor.toStringAsFixed(unidad == '%' ? 0 : 1)} $unidad',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: p),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 7,
              color: color,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
            ),
          ),
        ),
      ],
    );
  }
}

class _ItemHistorial extends StatelessWidget {
  final AnalisisNutricional analisis;
  const _ItemHistorial({required this.analisis});

  @override
  Widget build(BuildContext context) {
    final hora = DateFormat('HH:mm', 'es').format(analisis.fecha);
    final nombres = analisis.alimentos.map((a) => a.nombre).join(', ');
    final nc = context.nc;
    return Presionable(
      escala: 0.98,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetalleAnalisisPage(analisis: analisis),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: nc.superficie,
          borderRadius: BorderRadius.circular(20),
          boxShadow: NcSombras.suaveDe(context),
        ),
        child: Row(
          children: [
            Hero(
              tag: 'analisis-${analisis.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _Miniatura(url: analisis.imagenUrl, tamano: 68),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombres.isEmpty ? 'Plato analizado' : nombres,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: nc.tintaSuave,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            hora,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      _Pastilla(
                        'P ${analisis.proteinas.toStringAsFixed(0)} g',
                        NcColores.proteinas,
                      ),
                      _Pastilla(
                        'C ${analisis.carbohidratos.toStringAsFixed(0)} g',
                        NcColores.carbohidratos,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              children: [
                Text(
                  '${analisis.calorias.round()}',
                  style: const TextStyle(
                    color: NcColores.calorias,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                Text('kcal', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}

class _Pastilla extends StatelessWidget {
  final String texto;
  final Color color;
  const _Pastilla(this.texto, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      texto,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
    ),
  );
}

class _Miniatura extends StatelessWidget {
  final String url;
  final double? tamano;
  const _Miniatura({required this.url, this.tamano});

  @override
  Widget build(BuildContext context) => Image.network(
    url,
    width: tamano,
    height: tamano,
    fit: BoxFit.cover,
    headers: const {'Accept': 'image/*'},
    loadingBuilder: (_, child, progreso) => progreso == null
        ? child
        : Esqueleto(alto: tamano ?? 300, ancho: tamano, radio: 0),
    errorBuilder: (_, _, _) => Container(
      width: tamano,
      height: tamano,
      color: context.nc.verdeSuave,
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_rounded,
        color: NcColores.verde,
        size: (tamano ?? 120) * 0.4,
      ),
    ),
  );
}

class DetalleAnalisisPage extends StatelessWidget {
  final AnalisisNutricional analisis;
  const DetalleAnalisisPage({super.key, required this.analisis});

  Future<void> _eliminar(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded, color: NcColores.error),
        title: const Text('Eliminar análisis'),
        content: const Text('¿Quitar este análisis de tu historial?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: NcColores.error,
              minimumSize: const Size(100, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await context.read<EscanerProvider>().eliminar(analisis);
    if (!context.mounted) return;
    if (error == null) {
      Navigator.pop(context);
      mostrarMensaje(context, 'Análisis eliminado.');
    } else {
      mostrarMensaje(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fecha = DateFormat(
      "EEEE d 'de' MMMM · HH:mm",
      'es',
    ).format(analisis.fecha);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            stretch: true,
            backgroundColor: NcColores.verdeOscuro,
            foregroundColor: Colors.white,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.3),
                ),
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.3),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: 'Eliminar',
                  onPressed: () => _eliminar(context),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.fadeTitle,
              ],
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'analisis-${analisis.id}',
                    child: _Miniatura(url: analisis.imagenUrl),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black26,
                          Colors.transparent,
                          Colors.black54,
                        ],
                        stops: [0, 0.4, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 20,
                    child: Text(
                      '${fecha[0].toUpperCase()}${fecha.substring(1)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
            sliver: SliverToBoxAdapter(
              child: ReporteDetalle(analisis: analisis),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barras con las calorías registradas en los últimos 7 días.
class _GraficoSemana extends StatelessWidget {
  final List<AnalisisNutricional> historial;
  final int meta;
  const _GraficoSemana({required this.historial, required this.meta});

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final hoy = DateTime.now();
    final base = DateTime(hoy.year, hoy.month, hoy.day);
    final dias = List.generate(7, (i) => base.subtract(Duration(days: 6 - i)));
    final totales = {for (final d in dias) d: 0.0};
    for (final a in historial) {
      final d = DateTime(a.fecha.year, a.fecha.month, a.fecha.day);
      if (totales.containsKey(d)) totales[d] = totales[d]! + a.calorias;
    }
    final maximo = [
      meta.toDouble(),
      ...totales.values,
    ].reduce((a, b) => a > b ? a : b);
    final conDatos = totales.values.where((v) => v > 0).toList();
    final promedio = conDatos.isEmpty
        ? 0.0
        : conDatos.reduce((a, b) => a + b) / conDatos.length;
    const altoBarras = 120.0;

    return NcTarjeta(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Promedio diario',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        ContadorAnimado(
                          valor: promedio,
                          estilo: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'kcal',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Container(width: 14, height: 2, color: NcColores.calorias),
                  const SizedBox(width: 6),
                  Text(
                    'Meta $meta',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: altoBarras + 22,
            child: Stack(
              children: [
                // Línea de la meta
                Positioned(
                  left: 0,
                  right: 0,
                  top: altoBarras * (1 - meta / maximo),
                  child: Container(
                    height: 1.5,
                    color: NcColores.calorias.withValues(alpha: 0.6),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final d in dias)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: totales[d]! / maximo),
                              duration: const Duration(milliseconds: 900),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, _) => Container(
                                width: 22,
                                height: (altoBarras * v).clamp(4.0, altoBarras),
                                decoration: BoxDecoration(
                                  gradient: totales[d]! > 0
                                      ? (d == base
                                            ? NcColores.gradienteCalorias
                                            : NcColores.gradienteMarca)
                                      : null,
                                  color: totales[d]! > 0 ? null : nc.relleno,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              d == base
                                  ? 'Hoy'
                                  : DateFormat(
                                      'EEE',
                                      'es',
                                    ).format(d).replaceAll('.', ''),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: d == base
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: d == base ? nc.tinta : nc.tintaSuave,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
