import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../escaner/escaner_gate.dart';
import '../models/menu.dart';
import '../models/usuario.dart';
import '../providers/auth_provider.dart';
import '../providers/config_provider.dart';
import '../providers/menu_provider.dart';
import '../widgets/avatar_usuario.dart';
import '../widgets/comunes.dart';
import 'configuracion_page.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cargarHoy();
      // Meta calórica y agua guardadas en el servidor (RF17, RF18).
      context.read<ConfigProvider>().sincronizar();
    });
    _reloj = Timer.periodic(const Duration(minutes: 1), (_) {
      final nuevo = saludoSegunHora();
      if (nuevo != _saludo && mounted) setState(() => _saludo = nuevo);
    });
  }

  /// Descarga el menú y, si es el de hoy, lo usa en el recordatorio del día.
  Future<void> _cargarHoy() async {
    final mp = context.read<MenuProvider>();
    final config = context.read<ConfigProvider>();
    await mp.cargar();
    final hoy = DateTime.now();
    if (mp.error != null ||
        mp.fecha.year != hoy.year ||
        mp.fecha.month != hoy.month ||
        mp.fecha.day != hoy.day) {
      return;
    }
    await config.avisarMenuDeHoy({
      for (final m in mp.menus)
        if (m.platos.isNotEmpty) m.turno: [for (final p in m.platos) p.nombre],
    });
  }

  // Actualiza el saludo cuando cambia la franja horaria (días/tardes/noches).
  late final Timer _reloj;
  String _saludo = saludoSegunHora();

  @override
  void dispose() {
    _reloj.cancel();
    super.dispose();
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: const _BotonEscanear()
            .animate()
            .slideY(
              begin: 1.5,
              end: 0,
              delay: 300.ms,
              duration: 600.ms,
              curve: Curves.easeOutBack,
            )
            .fadeIn(delay: 300.ms),
        body: RefreshIndicator(
          color: NcColores.verde,
          edgeOffset: 120,
          onRefresh: () => mp.cargar(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: _Encabezado(
                  saludo: _saludo,
                  nombre: usuario?.nombres ?? '',
                  usuario: usuario,
                  esEncargado: usuario?.esEncargado ?? false,
                  fecha: mp.fecha,
                  onFecha: (d) => mp.cargar(d),
                  onCalendario: () => _elegirFecha(mp),
                  onGestionar: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GestionMenuPage(fechaInicial: mp.fecha),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 120),
                sliver: SliverList.list(
                  children: [
                    const _ConsejoDelDia().entrada(0),
                    const SizedBox(height: 14),
                    const _TarjetaAgua().entrada(1),
                    const SizedBox(height: 22),
                    TituloSeccion(
                      _tituloFecha(mp.fecha),
                      accion: mp.cargando && mp.menus.isNotEmpty
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      switchInCurve: Curves.easeOutCubic,
                      child: _contenido(mp),
                    ),
                    if (mp.ultimaDuracion != null && mp.error == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              size: 14,
                              color: context.nc.tintaSuave,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Actualizado en ${(mp.ultimaDuracion!.inMilliseconds / 1000).toStringAsFixed(2)} s',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _tituloFecha(DateTime f) {
    final hoy = DateTime.now();
    final d = DateTime(
      f.year,
      f.month,
      f.day,
    ).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
    final txt = DateFormat("EEEE d 'de' MMMM", 'es').format(f);
    final cap = '${txt[0].toUpperCase()}${txt.substring(1)}';
    return switch (d) {
      0 => 'Hoy · $cap',
      1 => 'Mañana · $cap',
      -1 => 'Ayer · $cap',
      _ => cap,
    };
  }

  Widget _contenido(MenuProvider mp) {
    if (mp.cargando && mp.menus.isEmpty) {
      return const ListaEsqueleto(key: ValueKey('carga'), alto: 170);
    }
    if (mp.error != null) {
      return MensajeVacio(
        key: const ValueKey('error'),
        icono: Icons.cloud_off_rounded,
        titulo: 'No se pudo cargar el menú',
        detalle: mp.error,
        textoBoton: 'Reintentar',
        onBoton: () => mp.cargar(),
        color: NcColores.error,
      );
    }
    if (mp.menus.isEmpty) {
      return const MensajeVacio(
        key: ValueKey('vacio'),
        icono: Icons.no_meals_rounded,
        titulo: 'Aún no se publicó el menú para esta fecha',
        detalle:
            'El encargado del comedor publicará el desayuno y el almuerzo.',
      );
    }
    return Column(
      key: ValueKey('menus-${MenuProvider.formato(mp.fecha)}'),
      children: [
        for (var i = 0; i < mp.menus.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _TarjetaTurno(menu: mp.menus[i]).entrada(i + 1),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _Encabezado extends StatelessWidget {
  final String saludo;
  final String nombre;
  final Usuario? usuario;
  final bool esEncargado;
  final DateTime fecha;
  final ValueChanged<DateTime> onFecha;
  final VoidCallback onCalendario;
  final VoidCallback onGestionar;

  const _Encabezado({
    required this.saludo,
    required this.nombre,
    required this.usuario,
    required this.esEncargado,
    required this.fecha,
    required this.onFecha,
    required this.onCalendario,
    required this.onGestionar,
  });

  @override
  Widget build(BuildContext context) {
    final blanco70 = Colors.white.withValues(alpha: 0.78);
    return FondoMarca(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (usuario != null)
                    AvatarUsuario(usuario: usuario!, tamano: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          saludo,
                          style: TextStyle(color: blanco70, fontSize: 13),
                        ),
                        Text(
                          'Hola, $nombre',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _BotonHeader(
                    icono: Icons.calendar_month_rounded,
                    tooltip: 'Elegir fecha',
                    onTap: onCalendario,
                  ),
                  if (esEncargado)
                    _BotonHeader(
                      icono: Icons.edit_note_rounded,
                      tooltip: 'Gestionar menú',
                      onTap: onGestionar,
                    ),
                  _BotonHeader(
                    icono: Icons.settings_rounded,
                    tooltip: 'Configuración',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ConfiguracionPage(),
                      ),
                    ),
                  ),
                ],
              ).entrada(0, -0.3),
              const SizedBox(height: 22),
              const Text(
                'Menú del día',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ).entrada(1),
              Text(
                'Comedor universitario · UNA Puno',
                style: TextStyle(color: blanco70, fontSize: 13),
              ).entrada(2),
              const SizedBox(height: 18),
              _TiraSemana(fecha: fecha, onFecha: onFecha).entrada(3),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonHeader extends StatelessWidget {
  final IconData icono;
  final String tooltip;
  final VoidCallback onTap;
  const _BotonHeader({
    required this.icono,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 6),
    child: IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      color: Colors.white,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.15),
      ),
      icon: Icon(icono),
    ),
  );
}

/// Tira de 7 días alrededor de la fecha elegida.
class _TiraSemana extends StatelessWidget {
  final DateTime fecha;
  final ValueChanged<DateTime> onFecha;
  const _TiraSemana({required this.fecha, required this.onFecha});

  @override
  Widget build(BuildContext context) {
    final hoy = DateTime.now();
    final base = DateTime(fecha.year, fecha.month, fecha.day);
    final dias = List.generate(7, (i) => base.add(Duration(days: i - 3)));
    return Row(
      children: [
        for (final d in dias)
          Expanded(
            child: _Dia(
              dia: d,
              seleccionado: d == base,
              esHoy:
                  d.year == hoy.year &&
                  d.month == hoy.month &&
                  d.day == hoy.day,
              onTap: () {
                HapticFeedback.selectionClick();
                onFecha(d);
              },
            ),
          ),
      ],
    );
  }
}

class _Dia extends StatelessWidget {
  final DateTime dia;
  final bool seleccionado;
  final bool esHoy;
  final VoidCallback onTap;

  const _Dia({
    required this.dia,
    required this.seleccionado,
    required this.esHoy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final semana = DateFormat('EEE', 'es').format(dia).replaceAll('.', '');
    final colorTexto = seleccionado ? NcColores.verde : Colors.white;
    return Presionable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: seleccionado
              ? Colors.white
              : Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
          boxShadow: seleccionado
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Text(
              semana.isEmpty
                  ? ''
                  : '${semana[0].toUpperCase()}${semana.substring(1)}',
              style: TextStyle(
                color: colorTexto.withValues(alpha: seleccionado ? 1 : 0.8),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${dia.day}',
              style: TextStyle(
                color: colorTexto,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: esHoy
                    ? (seleccionado ? NcColores.verde : Colors.white)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón flotante del escáner (RNF05: un toque desde el inicio).
class _BotonEscanear extends StatelessWidget {
  const _BotonEscanear();

  @override
  Widget build(BuildContext context) => Presionable(
    onTap: () {
      HapticFeedback.mediumImpact();
      onEscanearPressed(context);
    },
    child: Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 26),
      decoration: BoxDecoration(
        gradient: NcColores.gradienteMarca,
        borderRadius: BorderRadius.circular(30),
        boxShadow: NcSombras.marca,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 1.2,
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.center_focus_strong_rounded,
            color: Colors.white,
            size: 24,
          ),
          SizedBox(width: 10),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Escanear alimento',
                maxLines: 1,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Consejo nutricional que cambia cada día.
class _ConsejoDelDia extends StatelessWidget {
  const _ConsejoDelDia();

  static const _consejos = [
    (
      'Hidrátate',
      'Bebe al menos 8 vasos de agua al día; en la altura de Puno el cuerpo pierde más líquido.',
    ),
    (
      'Quinua, superalimento',
      'La quinua aporta proteína completa y hierro. ¡Inclúyela en tu almuerzo!',
    ),
    (
      'Plato equilibrado',
      'Llena la mitad de tu plato con verduras, un cuarto con proteína y un cuarto con cereales.',
    ),
    (
      'Desayuna bien',
      'Un buen desayuno mejora tu concentración en clases durante toda la mañana.',
    ),
    (
      'Fruta de postre',
      'Prefiere frutas frescas en lugar de postres azucarados.',
    ),
    (
      'Come despacio',
      'Mastica bien y tómate al menos 20 minutos para comer; te sentirás satisfecho antes.',
    ),
    (
      'Menos sal',
      'Reduce el consumo de sal y evita los snacks muy procesados entre comidas.',
    ),
    (
      'Pescado del lago',
      'La trucha es rica en omega 3 y proteína de alta calidad.',
    ),
    (
      'Muévete',
      'Camina por el campus al menos 30 minutos al día para complementar tu alimentación.',
    ),
    (
      'Legumbres',
      'Lentejas, habas y frejoles aportan fibra, hierro y proteína vegetal.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final hoy = DateTime.now();
    final n = hoy.difference(DateTime(hoy.year)).inDays % _consejos.length;
    final (titulo, texto) = _consejos[n];
    final nc = context.nc;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: nc.superficie,
        borderRadius: BorderRadius.circular(22),
        boxShadow: NcSombras.suaveDe(context),
      ),
      child: Row(
        children: [
          Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.lightbulb_rounded, color: Colors.white),
              )
              .animate(delay: 600.ms)
              .rotate(
                begin: -0.05,
                end: 0,
                duration: 500.ms,
                curve: Curves.elasticOut,
              ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CONSEJO DEL DÍA · $titulo'.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD97706),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  texto,
                  style: TextStyle(fontSize: 13, height: 1.4, color: nc.tinta),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _TarjetaTurno extends StatelessWidget {
  final MenuDiario menu;
  const _TarjetaTurno({required this.menu});

  IconData get _icono => switch (menu.turno) {
    'Desayuno' => Icons.free_breakfast_rounded,
    _ => Icons.lunch_dining_rounded,
  };

  String get _horario => switch (menu.turno) {
    'Desayuno' => 'Mañana',
    _ => 'Mediodía',
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final nc = context.nc;
    final color = NcColores.colorTurno(menu.turno);
    return Container(
      decoration: BoxDecoration(
        color: nc.superficie,
        borderRadius: BorderRadius.circular(24),
        boxShadow: NcSombras.suaveDe(context),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Franja superior con el color del turno
          Container(
            height: 5,
            decoration: BoxDecoration(
              gradient: NcColores.gradienteTurno(menu.turno),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: NcColores.gradienteTurno(menu.turno),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(_icono, color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            menu.turno,
                            style: t.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(_horario, style: t.bodySmall),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${menu.platos.length} ${menu.platos.length == 1 ? 'plato' : 'platos'}',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                if (menu.observacion != null && menu.observacion!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: nc.relleno,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: nc.tintaSuave,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            menu.observacion!,
                            style: t.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: nc.tinta,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                for (var i = 0; i < menu.platos.length; i++)
                  _FilaPlato(
                    numero: i + 1,
                    plato: menu.platos[i],
                    color: color,
                  ),
                if (menu.publicadoPor != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: nc.tintaSuave,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Publicado por ${menu.publicadoPor}',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaPlato extends StatelessWidget {
  final int numero;
  final Plato plato;
  final Color color;
  const _FilaPlato({
    required this.numero,
    required this.plato,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final nc = context.nc;
    final ingredientes = plato.ingredientes
        .split(RegExp(r'[,;]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Text(
              '$numero',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plato.nombre,
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (plato.descripcion != null && plato.descripcion!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      plato.descripcion!,
                      style: TextStyle(color: nc.tintaSuave, height: 1.35),
                    ),
                  ),
                if (ingredientes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final ing in ingredientes)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: nc.verdeSuave,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            ing,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: nc.oscuro
                                  ? NcColores.menta
                                  : NcColores.verde,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Registro rápido de vasos de agua del día (se guarda en el celular).
class _TarjetaAgua extends StatelessWidget {
  const _TarjetaAgua();

  static const _azul = Color(0xFF0EA5E9);

  @override
  Widget build(BuildContext context) {
    final config = context.watch<ConfigProvider>();
    final vasos = config.vasosAgua;
    const meta = ConfigProvider.metaAgua;
    final nc = context.nc;
    final completo = vasos >= meta;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      decoration: BoxDecoration(
        color: nc.superficie,
        borderRadius: BorderRadius.circular(22),
        boxShadow: NcSombras.suaveDe(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Agua de hoy',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        completo
                            ? '¡Meta cumplida! 💧'
                            : '$vasos de $meta vasos',
                        key: ValueKey(vasos),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: completo ? _azul : nc.tintaSuave,
                          fontWeight: completo
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Quitar un vaso',
                onPressed: vasos == 0
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        config.cambiarAgua(vasos - 1);
                      },
                icon: const Icon(Icons.remove_circle_outline_rounded),
                color: nc.tintaSuave,
              ),
              IconButton.filled(
                tooltip: 'Agregar un vaso',
                style: IconButton.styleFrom(backgroundColor: _azul),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  config.cambiarAgua(vasos + 1);
                },
                icon: const Icon(Icons.add_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < meta; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      config.cambiarAgua(i + 1 == vasos ? i : i + 1);
                    },
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 250 + i * 30),
                      curve: Curves.easeOutBack,
                      height: 30,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i < vasos ? _azul : nc.relleno,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                          bottom: Radius.circular(10),
                        ),
                      ),
                      child: Icon(
                        Icons.water_drop_rounded,
                        size: 14,
                        color: i < vasos
                            ? Colors.white
                            : nc.tintaSuave.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
