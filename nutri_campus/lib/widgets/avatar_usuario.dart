import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/usuario.dart';
import '../providers/config_provider.dart';

/// Avatar del usuario: un ícono de comida sobre un gradiente de color.
/// Si el usuario no eligió uno, se le asigna al azar a partir de su correo
/// (siempre el mismo para el mismo correo).
class AvatarUsuario extends StatelessWidget {
  final Usuario usuario;
  final double tamano;
  final bool borde;

  /// Fuerza un ícono concreto (para el selector).
  final int? indice;

  const AvatarUsuario({
    super.key,
    required this.usuario,
    this.tamano = 48,
    this.borde = true,
    this.indice,
  });

  static const iconos = [
    '🍎', '🥑', '🥕', '🍌', '🍓', '🥦', //
    '🍇', '🍊', '🍉', '🥝', '🍍', '🌽', //
    '🍒', '🍋', '🥥', '🍑', '🫐', '🥗', //
  ];

  static const _paletas = [
    [Color(0xFFF97316), Color(0xFFDB2777)],
    [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    [Color(0xFF0EA5E9), Color(0xFF2563EB)],
    [Color(0xFFF59E0B), Color(0xFFEA580C)],
    [Color(0xFFEC4899), Color(0xFF9333EA)],
    [Color(0xFF14B8A6), Color(0xFF0284C7)],
    [Color(0xFF10B981), Color(0xFF047857)],
  ];

  /// Número estable calculado a partir del correo.
  static int semilla(String correo) {
    var h = 7;
    for (final c in correo.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }

  /// Ícono que le toca al usuario (el elegido o el asignado al azar).
  static int indiceDe(BuildContext context, Usuario u) {
    final elegido = context.watch<ConfigProvider>().avatarDe(u.correo);
    if (elegido != null && elegido >= 0 && elegido < iconos.length) {
      return elegido;
    }
    return semilla(u.correo) % iconos.length;
  }

  @override
  Widget build(BuildContext context) {
    final i = indice ?? indiceDe(context, usuario);
    final colores = _paletas[i % _paletas.length];
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colores,
        ),
        border: borde
            ? Border.all(color: Colors.white, width: tamano * 0.045)
            : null,
        boxShadow: [
          BoxShadow(
            color: colores.last.withValues(alpha: 0.35),
            blurRadius: tamano * 0.25,
            offset: Offset(0, tamano * 0.08),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        iconos[i],
        style: TextStyle(fontSize: tamano * 0.5, height: 1.1),
      ),
    );
  }
}

/// Hoja para que el usuario elija su ícono.
Future<void> elegirAvatar(BuildContext context, Usuario u) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final actual = AvatarUsuario.indiceDe(ctx, u);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Elige tu ícono',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < AvatarUsuario.iconos.length; i++)
                    GestureDetector(
                      onTap: () {
                        ctx.read<ConfigProvider>().cambiarAvatar(u.correo, i);
                        Navigator.pop(ctx);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: i == actual
                                ? Theme.of(ctx).colorScheme.primary
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: AvatarUsuario(
                          usuario: u,
                          tamano: 52,
                          borde: false,
                          indice: i,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
