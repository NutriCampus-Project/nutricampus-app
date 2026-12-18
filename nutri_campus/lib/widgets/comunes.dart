import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../tema/tema.dart';

export '../tema/tema.dart';

// ---------------------------------------------------------------------------
// Animaciones de entrada
// ---------------------------------------------------------------------------

extension NcEntrada on Widget {
  /// Aparición suave (fundido + desplazamiento) con retardo escalonado.
  Widget entrada([int orden = 0, double desdeY = 0.15]) => animate()
      .fadeIn(
        delay: (60 * orden).ms,
        duration: 420.ms,
        curve: Curves.easeOutCubic,
      )
      .slideY(
        begin: desdeY,
        end: 0,
        delay: (60 * orden).ms,
        duration: 480.ms,
        curve: Curves.easeOutCubic,
      );
}

/// Reduce ligeramente el tamaño del hijo mientras se mantiene presionado.
class Presionable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double escala;

  const Presionable({
    super.key,
    required this.child,
    this.onTap,
    this.escala = 0.96,
  });

  @override
  State<Presionable> createState() => _PresionableState();
}

class _PresionableState extends State<Presionable> {
  bool _abajo = false;

  void _set(bool v) {
    if (widget.onTap != null && _abajo != v) setState(() => _abajo = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => _set(true),
    onTapUp: (_) => _set(false),
    onTapCancel: () => _set(false),
    onTap: widget.onTap,
    child: AnimatedScale(
      scale: _abajo ? widget.escala : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

// ---------------------------------------------------------------------------
// Marca
// ---------------------------------------------------------------------------

/// Logo de NutriCampus (ícono redondeado de la app).
class LogoNutriCampus extends StatelessWidget {
  final double tamano;
  final bool conSombra;
  const LogoNutriCampus({super.key, this.tamano = 88, this.conSombra = true});

  @override
  Widget build(BuildContext context) => Container(
    width: tamano,
    height: tamano,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(tamano * 0.24),
      boxShadow: conSombra
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: tamano * 0.25,
                offset: Offset(0, tamano * 0.1),
              ),
            ]
          : null,
    ),
    child: Image.asset(
      'assets/branding/logo_app.png',
      width: tamano,
      height: tamano,
      fit: BoxFit.contain,
    ),
  );
}

/// Fondo con gradiente de marca y círculos decorativos.
class FondoMarca extends StatelessWidget {
  final Widget? child;
  final BorderRadius? borderRadius;
  final Gradient gradiente;

  const FondoMarca({
    super.key,
    this.child,
    this.borderRadius,
    this.gradiente = NcColores.gradienteProfundo,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: borderRadius ?? BorderRadius.zero,
    child: DecoratedBox(
      decoration: BoxDecoration(gradient: gradiente),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            right: -40,
            child: _Burbuja(tamano: 200, alfa: 0.10),
          ),
          Positioned(
            bottom: -70,
            left: -50,
            child: _Burbuja(tamano: 180, alfa: 0.08),
          ),
          Positioned(
            top: 40,
            left: 120,
            child: _Burbuja(tamano: 36, alfa: 0.10),
          ),
          ?child,
        ],
      ),
    ),
  );
}

class _Burbuja extends StatelessWidget {
  final double tamano;
  final double alfa;
  const _Burbuja({required this.tamano, required this.alfa});

  @override
  Widget build(BuildContext context) => Container(
    width: tamano,
    height: tamano,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alfa),
    ),
  );
}

// ---------------------------------------------------------------------------
// Contenedores
// ---------------------------------------------------------------------------

/// Tarjeta blanca con esquinas redondeadas y sombra suave.
class NcTarjeta extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradiente;

  const NcTarjeta({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.gradiente,
  });

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(22);
    final contenido = Container(
      decoration: BoxDecoration(
        color: gradiente == null ? (color ?? context.nc.superficie) : null,
        gradient: gradiente,
        borderRadius: radio,
        boxShadow: NcSombras.suaveDe(context),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radio,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    return contenido;
  }
}

/// Título de sección con acción opcional.
class TituloSeccion extends StatelessWidget {
  final String texto;
  final Widget? accion;
  const TituloSeccion(this.texto, {super.key, this.accion});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12, top: 4),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            gradient: NcColores.gradienteMarca,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texto,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        ?accion,
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Botones
// ---------------------------------------------------------------------------

/// Botón principal con gradiente, sombra y animación al presionar.
class BotonGradiente extends StatelessWidget {
  final String texto;
  final IconData? icono;
  final VoidCallback? onPressed;
  final bool cargando;
  final Gradient gradiente;

  const BotonGradiente({
    super.key,
    required this.texto,
    this.icono,
    this.onPressed,
    this.cargando = false,
    this.gradiente = NcColores.gradienteMarca,
  });

  @override
  Widget build(BuildContext context) {
    final activo = onPressed != null && !cargando;
    return Presionable(
      onTap: activo ? onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: 56,
        decoration: BoxDecoration(
          gradient: gradiente,
          borderRadius: BorderRadius.circular(18),
          boxShadow: activo ? NcSombras.marca : null,
        ),
        foregroundDecoration: BoxDecoration(
          color: activo || cargando
              ? Colors.transparent
              : Colors.white.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.center,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: a, child: c),
          ),
          child: cargando
              ? const SizedBox(
                  key: ValueKey('cargando'),
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: Colors.white,
                  ),
                )
              : Row(
                  key: const ValueKey('texto'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icono != null) ...[
                      Icon(icono, color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          texto,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Nutrición
// ---------------------------------------------------------------------------

/// Número que se anima desde 0 hasta su valor.
class ContadorAnimado extends StatelessWidget {
  final double valor;
  final int decimales;
  final TextStyle? estilo;
  final String sufijo;
  final Duration duracion;

  const ContadorAnimado({
    super.key,
    required this.valor,
    this.decimales = 0,
    this.estilo,
    this.sufijo = '',
    this.duracion = const Duration(milliseconds: 1100),
  });

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: valor),
    duration: duracion,
    curve: Curves.easeOutCubic,
    builder: (_, v, _) =>
        Text('${v.toStringAsFixed(decimales)}$sufijo', style: estilo),
  );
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
      padding: EdgeInsets.symmetric(
        vertical: grande ? 16 : 12,
        horizontal: grande ? 10 : 8,
      ),
      decoration: BoxDecoration(
        color: context.nc.superficie,
        borderRadius: BorderRadius.circular(18),
        boxShadow: NcSombras.suaveDe(context),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(grande ? 10 : 8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icono, color: color, size: grande ? 22 : 18),
          ),
          const SizedBox(height: 8),
          FittedBox(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                ContadorAnimado(
                  valor: valor,
                  decimales: valor >= 100 ? 0 : 1,
                  estilo: (grande ? texto.titleLarge : texto.titleMedium)
                      ?.copyWith(
                        color: context.nc.tinta,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 3),
                Text(
                  unidad,
                  style: texto.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            etiqueta,
            style: texto.bodySmall?.copyWith(fontSize: 11.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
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
          icono: Icons.local_fire_department_rounded,
          grande: grande,
        ).entrada(0),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: MacroTile(
          etiqueta: 'Proteínas',
          valor: proteinas,
          unidad: 'g',
          color: NcColores.proteinas,
          icono: Icons.fitness_center_rounded,
          grande: grande,
        ).entrada(1),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: MacroTile(
          etiqueta: 'Carbohidratos',
          valor: carbohidratos,
          unidad: 'g',
          color: NcColores.carbohidratos,
          icono: Icons.grain_rounded,
          grande: grande,
        ).entrada(2),
      ),
    ],
  );
}

/// Segmento de un gráfico de anillo.
class SegmentoAnillo {
  final double valor;
  final Color color;
  const SegmentoAnillo(this.valor, this.color);
}

/// Gráfico de anillo animado (distribución de energía del plato).
class AnilloMacros extends StatelessWidget {
  final List<SegmentoAnillo> segmentos;
  final double tamano;
  final double grosor;
  final Widget? centro;
  final Color? fondo;

  const AnilloMacros({
    super.key,
    required this.segmentos,
    this.tamano = 140,
    this.grosor = 14,
    this.centro,
    this.fondo,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: tamano,
    height: tamano,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1300),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => CustomPaint(
        painter: _PintorAnillo(
          segmentos,
          grosor,
          t,
          fondo ?? context.nc.relleno,
        ),
        child: child,
      ),
      child: Center(child: centro),
    ),
  );
}

class _PintorAnillo extends CustomPainter {
  final List<SegmentoAnillo> segmentos;
  final double grosor;
  final double progreso;
  final Color fondo;

  _PintorAnillo(this.segmentos, this.grosor, this.progreso, this.fondo);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      grosor / 2,
      grosor / 2,
      size.width - grosor,
      size.height - grosor,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..color = fondo;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);

    final total = segmentos.fold<double>(0, (s, e) => s + e.valor);
    if (total <= 0) return;
    const separacion = 0.06;
    var inicio = -math.pi / 2;
    final barrido = math.pi * 2 * progreso;
    for (final s in segmentos) {
      if (s.valor <= 0) continue;
      final angulo = barrido * (s.valor / total);
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round
        ..color = s.color;
      final dibujar = math.max(0.0, angulo - separacion);
      if (dibujar > 0) {
        canvas.drawArc(rect, inicio + separacion / 2, dibujar, false, p);
      }
      inicio += angulo;
    }
  }

  @override
  bool shouldRepaint(_PintorAnillo old) =>
      old.progreso != progreso || old.segmentos != segmentos;
}

/// Leyenda de un color con texto.
class Leyenda extends StatelessWidget {
  final Color color;
  final String texto;
  final String? valor;
  const Leyenda({
    super.key,
    required this.color,
    required this.texto,
    this.valor,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: TextStyle(fontSize: 13, color: context.nc.tintaSuave),
          ),
        ),
        if (valor != null)
          Text(
            valor!,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Estados
// ---------------------------------------------------------------------------

/// Bloque gris con brillo animado mientras se cargan datos.
class Esqueleto extends StatelessWidget {
  final double alto;
  final double? ancho;
  final double radio;
  const Esqueleto({super.key, this.alto = 16, this.ancho, this.radio = 12});

  @override
  Widget build(BuildContext context) =>
      Container(
            height: alto,
            width: ancho,
            decoration: BoxDecoration(
              color: context.nc.relleno,
              borderRadius: BorderRadius.circular(radio),
            ),
          )
          .animate(onPlay: (c) => c.repeat())
          .shimmer(
            duration: 1300.ms,
            color: Colors.white.withValues(
              alpha: context.nc.oscuro ? 0.08 : 0.7,
            ),
          );
}

/// Tarjetas esqueleto para listas en carga.
class ListaEsqueleto extends StatelessWidget {
  final int cantidad;
  final double alto;
  const ListaEsqueleto({super.key, this.cantidad = 3, this.alto = 120});

  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(
      cantidad,
      (i) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Esqueleto(alto: alto, radio: 22),
      ),
    ),
  );
}

/// Mensaje centrado para estados vacíos o errores.
class MensajeVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String? detalle;
  final String? textoBoton;
  final VoidCallback? onBoton;
  final Color color;

  const MensajeVacio({
    super.key,
    required this.icono,
    required this.titulo,
    this.detalle,
    this.textoBoton,
    this.onBoton,
    this.color = NcColores.verde,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      color.withValues(alpha: 0.18),
                      color.withValues(alpha: 0.04),
                    ],
                  ),
                ),
                child: Icon(icono, size: 48, color: color),
              )
              .animate()
              .scale(
                begin: const Offset(0.6, 0.6),
                duration: 600.ms,
                curve: Curves.elasticOut,
              )
              .fadeIn(duration: 300.ms),
          const SizedBox(height: 18),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ).entrada(1),
          if (detalle != null) ...[
            const SizedBox(height: 6),
            Text(
              detalle!,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.nc.tintaSuave, height: 1.45),
            ).entrada(2),
          ],
          if (textoBoton != null && onBoton != null) ...[
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              onPressed: onBoton,
              style: FilledButton.styleFrom(
                minimumSize: const Size(160, 48),
                backgroundColor: context.nc.verdeSuave,
                foregroundColor: Theme.of(context).colorScheme.primary,
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(textoBoton!),
            ).entrada(3),
          ],
        ],
      ),
    ),
  );
}

void mostrarMensaje(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(texto)),
          ],
        ),
        backgroundColor: error ? NcColores.error : NcColores.verdeOscuro,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
}

/// Barra superior simple para pantallas secundarias.
PreferredSizeWidget barraSecundaria(
  BuildContext context,
  String titulo, {
  List<Widget>? acciones,
}) => AppBar(
  title: Text(titulo),
  leading: Navigator.canPop(context)
      ? Padding(
          padding: const EdgeInsets.only(left: 8),
          child: IconButton(
            style: IconButton.styleFrom(
              backgroundColor: context.nc.superficie,
              shadowColor: Colors.black12,
              elevation: 2,
            ),
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.maybePop(context),
          ),
        )
      : null,
  actions: acciones,
);
