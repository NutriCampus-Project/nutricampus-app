import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../geolocalizacion/geolocalizacion_service.dart';
import '../pantallas/reporte_nutricional_page.dart';
import '../providers/escaner_provider.dart';
import '../widgets/comunes.dart';
import 'aviso_ubicacion_page.dart';
import 'camara_escaner_page.dart';

/// Tamaño máximo de imagen aceptado por la API (RNF02).
const int maxBytesImagen = 5 * 1024 * 1024;

/// Se invoca al pulsar "Escanear alimento" (UC06).
/// 1) valida el GPS (RF05); 2) si está fuera, muestra el aviso (RF06);
/// 3) si está dentro, permite capturar o elegir la foto (RF07);
/// 4) abre el reporte, que envía la foto a la IA (RF08, RF09).
Future<void> onEscanearPressed(BuildContext context) async {
  final escaner = context.read<EscanerProvider>();
  final navegador = Navigator.of(context);

  // ¿El servidor exige estar dentro del campus? (interruptor de la API)
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  final obligatorio = await escaner.gpsObligatorio();
  navegador.pop();
  if (!context.mounted) return;

  ResultadoUbicacion? r;
  if (obligatorio) {
    // Diálogo de espera mientras se lee el GPS.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 8),
              _RadarGps(),
              SizedBox(height: 20),
              Text(
                'Verificando tu ubicación en el campus…',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );

    final zona = await escaner.zona();
    // Con el emulador (ubicación simulada) solo se permite en modo debug.
    final geo = GeolocalizacionService(
      zona,
      zonasExtra: escaner.zonasExtra,
      bloquearUbicacionSimulada: !kDebugMode,
    );
    final res = await geo.validarUbicacion();
    r = res;
    navegador.pop(); // cierra el diálogo

    if (kDebugMode) {
      debugPrint(
        'GPS -> estado=${res.estado.name} lat=${res.lat} lng=${res.lng} '
        'precision=${res.precisionM} distBorde=${res.distanciaBordeM}',
      );
    }
    if (!context.mounted) return;

    if (!res.habilitaCamara) {
      // RF06: la cámara NO se abre; se muestra el aviso informativo.
      final reintentar = await navegador.push<bool>(
        MaterialPageRoute(
          builder: (_) => AvisoUbicacionPage(mensaje: mensajeRF06(res)),
        ),
      );
      if (reintentar == true && context.mounted) {
        await onEscanearPressed(context);
      }
      return;
    }
  }

  // RF05 cumplido: recién ahora se habilita la cámara (RF07).
  final origen = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ctx.nc.verdeSuave,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: NcColores.verde,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r == null
                              ? 'Escáner disponible en cualquier ubicación'
                              : 'Ubicación validada en el campus UNA Puno',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (r?.precisionM != null)
                          Text(
                            'Precisión del GPS: ${r!.precisionM!.round()} m',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ).entrada(0),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _OpcionFoto(
                    icono: Icons.photo_camera_rounded,
                    titulo: 'Tomar foto del plato',
                    gradiente: NcColores.gradienteMarca,
                    onTap: () => Navigator.pop(ctx, ImageSource.camera),
                  ).entrada(1),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _OpcionFoto(
                    icono: Icons.photo_library_rounded,
                    titulo: 'Elegir foto de la galería',
                    gradiente: const LinearGradient(
                      colors: [Color(0xFF818CF8), Color(0xFF4F46E5)],
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.gallery),
                  ).entrada(2),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (origen == null || !context.mounted) return;

  final XFile? foto;
  if (origen == ImageSource.camera) {
    if (!context.mounted) return;
    foto = await _capturarConCamara(context);
  } else {
    foto = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
  }
  if (foto == null || !context.mounted) return;

  final nombreArchivo = foto.name.isEmpty ? 'plato.jpg' : foto.name;
  final bytes = await foto.readAsBytes();
  if (!context.mounted) return;
  if (bytes.length > maxBytesImagen) {
    mostrarMensaje(
      context,
      'La imagen supera los 5 MB. Elige otra foto.',
      error: true,
    );
    return;
  }

  await navegador.push(
    MaterialPageRoute(
      builder: (_) => ReporteNutricionalPage(
        bytes: bytes,
        nombreArchivo: nombreArchivo,
        latitud: r?.lat,
        longitud: r?.lng,
      ),
    ),
  );
}

Future<XFile?> _capturarConCamara(BuildContext context) async {
  List<CameraDescription> camaras = [];
  try {
    camaras = await availableCameras();
  } on CameraException {
    camaras = [];
  }
  if (!context.mounted) return null;
  if (camaras.isEmpty) {
    mostrarMensaje(
      context,
      'No se detectó ninguna cámara. Puedes elegir una foto de la galería.',
      error: true,
    );
    return null;
  }
  final trasera = camaras.firstWhere(
    (c) => c.lensDirection == CameraLensDirection.back,
    orElse: () => camaras.first,
  );
  return Navigator.of(context).push<XFile>(
    MaterialPageRoute(builder: (_) => CamaraEscanerPage(camara: trasera)),
  );
}

String mensajeRF06(ResultadoUbicacion r) => switch (r.estado) {
  EstadoUbicacion.fueraDelCampus =>
    r.distanciaBordeM != null
        ? 'El escáner nutricional solo está disponible dentro del campus de la UNA Puno '
              '(distancia aproximada al límite: ${r.distanciaBordeM!.round()} m).'
        : 'El escáner nutricional solo está disponible dentro del campus de la UNA Puno.',
  EstadoUbicacion.gpsDesactivado =>
    'Activa el GPS de tu dispositivo para usar el escáner.',
  EstadoUbicacion.permisoDenegado =>
    'Necesitamos el permiso de ubicación para verificar que estás en el campus.',
  EstadoUbicacion.permisoDenegadoPermanente =>
    'El permiso de ubicación está bloqueado. Habilítalo en Ajustes de la aplicación.',
  EstadoUbicacion.precisionInsuficiente =>
    'No se pudo determinar tu ubicación con precisión '
        '(${r.precisionM?.round() ?? '-'} m). Sal a un espacio abierto e inténtalo de nuevo.',
  EstadoUbicacion.ubicacionSimulada =>
    'Se detectó una ubicación simulada. Desactívala para continuar.',
  _ => 'No se pudo verificar tu ubicación. Inténtalo nuevamente.',
};

class _RadarGps extends StatelessWidget {
  const _RadarGps();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    height: 96,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (var i = 0; i < 2; i++)
          Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: NcColores.verde.withValues(alpha: 0.25),
                ),
              )
              .animate(onPlay: (c) => c.repeat(), delay: (i * 600).ms)
              .scaleXY(begin: 0.3, end: 1, duration: 1200.ms)
              .fadeOut(duration: 1200.ms),
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: NcColores.gradienteMarca,
          ),
          child: const Icon(Icons.my_location_rounded, color: Colors.white),
        ),
      ],
    ),
  );
}

class _OpcionFoto extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final Gradient gradiente;
  final VoidCallback onTap;

  const _OpcionFoto({
    required this.icono,
    required this.titulo,
    required this.gradiente,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Presionable(
    onTap: onTap,
    child: Container(
      height: 132,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradiente,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icono, color: Colors.white),
          ),
          Text(
            titulo,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
        ],
      ),
    ),
  );
}
