import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../providers/auth_provider.dart';
import '../providers/escaner_provider.dart';
import '../widgets/comunes.dart';
import 'config_servidor_page.dart';

/// Perfil del usuario y cierre de sesión.
class PerfilPage extends StatelessWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final u = auth.usuario;
    final api = context.read<ApiClient>();
    if (u == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: NcColores.verde,
              child: Text(u.iniciales,
                  style: const TextStyle(fontSize: 30, color: Colors.white)),
            ),
          ),
          const SizedBox(height: 12),
          Text(u.nombreCompleto,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          Text(u.correo, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Center(
            child: Chip(
              avatar: const Icon(Icons.badge, size: 18),
              label: Text(u.esEncargado ? 'Encargado del comedor' : u.rol),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Servidor'),
                  subtitle: Text(api.baseUrl),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ConfigServidorPage()),
                  ),
                ),
                const ListTile(
                  leading: Icon(Icons.location_on_outlined),
                  title: Text('Escáner nutricional'),
                  subtitle: Text(
                      'Disponible solo dentro de la Ciudad Universitaria de la UNA Puno.'),
                ),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('NutriCampus v1.0.0'),
                  subtitle: Text(
                      'Ingeniería de Software · Grupo 4 · UNA Puno 2026-II'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              context.read<EscanerProvider>().limpiar();
              await auth.logout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: Colors.red.shade700),
          ),
        ],
      ),
    );
  }
}
