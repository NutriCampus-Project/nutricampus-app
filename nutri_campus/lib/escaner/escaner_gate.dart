import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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

  // Diálogo de espera mientras se lee el GPS.
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Verificando tu ubicación en el campus…')),
          ],
        ),
      ),
    ),
  );

  final zona = await escaner.zona();
  // Con el emulador (ubicación simulada) solo se permite en modo debug.
  final geo = GeolocalizacionService(zona, bloquearUbicacionSimulada: !kDebugMode);
  final r = await geo.validarUbicacion();
  navegador.pop(); // cierra el diálogo

  if (kDebugMode) {
    debugPrint('GPS -> estado=${r.estado.name} lat=${r.lat} lng=${r.lng} '
        'precision=${r.precisionM} distBorde=${r.distanciaBordeM}');
  }
  if (!context.mounted) return;

  if (!r.habilitaCamara) {
    // RF06: la cámara NO se abre; se muestra el aviso informativo.
    final reintentar = await navegador.push<bool>(
      MaterialPageRoute(
        builder: (_) => AvisoUbicacionPage(mensaje: mensajeRF06(r)),
      ),
    );
    if (reintentar == true && context.mounted) {
      await onEscanearPressed(context);
    }
    return;
  }

  // RF05 cumplido: recién ahora se habilita la cámara (RF07).
  final origen = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.verified, color: NcColores.verde),
            title: const Text('Ubicación validada en el campus UNA Puno'),
            subtitle: r.precisionM != null
                ? Text('Precisión del GPS: ${r.precisionM!.round()} m')
                : null,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Tomar foto del plato'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Elegir foto de la galería'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ],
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
    mostrarMensaje(context, 'La imagen supera los 5 MB. Elige otra foto.',
        error: true);
    return;
  }

  await navegador.push(
    MaterialPageRoute(
      builder: (_) => ReporteNutricionalPage(
        bytes: bytes,
        nombreArchivo: nombreArchivo,
        latitud: r.lat!,
        longitud: r.lng!,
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
    mostrarMensaje(context,
        'No se detectó ninguna cámara. Puedes elegir una foto de la galería.',
        error: true);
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
      EstadoUbicacion.fueraDelCampus => r.distanciaBordeM != null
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
