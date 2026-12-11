import 'package:flutter/material.dart';

/// Colores de la marca NutriCampus.
class NcColores {
  static const verde = Color(0xFF2E7D32);
  static const verdeClaro = Color(0xFFE8F5E9);
  static const calorias = Color(0xFFE65100);
  static const proteinas = Color(0xFF1565C0);
  static const carbohidratos = Color(0xFF6A1B9A);
}

/// Tarjeta con un valor nutricional (kcal, g).
class MacroTile extends StatelessWidget {
  final String etiqueta;
  final double valor;
  final String unidad;
  final Color color;
  final IconData icono;
  final bool grande;

  const MacroTile({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.unidad,
    required this.color,
    required this.icono,
    this.grande = false,
  });

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.all(grande ? 14 : 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Icon(icono, color: color, size: grande ? 26 : 20),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              '${valor.toStringAsFixed(valor >= 100 ? 0 : 1)} $unidad',
              style: (grande ? texto.titleLarge : texto.titleMedium)
                  ?.copyWith(color: color, fontWeight: FontWeight.bold),
            ),
          ),
          Text(etiqueta, style: texto.bodySmall),
        ],
      ),
    );
  }
}

/// Fila con calorías, proteínas y carbohidratos.
class FilaMacros extends StatelessWidget {
  final double calorias;
  final double proteinas;
  final double carbohidratos;
  final bool grande;

  const FilaMacros({
    super.key,
    required this.calorias,
    required this.proteinas,
    required this.carbohidratos,
    this.grande = false,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: MacroTile(
              etiqueta: 'Calorías',
              valor: calorias,
              unidad: 'kcal',
              color: NcColores.calorias,
              icono: Icons.local_fire_department,
              grande: grande,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: MacroTile(
              etiqueta: 'Proteínas',
              valor: proteinas,
              unidad: 'g',
              color: NcColores.proteinas,
              icono: Icons.fitness_center,
              grande: grande,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: MacroTile(
              etiqueta: 'Carbohidratos',
              valor: carbohidratos,
              unidad: 'g',
              color: NcColores.carbohidratos,
              icono: Icons.grain,
              grande: grande,
            ),
          ),
        ],
      );
}

/// Mensaje centrado para estados vacíos o errores.
class MensajeVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String? detalle;
  final String? textoBoton;
  final VoidCallback? onBoton;

  const MensajeVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.detalle,
    this.textoBoton,
    this.onBoton,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(titulo,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium),
              if (detalle != null) ...[
                const SizedBox(height: 6),
                Text(detalle!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600)),
              ],
              if (textoBoton != null && onBoton != null) ...[
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: onBoton,
                  icon: const Icon(Icons.refresh),
                  label: Text(textoBoton!),
                ),
              ],
            ],
          ),
        ),
      );
}

void mostrarMensaje(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: error ? Colors.red.shade700 : null,
      behavior: SnackBarBehavior.floating,
    ));
}
