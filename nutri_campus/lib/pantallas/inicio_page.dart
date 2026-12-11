import 'package:flutter/material.dart';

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
        body: IndexedStack(index: _indice, children: _paginas),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _indice,
          onDestinationSelected: (i) => setState(() => _indice = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.restaurant_menu_outlined),
                selectedIcon: Icon(Icons.restaurant_menu),
                label: 'Menú'),
            NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history),
                label: 'Historial'),
            NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Perfil'),
          ],
        ),
      );
}
