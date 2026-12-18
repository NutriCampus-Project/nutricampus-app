import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/config_provider.dart';
import '../widgets/comunes.dart';
import 'calculadora_meta_page.dart';
import 'diagnostico_page.dart';
import 'info_legal_page.dart';

/// Preferencias de la aplicación: apariencia, meta nutricional e información.
class ConfiguracionPage extends StatelessWidget {
  const ConfiguracionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final config = context.watch<ConfigProvider>();
    return Scaffold(
      appBar: barraSecundaria(context, 'Configuración'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          const TituloSeccion('Apariencia').entrada(0),
          NcTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (final (modo, icono, texto) in const [
                      (ThemeMode.light, Icons.light_mode_rounded, 'Claro'),
                      (ThemeMode.dark, Icons.dark_mode_rounded, 'Oscuro'),
                      (
                        ThemeMode.system,
                        Icons.brightness_auto_rounded,
                        'Sistema',
                      ),
                    ])
                      Expanded(
                        child: _OpcionTema(
                          icono: icono,
                          texto: texto,
                          modo: modo,
                          seleccionado: config.modoTema == modo,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            config.cambiarTema(modo);
                          },
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Con "Sistema" la app sigue el tema de tu celular.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ).entrada(1),
          const SizedBox(height: 24),
          const TituloSeccion('Mi meta nutricional').entrada(2),
          NcTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: NcColores.calorias.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        color: NcColores.calorias,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Calorías diarias',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (c, a) =>
                          ScaleTransition(scale: a, child: c),
                      child: Text(
                        '${config.metaCalorias} kcal',
                        key: ValueKey(config.metaCalorias),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: NcColores.calorias,
                        ),
                      ),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: NcColores.calorias,
                    thumbColor: NcColores.calorias,
                    inactiveTrackColor: NcColores.calorias.withValues(
                      alpha: 0.15,
                    ),
                    overlayColor: NcColores.calorias.withValues(alpha: 0.12),
                    trackHeight: 6,
                  ),
                  child: Slider(
                    value: config.metaCalorias.toDouble(),
                    min: ConfigProvider.metaMinima.toDouble(),
                    max: ConfigProvider.metaMaxima.toDouble(),
                    divisions:
                        (ConfigProvider.metaMaxima -
                            ConfigProvider.metaMinima) ~/
                        50,
                    onChanged: (v) => config.cambiarMeta(v.round()),
                  ),
                ),
                Text(
                  'Se usa para mostrar tu progreso diario en el historial. '
                  'Un adulto joven necesita en promedio entre 2000 y 2500 kcal.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CalculadoraMetaPage(),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  icon: const Icon(Icons.calculate_rounded),
                  label: const Text('Calcular mi meta (IMC)'),
                ),
              ],
            ),
          ).entrada(3),
          const SizedBox(height: 24),
          const TituloSeccion('Notificaciones').entrada(4),
          NcTarjeta(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                SwitchListTile(
                  value: config.recordatorioMenu,
                  activeThumbColor: NcColores.verde,
                  secondary: const Icon(
                    Icons.notifications_active_rounded,
                    color: NcColores.verde,
                  ),
                  title: const Text(
                    'Recordatorio del menú',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Un aviso diario con el desayuno y el almuerzo del comedor.',
                  ),
                  onChanged: (v) async {
                    HapticFeedback.selectionClick();
                    final ok = await config.cambiarRecordatorio(v);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Activa las notificaciones de NutriCampus en los '
                            'ajustes del teléfono.',
                          ),
                        ),
                      );
                    }
                  },
                ),
                if (config.recordatorioMenu) ...[
                  const Divider(indent: 64),
                  ListTile(
                    leading: const Icon(Icons.schedule_rounded),
                    title: const Text('Hora del aviso'),
                    trailing: Text(
                      config.horaRecordatorio.format(context),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: NcColores.verde,
                      ),
                    ),
                    onTap: () async {
                      final h = await showTimePicker(
                        context: context,
                        initialTime: config.horaRecordatorio,
                      );
                      if (h != null) await config.cambiarHoraRecordatorio(h);
                    },
                  ),
                ],
              ],
            ),
          ).entrada(4),
          const SizedBox(height: 24),
          const TituloSeccion('Información').entrada(4),
          NcTarjeta(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                _Opcion(
                  icono: Icons.info_rounded,
                  color: NcColores.proteinas,
                  titulo: 'Acerca de NutriCampus',
                  onTap: () => _abrir(context, InfoLegal.acercaDe),
                ),
                const Divider(indent: 64),
                _Opcion(
                  icono: Icons.privacy_tip_rounded,
                  color: NcColores.verde,
                  titulo: 'Política de privacidad',
                  onTap: () => _abrir(context, InfoLegal.privacidad),
                ),
                const Divider(indent: 64),
                _Opcion(
                  icono: Icons.gavel_rounded,
                  color: NcColores.carbohidratos,
                  titulo: 'Términos de uso',
                  onTap: () => _abrir(context, InfoLegal.terminos),
                ),
                const Divider(indent: 64),
                _Opcion(
                  icono: Icons.speed_rounded,
                  color: NcColores.proteinas,
                  titulo: 'Rendimiento y disponibilidad',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DiagnosticoPage()),
                  ),
                ),
                const Divider(indent: 64),
                _Opcion(
                  icono: Icons.description_rounded,
                  color: NcColores.otros,
                  titulo: 'Licencias de código abierto',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'NutriCampus',
                    applicationVersion: InfoLegal.version,
                    applicationIcon: const Padding(
                      padding: EdgeInsets.all(12),
                      child: LogoNutriCampus(tamano: 64, conSombra: false),
                    ),
                  ),
                ),
              ],
            ),
          ).entrada(5),
          const SizedBox(height: 28),
          Center(
            child: Column(
              children: [
                const LogoNutriCampus(tamano: 44, conSombra: false),
                const SizedBox(height: 8),
                Text(
                  'NutriCampus ${InfoLegal.version}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Hecho en la UNA Puno 💚',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ).entrada(6),
        ],
      ),
    );
  }

  void _abrir(BuildContext context, InfoLegal info) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => InfoLegalPage(info: info)),
  );
}

class _OpcionTema extends StatelessWidget {
  final IconData icono;
  final String texto;
  final ThemeMode modo;
  final bool seleccionado;
  final VoidCallback onTap;

  const _OpcionTema({
    required this.icono,
    required this.texto,
    required this.modo,
    required this.seleccionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final vistaOscura = switch (modo) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    return Presionable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: seleccionado ? nc.verdeSuave : nc.relleno,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: seleccionado ? NcColores.verde : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            // Mini vista previa del tema
            Container(
              height: 64,
              decoration: BoxDecoration(
                color: vistaOscura
                    ? NcPaleta.noche.fondo
                    : NcPaleta.claro.fondo,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: nc.borde),
              ),
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    decoration: BoxDecoration(
                      gradient: NcColores.gradienteMarca,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final ancho in [1.0, 0.6])
                    FractionallySizedBox(
                      widthFactor: ancho,
                      child: Container(
                        height: 7,
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: vistaOscura
                              ? NcPaleta.noche.superficie
                              : const Color(0xFFDDE5E2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Column(
              children: [
                Icon(
                  icono,
                  size: 18,
                  color: seleccionado ? NcColores.verde : nc.tintaSuave,
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    texto,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: seleccionado
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: seleccionado ? NcColores.verde : nc.tinta,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  final IconData icono;
  final Color color;
  final String titulo;
  final VoidCallback? onTap;

  const _Opcion({
    required this.icono,
    required this.color,
    required this.titulo,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    leading: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icono, color: color, size: 20),
    ),
    title: Text(
      titulo,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
    ),
    trailing: Icon(Icons.chevron_right_rounded, color: context.nc.tintaSuave),
  );
}
