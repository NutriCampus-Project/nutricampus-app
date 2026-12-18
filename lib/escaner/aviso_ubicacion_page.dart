import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';

import '../widgets/comunes.dart';

/// Pantalla de aviso de ubicación (RF06). Devuelve true si el usuario
/// pulsa "Reintentar".
class AvisoUbicacionPage extends StatelessWidget {
  final String mensaje;

  const AvisoUbicacionPage({super.key, required this.mensaje});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: barraSecundaria(context, 'Escáner no disponible'),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 180,
              height: 180,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Ondas de radar
                  for (var i = 0; i < 3; i++)
                    Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: NcColores.aviso.withValues(alpha: 0.18),
                          ),
                        )
                        .animate(onPlay: (c) => c.repeat(), delay: (i * 700).ms)
                        .scaleXY(
                          begin: 0.35,
                          end: 1,
                          duration: 2100.ms,
                          curve: Curves.easeOut,
                        )
                        .fadeOut(duration: 2100.ms, curve: Curves.easeIn),
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFBBF24), Color(0xFFF97316)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: NcColores.calorias.withValues(alpha: 0.4),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.location_off_rounded,
                      size: 48,
                      color: Colors.white,
                    ),
                  ).animate().scale(
                    begin: const Offset(0.5, 0.5),
                    duration: 700.ms,
                    curve: Curves.elasticOut,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Ubicación fuera del área permitida',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ).entrada(1),
            const SizedBox(height: 12),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.nc.tintaSuave, height: 1.5),
            ).entrada(2),
            const SizedBox(height: 32),
            BotonGradiente(
              texto: 'Reintentar',
              icono: Icons.my_location_rounded,
              onPressed: () => Navigator.pop(context, true),
            ).entrada(3),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Geolocator.openAppSettings(),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
              icon: const Icon(Icons.settings_rounded),
              label: const Text('Abrir ajustes de ubicación'),
            ).entrada(4),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Volver al menú'),
            ).entrada(5),
          ],
        ),
      ),
    ),
  );
}
