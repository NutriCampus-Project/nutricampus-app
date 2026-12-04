import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// Vista de cámara para capturar la fotografía del alimento (RF07).
class CamaraEscanerPage extends StatefulWidget {
  final CameraDescription camara;

  const CamaraEscanerPage({super.key, required this.camara});

  @override
  State<CamaraEscanerPage> createState() => _CamaraEscanerPageState();
}

class _CamaraEscanerPageState extends State<CamaraEscanerPage> {
  late final CameraController _controller;
  late final Future<void> _initFuture;
  bool _capturando = false;

  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.camara,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    _initFuture = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _tomarFoto() async {
    if (_capturando || !_controller.value.isInitialized) return;
    setState(() => _capturando = true);
    try {
      final XFile archivo = await _controller.takePicture();
      if (!mounted) return;
      Navigator.pop(context, archivo);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo capturar la fotografía.')),
      );
    } finally {
      if (mounted) setState(() => _capturando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear alimento')),
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !_controller.value.isInitialized) {
            return const Center(
              child: Text('Error al inicializar la cámara.'),
            );
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(_controller),
              Positioned(
                bottom: 32,
                left: 0,
                right: 0,
                child: Center(
                  child: FloatingActionButton.large(
                    onPressed: _capturando ? null : _tomarFoto,
                    child: _capturando
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Icon(Icons.camera_alt),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}