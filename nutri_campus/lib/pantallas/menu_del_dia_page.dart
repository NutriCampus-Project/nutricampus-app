import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../escaner/escaner_gate.dart';
import '../models/menu.dart';
import '../providers/auth_provider.dart';
import '../providers/menu_provider.dart';
import '../widgets/comunes.dart';
import 'gestion_menu_page.dart';

/// Pantalla principal: menú vigente del comedor (RF04) y acceso al escáner
/// en un toque (RNF05).
class MenuDelDiaPage extends StatefulWidget {
  const MenuDelDiaPage({super.key});

  @override
  State<MenuDelDiaPage> createState() => _MenuDelDiaPageState();
}

class _MenuDelDiaPageState extends State<MenuDelDiaPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<MenuProvider>().cargar());
  }

  Future<void> _elegirFecha(MenuProvider mp) async {
    final hoy = DateTime.now();
    final f = await showDatePicker(
      context: context,
      initialDate: mp.fecha,
      firstDate: hoy.subtract(const Duration(days: 30)),
      lastDate: hoy.add(const Duration(days: 60)),
    );
    if (f != null) mp.cargar(f);
  }

  @override
  Widget build(BuildContext context) {
    final mp = context.watch<MenuProvider>();
    final usuario = context.watch<AuthProvider>().usuario;
    final hoy = DateTime.now();
    final esHoy = MenuProvider.formato(mp.fecha) == MenuProvider.formato(hoy);
    final fechaTxt = DateFormat("EEEE d 'de' MMMM", 'es').format(mp.fecha);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menú del día'),
        actions: [
          IconButton(
            tooltip: 'Elegir fecha',
            icon: const Icon(Icons.calendar_month),
            onPressed: () => _elegirFecha(mp),
          ),
          if (usuario?.esEncargado ?? false)
            IconButton(
              tooltip: 'Gestionar menú',
              icon: const Icon(Icons.edit_note),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => GestionMenuPage(fechaInicial: mp.fecha)),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'escanear',
        onPressed: () => onEscanearPressed(context),
        icon: const Icon(Icons.camera_alt),
        label: const Text('Escanear alimento'),
      ),
      body: RefreshIndicator(
        onRefresh: () => mp.cargar(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Card(
              color: NcColores.verdeClaro,
              elevation: 0,
              child: ListTile(
                leading: const Icon(Icons.waving_hand, color: NcColores.verde),
                title: Text('Hola, ${usuario?.nombres ?? ''}'),
                subtitle: Text(
                    '${esHoy ? 'Hoy, ' : ''}${fechaTxt[0].toUpperCase()}${fechaTxt.substring(1)}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => mp.cargar(
                          mp.fecha.subtract(const Duration(days: 1))),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () =>
                          mp.cargar(mp.fecha.add(const Duration(days: 1))),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (mp.cargando && mp.menus.isEmpty)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (mp.error != null)
              MensajeVacio(
                icono: Icons.cloud_off,
                titulo: 'No se pudo cargar el menú',
                detalle: mp.error,
                textoBoton: 'Reintentar',
                onBoton: () => mp.cargar(),
              )
            else if (mp.menus.isEmpty)
              const MensajeVacio(
                icono: Icons.no_meals,
                titulo: 'Aún no se publicó el menú para esta fecha',
                detalle:
                    'El encargado del comedor publicará el desayuno y el almuerzo.',
              )
            else
              ...mp.menus.map((m) => _TarjetaTurno(menu: m)),
            if (mp.ultimaDuracion != null && mp.error == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Actualizado en ${(mp.ultimaDuracion!.inMilliseconds / 1000).toStringAsFixed(2)} s',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaTurno extends StatelessWidget {
  final MenuDiario menu;
  const _TarjetaTurno({required this.menu});

  IconData get _icono => switch (menu.turno) {
        'Desayuno' => Icons.free_breakfast,
        'Almuerzo' => Icons.lunch_dining,
        _ => Icons.dinner_dining,
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: NcColores.verdeClaro,
                  child: Icon(_icono, color: NcColores.verde),
                ),
                const SizedBox(width: 12),
                Text(menu.turno,
                    style: t.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            if (menu.observacion != null && menu.observacion!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(menu.observacion!,
                    style: t.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
              ),
            const Divider(height: 24),
            ...menu.platos.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(Icons.restaurant, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.nombre,
                              style: t.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                          if (p.descripcion != null &&
                              p.descripcion!.isNotEmpty)
                            Text(p.descripcion!),
                          Text('Ingredientes: ${p.ingredientes}',
                              style: t.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (menu.publicadoPor != null)
              Text('Publicado por ${menu.publicadoPor}',
                  style: t.bodySmall?.copyWith(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
