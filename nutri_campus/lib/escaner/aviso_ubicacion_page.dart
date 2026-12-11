import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

/// Pantalla de aviso de ubicación (RF06). Devuelve true si el usuario
/// pulsa "Reintentar".
class AvisoUbicacionPage extends StatelessWidget {
  final String mensaje;

  const AvisoUbicacionPage({super.key, required this.mensaje});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Escáner no disponible')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: Colors.orange.shade50,
                  child: Icon(Icons.location_off,
                      size: 52, color: Colors.orange.shade800),
                ),
                const SizedBox(height: 20),
                Text('Ubicación fuera del área permitida',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Text(mensaje, textAlign: TextAlign.center),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => Geolocator.openAppSettings(),
                  icon: const Icon(Icons.settings),
                  label: const Text('Abrir ajustes de ubicación'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Volver al menú'),
                ),
              ],
            ),
          ),
        ),
      );
}
