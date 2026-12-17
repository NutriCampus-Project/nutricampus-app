import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../models/analisis.dart';
import '../providers/escaner_provider.dart';
import '../widgets/comunes.dart';

/// Envía la foto a la API (RF08) y muestra el reporte nutricional (RF09).
class ReporteNutricionalPage extends StatefulWidget {
  final Uint8List bytes;
  final String nombreArchivo;
  final double latitud;
  final double longitud;

  const ReporteNutricionalPage({
    super.key,
    required this.bytes,
    required this.nombreArchivo,
    required this.latitud,
    required this.longitud,
  });

  @override
  State<ReporteNutricionalPage> createState() => _ReporteNutricionalPageState();
}

class _ReporteNutricionalPageState extends State<ReporteNutricionalPage> {
  EtapaEscaner? _etapaAnterior;

  @override
  void initState() {
    super.initState();
    _etapaAnterior = context.read<EscanerProvider>().etapa;
    WidgetsBinding.instance.addPostFrameCallback((_) => _analizar());
  }

  void _analizar() => context.read<EscanerProvider>().analizar(
    bytes: widget.bytes,
    nombreArchivo: widget.nombreArchivo,
    latitud: widget.latitud,
    longitud: widget.longitud,
  );

  @override
  Widget build(BuildContext context) {
    final ep = context.watch<EscanerProvider>();
    final analizando =
        ep.etapa == EtapaEscaner.analizando ||
        ep.etapa == EtapaEscaner.inactivo;
    if (_etapaAnterior != ep.etapa) {
      if (ep.etapa == EtapaEscaner.listo) HapticFeedback.heavyImpact();
      if (ep.etapa == EtapaEscaner.error) HapticFeedback.vibrate();
      _etapaAnterior = ep.etapa;
    }

    return Scaffold(
      appBar: barraSecundaria(context, 'Reporte nutricional'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          _FotoEscaneada(bytes: widget.bytes, escaneando: analizando),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            switchInCurve: Curves.easeOutCubic,
            child: switch (ep.etapa) {
              EtapaEscaner.analizando || EtapaEscaner.inactivo =>
                const _Analizando(key: ValueKey('analizando')),
              EtapaEscaner.error => MensajeVacio(
                key: const ValueKey('error'),
                icono: ep.estadoError == 'FUERA_DEL_CAMPUS'
                    ? Icons.location_off_rounded
                    : ep.estadoError == 'SIN_ALIMENTOS'
                    ? Icons.no_food_rounded
                    : Icons.error_outline_rounded,
                titulo: 'No se pudo completar el análisis',
                detalle: ep.error,
                textoBoton: 'Reintentar',
                onBoton: _analizar,
                color: NcColores.error,
              ),
              EtapaEscaner.listo => Column(
                key: const ValueKey('listo'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _ExitoBanner(),
                  const SizedBox(height: 18),
                  ReporteDetalle(
                    analisis: ep.resultado!,
                    duracion: ep.duracion,
                  ),
                ],
              ),
            },
          ),
        ],
      ),
      bottomNavigationBar: ep.etapa == EtapaEscaner.listo
          ? SafeArea(
              child:
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                    child: BotonGradiente(
                      texto: 'Listo · guardado en tu historial',
                      icono: Icons.check_rounded,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ).animate().slideY(
                    begin: 1,
                    end: 0,
                    duration: 500.ms,
                    curve: Curves.easeOutBack,
                  ),
            )
          : null,
    );
  }
}

/// Foto del plato con una línea de escaneo animada mientras analiza la IA.
class _FotoEscaneada extends StatelessWidget {
  final Uint8List bytes;
  final bool escaneando;
  const _FotoEscaneada({required this.bytes, required this.escaneando});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      boxShadow: NcSombras.suaveDe(context),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(bytes, fit: BoxFit.cover),
            AnimatedOpacity(
              opacity: escaneando ? 1 : 0,
              duration: const Duration(milliseconds: 400),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: NcColores.verdeOscuro.withValues(alpha: 0.25),
                  ),
                  const _Esquinas(),
                  if (escaneando)
                    LayoutBuilder(
                      builder: (_, c) => Align(
                        alignment: Alignment.topCenter,
                        child:
                            Container(
                                  height: 70,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        NcColores.verdeVivo.withValues(
                                          alpha: 0,
                                        ),
                                        NcColores.verdeVivo.withValues(
                                          alpha: 0.45,
                                        ),
                                      ],
                                    ),
                                    border: const Border(
                                      bottom: BorderSide(
                                        color: NcColores.menta,
                                        width: 2.5,
                                      ),
                                    ),
                                  ),
                                )
                                .animate(onPlay: (a) => a.repeat(reverse: true))
                                .moveY(
                                  begin: -70,
                                  end: c.maxHeight,
                                  duration: 1600.ms,
                                  curve: Curves.easeInOut,
                                ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Esquinas extends StatelessWidget {
  const _Esquinas();

  @override
  Widget build(BuildContext context) {
    Widget esquina(Alignment a) {
      const lado = BorderSide(color: Colors.white, width: 3.5);
      return Align(
        alignment: a,
        child: Container(
          width: 34,
          height: 34,
          margin: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            border: Border(
              top: a.y < 0 ? lado : BorderSide.none,
              bottom: a.y > 0 ? lado : BorderSide.none,
              left: a.x < 0 ? lado : BorderSide.none,
              right: a.x > 0 ? lado : BorderSide.none,
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        esquina(Alignment.topLeft),
        esquina(Alignment.topRight),
        esquina(Alignment.bottomLeft),
        esquina(Alignment.bottomRight),
      ],
    );
  }
}

class _Analizando extends StatefulWidget {
  const _Analizando({super.key});

  @override
  State<_Analizando> createState() => _AnalizandoState();
}

class _AnalizandoState extends State<_Analizando> {
  static const _pasos = [
    (Icons.cloud_upload_rounded, 'Enviando tu foto de forma segura…'),
    (Icons.visibility_rounded, 'Identificando los alimentos del plato…'),
    (Icons.scale_rounded, 'Estimando porciones…'),
    (Icons.calculate_rounded, 'Calculando calorías y macronutrientes…'),
  ];
  int _paso = 0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
      if (mounted && _paso < _pasos.length - 1) setState(() => _paso++);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return NcTarjeta(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      gradient: NcColores.gradienteMarca,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                    ),
                  )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 0.9, end: 1.08, duration: 800.ms),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Analizando tu plato con inteligencia artificial…',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < _pasos.length; i++)
            AnimatedOpacity(
              duration: const Duration(milliseconds: 400),
              opacity: i <= _paso ? 1 : 0.35,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: i < _paso
                          ? const Icon(
                              Icons.check_circle_rounded,
                              key: ValueKey('ok'),
                              color: NcColores.verde,
                              size: 22,
                            )
                          : i == _paso
                          ? const SizedBox(
                              key: ValueKey('cargando'),
                              width: 22,
                              height: 22,
                              child: Padding(
                                padding: EdgeInsets.all(2),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                ),
                              ),
                            )
                          : Icon(
                              _pasos[i].$1,
                              key: const ValueKey('pendiente'),
                              color: nc.tintaSuave,
                              size: 22,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _pasos[i].$2,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: i <= _paso ? nc.tinta : nc.tintaSuave,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ExitoBanner extends StatelessWidget {
  const _ExitoBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: NcColores.gradienteMarca,
      borderRadius: BorderRadius.circular(20),
      boxShadow: NcSombras.marca,
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            color: NcColores.verde,
            size: 22,
          ),
        ).animate().scale(
          begin: const Offset(0, 0),
          duration: 600.ms,
          curve: Curves.elasticOut,
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            '¡Análisis completado!',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15.5,
            ),
          ),
        ),
      ],
    ),
  ).entrada(0);
}

/// Detalle reutilizable del análisis (también se usa en el historial).
class ReporteDetalle extends StatelessWidget {
  final AnalisisNutricional analisis;
  final Duration? duracion;

  const ReporteDetalle({super.key, required this.analisis, this.duracion});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final nc = context.nc;
    final kcalP = analisis.proteinas * 4;
    final kcalC = analisis.carbohidratos * 4;
    final kcalOtros = (analisis.calorias - kcalP - kcalC).clamp(
      0.0,
      double.infinity,
    );
    String pct(double v) => analisis.calorias <= 0
        ? '0 %'
        : '${(v / analisis.calorias * 100).round()} %';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TituloSeccion('Total estimado del plato'),
        FilaMacros(
          calorias: analisis.calorias,
          proteinas: analisis.proteinas,
          carbohidratos: analisis.carbohidratos,
          grande: true,
        ),
        const SizedBox(height: 16),
        NcTarjeta(
          child: Row(
            children: [
              AnilloMacros(
                tamano: 120,
                grosor: 14,
                segmentos: [
                  SegmentoAnillo(kcalP, NcColores.proteinas),
                  SegmentoAnillo(kcalC, NcColores.carbohidratos),
                  SegmentoAnillo(kcalOtros, NcColores.otros),
                ],
                centro: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ContadorAnimado(
                      valor: analisis.calorias,
                      estilo: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text('kcal', style: t.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Origen de la energía',
                      style: t.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Leyenda(
                      color: NcColores.proteinas,
                      texto: 'Proteínas',
                      valor: pct(kcalP),
                    ),
                    Leyenda(
                      color: NcColores.carbohidratos,
                      texto: 'Carbohidratos',
                      valor: pct(kcalC),
                    ),
                    Leyenda(
                      color: NcColores.otros,
                      texto: 'Grasas y otros',
                      valor: pct(kcalOtros),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).entrada(3),
        const SizedBox(height: 22),
        TituloSeccion('Alimentos identificados (${analisis.alimentos.length})'),
        for (var i = 0; i < analisis.alimentos.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _FilaAlimento(
              alimento: analisis.alimentos[i],
            ).entrada(i + 4),
          ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: NcColores.aviso.withValues(alpha: nc.oscuro ? 0.12 : 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: NcColores.aviso.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: Color(0xFFD97706),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Valores estimados por inteligencia artificial. No reemplazan la evaluación de un nutricionista.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: nc.tinta),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Proveedor de IA: ${analisis.proveedorIa}'
          '${analisis.tiempoMs != null ? ' · IA ${(analisis.tiempoMs! / 1000).toStringAsFixed(1)} s' : ''}'
          '${duracion != null ? ' · total ${(duracion!.inMilliseconds / 1000).toStringAsFixed(1)} s' : ''}',
          textAlign: TextAlign.center,
          style: t.bodySmall,
        ),
      ],
    );
  }
}

class _FilaAlimento extends StatelessWidget {
  final AlimentoDetectado alimento;
  const _FilaAlimento({required this.alimento});

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final a = alimento;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: nc.superficie,
        borderRadius: BorderRadius.circular(18),
        boxShadow: NcSombras.suaveDe(context),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: nc.verdeSuave,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.restaurant_rounded, color: NcColores.verde),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.nombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${a.porcion} · P ${a.proteinas.toStringAsFixed(1)} g · C ${a.carbohidratos.toStringAsFixed(1)} g',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (a.confianza != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value:
                                (a.confianza! > 1
                                        ? a.confianza! / 100
                                        : a.confianza!)
                                    .clamp(0.0, 1.0),
                            minHeight: 4,
                            backgroundColor: nc.relleno,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Confianza ${((a.confianza! > 1 ? a.confianza! / 100 : a.confianza!) * 100).round()} %',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            children: [
              Text(
                '${a.calorias.round()}',
                style: const TextStyle(
                  color: NcColores.calorias,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              Text('kcal', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
