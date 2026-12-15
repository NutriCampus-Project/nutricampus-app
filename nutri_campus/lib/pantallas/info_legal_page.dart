import 'package:flutter/material.dart';

import '../widgets/comunes.dart';

/// Textos informativos de la app (acerca de, privacidad y términos).
enum InfoLegal {
  acercaDe('Acerca de NutriCampus', Icons.info_rounded, NcColores.proteinas, [
    (
      '¿Qué es NutriCampus?',
      'NutriCampus es el sistema de información y análisis nutricional '
          'inteligente de los servicios de alimentación de la Universidad '
          'Nacional del Altiplano (UNA Puno). Te permite consultar el menú '
          'diario del comedor universitario y estimar el aporte nutricional '
          'de tus platos con inteligencia artificial.',
    ),
    (
      'Funciones principales',
      '• Menú del día del comedor (desayuno, almuerzo y cena).\n'
          '• Escáner nutricional con IA, disponible dentro del campus.\n'
          '• Historial de tus análisis y resumen diario de calorías, '
          'proteínas y carbohidratos.\n'
          '• Gestión del menú para el encargado del comedor.\n'
          '• Modo claro y oscuro, y meta diaria de calorías personalizable.',
    ),
    (
      'Equipo',
      'Proyecto desarrollado en el curso de Ingeniería de Software · '
          'Grupo 4 · UNA Puno 2026-II.',
    ),
  ]),
  privacidad(
    'Política de privacidad',
    Icons.privacy_tip_rounded,
    NcColores.verde,
    [
      (
        'Datos que recopilamos',
        '• Datos de tu cuenta: nombres, apellidos, correo institucional y rol '
            'en la universidad.\n'
            '• Fotografías de los platos que decides analizar.\n'
            '• Tu ubicación aproximada, solo en el momento de usar el escáner, '
            'para verificar que estás dentro del campus.',
      ),
      (
        'Para qué los usamos',
        'Usamos estos datos únicamente para iniciar tu sesión, validar el uso '
            'del escáner dentro de la Ciudad Universitaria, estimar el aporte '
            'nutricional de tus platos y mostrarte tu historial. No vendemos '
            'ni compartimos tus datos con fines publicitarios.',
      ),
      (
        'Procesamiento con inteligencia artificial',
        'Las fotografías se envían de forma segura al servidor de NutriCampus, '
            'que puede apoyarse en un proveedor de inteligencia artificial para '
            'identificar los alimentos. Los valores obtenidos son estimaciones '
            'y no reemplazan la evaluación de un profesional de la nutrición.',
      ),
      (
        'Ubicación',
        'La ubicación no se rastrea en segundo plano. Solo se consulta cuando '
            'pulsas "Escanear alimento" y se guarda junto al análisis como '
            'evidencia de que se realizó dentro del campus.',
      ),
      (
        'Tus derechos',
        'Puedes eliminar cualquier análisis desde tu historial. Para eliminar '
            'tu cuenta y todos tus datos, comunícate con el equipo de '
            'NutriCampus de la UNA Puno.',
      ),
    ],
  ),
  terminos('Términos de uso', Icons.gavel_rounded, NcColores.carbohidratos, [
    (
      'Uso de la aplicación',
      'NutriCampus está dirigida a la comunidad universitaria de la UNA '
          'Puno. Debes registrarte con tu correo institucional y mantener la '
          'confidencialidad de tu contraseña.',
    ),
    (
      'Información nutricional',
      'Los valores nutricionales son estimaciones automáticas con fines '
          'informativos y educativos. No constituyen consejo médico ni '
          'nutricional profesional.',
    ),
    (
      'Responsabilidades',
      'Te comprometes a usar el escáner de forma adecuada y a no subir '
          'imágenes que no correspondan a alimentos. El menú publicado es '
          'responsabilidad del encargado del comedor universitario.',
    ),
  ]);

  final String titulo;
  final IconData icono;
  final Color color;
  final List<(String, String)> secciones;

  const InfoLegal(this.titulo, this.icono, this.color, this.secciones);

  static const version = 'v1.1.0';
}

class InfoLegalPage extends StatelessWidget {
  final InfoLegal info;
  const InfoLegalPage({super.key, required this.info});

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    return Scaffold(
      appBar: barraSecundaria(context, info.titulo),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: info.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(info.icono, size: 44, color: info.color),
            ),
          ).entrada(0),
          const SizedBox(height: 20),
          for (var i = 0; i < info.secciones.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: NcTarjeta(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.secciones[i].$1,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      info.secciones[i].$2,
                      style: TextStyle(
                        color: nc.tintaSuave,
                        height: 1.55,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ).entrada(i + 1),
            ),
          const SizedBox(height: 8),
          Text(
            'Última actualización: diciembre de 2026',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
