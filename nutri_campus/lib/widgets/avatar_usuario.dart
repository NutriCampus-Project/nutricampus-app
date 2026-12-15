import 'package:flutter/material.dart';

import '../models/usuario.dart';

/// Avatar del usuario: la inicial de su nombre sobre un gradiente de color
/// propio (calculado a partir del correo).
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

  /// Primera letra del nombre; si falta, la del correo.
  static String inicial(Usuario u) {
    final base = u.nombres.trim().isNotEmpty ? u.nombres.trim() : u.correo;
    return base.isEmpty ? '?' : base[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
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
      ),
      alignment: Alignment.center,
      child: Text(
        inicial(usuario),
        style: TextStyle(
          color: Colors.white,
          fontSize: tamano * 0.44,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
