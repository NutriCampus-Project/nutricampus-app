import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/config_provider.dart';
import '../providers/escaner_provider.dart';
import '../widgets/avatar_usuario.dart';
import '../widgets/comunes.dart';
import 'configuracion_page.dart';
import 'info_legal_page.dart';

/// Perfil del usuario, accesos rápidos y cierre de sesión.
class PerfilPage extends StatelessWidget {
  const PerfilPage({super.key});

  /// Elegir, tomar o quitar la foto de perfil (se guarda en el celular).
  Future<void> _cambiarFoto(BuildContext context, String correo) async {
    final config = context.read<ConfigProvider>();
    final tieneFoto = config.foto(correo) != null;
    final opcion = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Foto de perfil',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: NcColores.verde,
                ),
                title: const Text('Elegir de la galería'),
                onTap: () => Navigator.pop(ctx, 'galeria'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_rounded,
                  color: NcColores.verde,
                ),
                title: const Text('Tomar una foto'),
                onTap: () => Navigator.pop(ctx, 'camara'),
              ),
              if (tieneFoto)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: NcColores.error,
                  ),
                  title: const Text(
                    'Quitar foto',
                    style: TextStyle(color: NcColores.error),
                  ),
                  onTap: () => Navigator.pop(ctx, 'quitar'),
                ),
            ],
          ),
        ),
      ),
    );
    if (opcion == null) return;
    if (opcion == 'quitar') {
      await config.guardarFoto(correo, null);
      return;
    }
    try {
      final foto = await ImagePicker().pickImage(
        source: opcion == 'camara' ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (foto == null) return;
      await config.guardarFoto(correo, await foto.readAsBytes());
      if (context.mounted) {
        mostrarMensaje(context, 'Foto de perfil actualizada.');
      }
    } catch (_) {
      if (context.mounted) {
        mostrarMensaje(context, 'No se pudo cargar la foto.', error: true);
      }
    }
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: NcColores.error),
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Tendrás que volver a ingresar con tu correo institucional.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: NcColores.error,
              minimumSize: const Size(100, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    context.read<EscanerProvider>().limpiar();
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final u = context.watch<AuthProvider>().usuario;
    final ep = context.watch<EscanerProvider>();
    final config = context.watch<ConfigProvider>();
    if (u == null) return const SizedBox.shrink();
    final oscuro = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ---------- Encabezado ----------
            FondoMarca(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(34),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 64),
                  child: Column(
                    children: [
                      Presionable(
                            onTap: () => _cambiarFoto(context, u.correo),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                AvatarUsuario(usuario: u, tamano: 104),
                                Positioned(
                                  right: -2,
                                  bottom: 2,
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: NcSombras.marca,
                                    ),
                                    child: const Icon(
                                      Icons.photo_camera_rounded,
                                      size: 18,
                                      color: NcColores.verde,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                          .animate()
                          .scale(
                            begin: const Offset(0.6, 0.6),
                            duration: 700.ms,
                            curve: Curves.elasticOut,
                          )
                          .fadeIn(duration: 300.ms),
                      const SizedBox(height: 14),
                      Text(
                        u.nombreCompleto,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ).entrada(1),
                      Text(
                        u.correo,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ).entrada(2),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              u.esEncargado
                                  ? Icons.storefront_rounded
                                  : Icons.school_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              u.esEncargado ? 'Encargado del comedor' : u.rol,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ).entrada(3),
                    ],
                  ),
                ),
              ),
            ),

            // ---------- Estadísticas ----------
            Transform.translate(
              offset: const Offset(0, -40),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: NcTarjeta(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        _Dato(
                          valor: ep.historial.length.toDouble(),
                          etiqueta: 'Análisis',
                          icono: Icons.document_scanner_rounded,
                          color: NcColores.proteinas,
                        ),
                        const VerticalDivider(width: 1),
                        _Dato(
                          valor: ep.resumenHoy.calorias,
                          etiqueta: 'kcal hoy',
                          icono: Icons.local_fire_department_rounded,
                          color: NcColores.calorias,
                        ),
                        const VerticalDivider(width: 1),
                        _Dato(
                          valor: config.metaCalorias.toDouble(),
                          etiqueta: 'Meta diaria',
                          icono: Icons.flag_rounded,
                          color: NcColores.verde,
                        ),
                      ],
                    ),
                  ),
                ).entrada(4),
              ),
            ),

            // ---------- Opciones ----------
            Transform.translate(
              offset: const Offset(0, -20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const TituloSeccion('Preferencias'),
                    NcTarjeta(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          _Opcion(
                            icono: oscuro
                                ? Icons.dark_mode_rounded
                                : Icons.light_mode_rounded,
                            color: const Color(0xFF6366F1),
                            titulo: 'Modo oscuro',
                            trailing: Switch(
                              value: oscuro,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                config.cambiarTema(
                                  v ? ThemeMode.dark : ThemeMode.light,
                                );
                              },
                            ),
                          ),
                          const Divider(indent: 64),
                          _Opcion(
                            icono: Icons.settings_rounded,
                            color: NcColores.verde,
                            titulo: 'Configuración',
                            subtitulo: 'Tema, meta de calorías y más',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ConfiguracionPage(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).entrada(5),
                    const SizedBox(height: 20),
                    const TituloSeccion('NutriCampus'),
                    NcTarjeta(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          const _Opcion(
                            icono: Icons.location_on_rounded,
                            color: NcColores.calorias,
                            titulo: 'Escáner nutricional',
                            subtitulo:
                                'Disponible solo dentro de la Ciudad Universitaria de la UNA Puno.',
                          ),
                          const Divider(indent: 64),
                          _Opcion(
                            icono: Icons.privacy_tip_rounded,
                            color: NcColores.verde,
                            titulo: 'Política de privacidad',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const InfoLegalPage(
                                  info: InfoLegal.privacidad,
                                ),
                              ),
                            ),
                          ),
                          const Divider(indent: 64),
                          _Opcion(
                            icono: Icons.info_rounded,
                            color: NcColores.proteinas,
                            titulo: 'Acerca de',
                            subtitulo:
                                'NutriCampus ${InfoLegal.version} · Grupo 4 · UNA Puno 2026-II',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const InfoLegalPage(
                                  info: InfoLegal.acercaDe,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).entrada(6),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: () => _cerrarSesion(context),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Cerrar sesión'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: NcColores.error,
                        side: BorderSide(
                          color: NcColores.error.withValues(alpha: 0.4),
                        ),
                      ),
                    ).entrada(7),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  final double valor;
  final String etiqueta;
  final IconData icono;
  final Color color;

  const _Dato({
    required this.valor,
    required this.etiqueta,
    required this.icono,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Icon(icono, color: color, size: 22),
        const SizedBox(height: 6),
        ContadorAnimado(
          valor: valor,
          estilo: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        Text(etiqueta, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

class _Opcion extends StatelessWidget {
  final IconData icono;
  final Color color;
  final String titulo;
  final String? subtitulo;
  final VoidCallback? onTap;
  final Widget? trailing;

  const _Opcion({
    required this.icono,
    required this.color,
    required this.titulo,
    this.subtitulo,
    this.onTap,
    this.trailing,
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
    subtitle: subtitulo == null ? null : Text(subtitulo!),
    trailing:
        trailing ??
        (onTap == null
            ? null
            : Icon(Icons.chevron_right_rounded, color: context.nc.tintaSuave)),
  );
}
