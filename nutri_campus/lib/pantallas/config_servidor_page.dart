import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/app_config.dart';
import '../widgets/comunes.dart';

/// Permite indicar la URL de la API (útil al probar en un celular real
/// con la IP de la PC o con el servidor en la nube).
class ConfigServidorPage extends StatefulWidget {
  const ConfigServidorPage({super.key});

  @override
  State<ConfigServidorPage> createState() => _ConfigServidorPageState();
}

class _ConfigServidorPageState extends State<ConfigServidorPage> {
  late final TextEditingController _url;
  bool _probando = false;
  String? _resultado;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: context.read<ApiClient>().baseUrl);
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _guardarYProbar() async {
    final api = context.read<ApiClient>();
    setState(() {
      _probando = true;
      _resultado = null;
    });
    await api.cambiarUrl(_url.text);
    try {
      final r = await api.get('/estado');
      _resultado =
          'Conectado a ${r['servicio']} v${r['version']} (IA: ${r['proveedor_ia']}).';
    } on ApiException catch (e) {
      _resultado = e.mensaje;
    }
    if (mounted) setState(() => _probando = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Servidor de la API')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
              'Dirección de la API de NutriCampus. Ejemplos:\n'
              '• Servidor en la nube (AWS): https://13-185-33-65.sslip.io/api\n'
              '• Emulador Android: http://10.0.2.2:8000/api\n'
              '• Celular en la misma red Wi-Fi: http://192.168.1.50:8000/api\n'
              '• Otro servidor: https://tu-dominio/api'),
          const SizedBox(height: 16),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
                labelText: 'URL de la API', prefixIcon: Icon(Icons.dns)),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _probando ? null : _guardarYProbar,
            icon: _probando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.wifi_tethering),
            label: const Text('Guardar y probar conexión'),
          ),
          TextButton(
            onPressed: () => _url.text = AppConfig.urlPorDefecto,
            child: const Text('Restaurar valor por defecto'),
          ),
          if (_resultado != null)
            Card(
              color: _resultado!.startsWith('Conectado')
                  ? NcColores.verdeClaro
                  : Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(_resultado!),
              ),
            ),
        ],
      ),
    );
  }
}
