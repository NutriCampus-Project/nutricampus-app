import 'package:flutter/material.dart';

import '../widgets/comunes.dart';
import 'historial_page.dart';
import 'menu_del_dia_page.dart';
import 'perfil_page.dart';

/// Estructura principal con barra de navegación inferior.
/// Menú del día: 0 toques; escáner: 1 toque desde el inicio (RNF05).
class InicioPage extends StatefulWidget {
  const InicioPage({super.key});

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  int _indice = 0;

  static const _paginas = [MenuDelDiaPage(), HistorialPage(), PerfilPage()];

  @override
  Widget build(BuildContext context) => Scaffold(
    // Cada pestaña conserva su estado; la activa aparece con un
    // fundido y un leve desplazamiento.
    body: Stack(
      children: [
        for (var i = 0; i < _paginas.length; i++)
          Offstage(
            offstage: i != _indice,
            child: TickerMode(
              enabled: i == _indice,
              child: _Aparicion(activo: i == _indice, child: _paginas[i]),
            ),
          ),
      ],
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: BoxDecoration(
        color: context.nc.superficie,
        boxShadow: [
          BoxShadow(
            color: context.nc.sombra,
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        animationDuration: const Duration(milliseconds: 500),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu_rounded),
            label: 'Menú',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Historial',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    ),
  );
}

/// Repite un fundido + desplazamiento cada vez que la pestaña se activa,
/// sin reconstruir la página (conserva su estado).
class _Aparicion extends StatefulWidget {
  final bool activo;
  final Widget child;
  const _Aparicion({required this.activo, required this.child});

  @override
  State<_Aparicion> createState() => _AparicionState();
}

class _AparicionState extends State<_Aparicion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  late final Animation<double> _curva = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(_Aparicion old) {
    super.didUpdateWidget(old);
    if (widget.activo && !old.activo) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curva,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.015),
        end: Offset.zero,
      ).animate(_curva),
      child: widget.child,
    ),
  );
}
