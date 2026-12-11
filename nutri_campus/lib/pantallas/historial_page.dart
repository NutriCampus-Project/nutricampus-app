import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../models/analisis.dart';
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
        (_) => context.read<EscanerProvider>().cargarHistorial());
  }

  @override
  Widget build(BuildContext context) {
    final ep = context.watch<EscanerProvider>();
    final r = ep.resumenHoy;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi historial nutricional')),
      body: RefreshIndicator(
        onRefresh: ep.cargarHistorial,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Consumo registrado hoy (${r.cantidad} '
                '${r.cantidad == 1 ? 'análisis' : 'análisis'})',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            FilaMacros(
              calorias: r.calorias,
              proteinas: r.proteinas,
              carbohidratos: r.carbohidratos,
            ),
            const SizedBox(height: 16),
            if (ep.cargandoHistorial && ep.historial.isEmpty)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (ep.errorHistorial != null)
              MensajeVacio(
                icono: Icons.cloud_off,
                titulo: 'No se pudo cargar el historial',
                detalle: ep.errorHistorial,
                textoBoton: 'Reintentar',
                onBoton: ep.cargarHistorial,
              )
            else if (ep.historial.isEmpty)
              const MensajeVacio(
                icono: Icons.history,
                titulo: 'Todavía no tienes análisis',
                detalle:
                    'Usa "Escanear alimento" dentro del campus para registrar tu primer plato.',
              )
            else
              ...ep.historial.map((a) => _ItemHistorial(analisis: a)),
          ],
        ),
      ),
    );
  }
}

class _ItemHistorial extends StatelessWidget {
  final AnalisisNutricional analisis;
  const _ItemHistorial({required this.analisis});

  @override
  Widget build(BuildContext context) {
    final fecha = DateFormat("d MMM yyyy · HH:mm", 'es').format(analisis.fecha);
    final nombres = analisis.alimentos.map((a) => a.nombre).join(', ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            analisis.imagenUrl,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            headers: {'Accept': 'image/*'},
            errorBuilder: (_, _, _) => Container(
              width: 56,
              height: 56,
              color: NcColores.verdeClaro,
              child: const Icon(Icons.restaurant, color: NcColores.verde),
            ),
          ),
        ),
        title: Text(nombres.isEmpty ? 'Plato analizado' : nombres,
            maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
            '$fecha\nP ${analisis.proteinas.toStringAsFixed(1)} g · C ${analisis.carbohidratos.toStringAsFixed(1)} g'),
        isThreeLine: true,
        trailing: Text('${analisis.calorias.round()}\nkcal',
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: NcColores.calorias, fontWeight: FontWeight.bold)),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => DetalleAnalisisPage(analisis: analisis)),
        ),
      ),
    );
  }
}

class DetalleAnalisisPage extends StatelessWidget {
  final AnalisisNutricional analisis;
  const DetalleAnalisisPage({super.key, required this.analisis});

  Future<void> _eliminar(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar análisis'),
        content: const Text('¿Quitar este análisis de tu historial?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Eliminar')),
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
    final api = context.read<ApiClient>();
    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat("d MMM yyyy, HH:mm", 'es').format(analisis.fecha)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Eliminar',
            onPressed: () => _eliminar(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.network(
                analisis.imagenUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: NcColores.verdeClaro,
                  alignment: Alignment.center,
                  child: Text('Imagen no disponible\n(${api.baseUrl})',
                      textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ReporteDetalle(analisis: analisis),
        ],
      ),
    );
  }
}
