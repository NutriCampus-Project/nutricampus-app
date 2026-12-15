import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/usuario.dart';
import '../providers/config_provider.dart';

/// Avatar del usuario: su foto de perfil o, si no tiene, sus iniciales sobre
/// un gradiente de color propio (calculado a partir del correo).
class AvatarUsuario extends StatelessWidget {
  final Usuario usuario;
  final double tamano;
  final bool borde;

  const AvatarUsuario({
    super.key,
    required this.usuario,
    this.tamano = 48,
    this.borde = true,
  });

  static const _paletas = [
    [Color(0xFFF97316), Color(0xFFDB2777)],
    [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    [Color(0xFF0EA5E9), Color(0xFF2563EB)],
    [Color(0xFFF59E0B), Color(0xFFEA580C)],
    [Color(0xFFEC4899), Color(0xFF9333EA)],
    [Color(0xFF14B8A6), Color(0xFF0284C7)],
  ];

  /// Iniciales del nombre; si faltan, se toman del correo (ana.quispe@ → AQ).
  static String iniciales(Usuario u) {
    final ini = u.iniciales.trim();
    if (ini.isNotEmpty) return ini;
    final local = u.correo.split('@').first;
    final partes = local
        .split(RegExp(r'[._\-0-9]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '?';
    return partes.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final foto = context.watch<ConfigProvider>().foto(usuario.correo);
    final semilla = usuario.correo.codeUnits.fold<int>(0, (a, b) => a + b);
    final colores = _paletas[semilla % _paletas.length];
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
        image: foto == null
            ? null
            : DecorationImage(image: MemoryImage(foto), fit: BoxFit.cover),
      ),
      alignment: Alignment.center,
      child: foto != null
          ? null
          : Text(
              iniciales(usuario),
              style: TextStyle(
                color: Colors.white,
                fontSize: tamano * 0.36,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
    );
  }
}
