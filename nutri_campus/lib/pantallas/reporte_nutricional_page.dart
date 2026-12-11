import 'dart:typed_data';

import 'package:flutter/material.dart';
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
  @override
  void initState() {
    super.initState();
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
    return Scaffold(
      appBar: AppBar(title: const Text('Reporte nutricional')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.memory(widget.bytes, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          switch (ep.etapa) {
            EtapaEscaner.analizando || EtapaEscaner.inactivo => const Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Analizando tu plato con inteligencia artificial…',
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            EtapaEscaner.error => MensajeVacio(
                icono: ep.estadoError == 'FUERA_DEL_CAMPUS'
                    ? Icons.location_off
                    : ep.estadoError == 'SIN_ALIMENTOS'
                        ? Icons.no_food
                        : Icons.error_outline,
                titulo: 'No se pudo completar el análisis',
                detalle: ep.error,
                textoBoton: 'Reintentar',
                onBoton: _analizar,
              ),
            EtapaEscaner.listo => ReporteDetalle(
                analisis: ep.resultado!, duracion: ep.duracion),
          },
        ],
      ),
      bottomNavigationBar: ep.etapa == EtapaEscaner.listo
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.check),
                  label: const Text('Listo · guardado en tu historial'),
                ),
              ),
            )
          : null,
    );
  }
}

/// Detalle reutilizable del análisis (también se usa en el historial).
class ReporteDetalle extends StatelessWidget {
  final AnalisisNutricional analisis;
  final Duration? duracion;

  const ReporteDetalle({super.key, required this.analisis, this.duracion});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Total estimado del plato',
            style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        FilaMacros(
          calorias: analisis.calorias,
          proteinas: analisis.proteinas,
          carbohidratos: analisis.carbohidratos,
          grande: true,
        ),
        const SizedBox(height: 20),
        Text('Alimentos identificados (${analisis.alimentos.length})',
            style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        ...analisis.alimentos.map(
          (a) => Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: NcColores.verdeClaro,
                child: Icon(Icons.restaurant, color: NcColores.verde),
              ),
              title: Text(a.nombre),
              subtitle: Text(
                  '${a.porcion} · P ${a.proteinas.toStringAsFixed(1)} g · C ${a.carbohidratos.toStringAsFixed(1)} g'),
              trailing: Text('${a.calorias.round()} kcal',
                  style: t.titleSmall?.copyWith(
                      color: NcColores.calorias, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                    'Valores estimados por inteligencia artificial. No reemplazan la evaluación de un nutricionista.'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Proveedor de IA: ${analisis.proveedorIa}'
          '${analisis.tiempoMs != null ? ' · IA ${(analisis.tiempoMs! / 1000).toStringAsFixed(1)} s' : ''}'
          '${duracion != null ? ' · total ${(duracion!.inMilliseconds / 1000).toStringAsFixed(1)} s' : ''}',
          textAlign: TextAlign.center,
          style: t.bodySmall?.copyWith(color: Colors.grey),
        ),
      ],
    );
  }
}
