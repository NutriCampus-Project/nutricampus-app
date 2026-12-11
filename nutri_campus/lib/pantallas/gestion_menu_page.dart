import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../models/menu.dart';
import '../providers/menu_provider.dart';
import '../widgets/comunes.dart';

/// Registro y actualización del menú diario por el encargado (RF03).
class GestionMenuPage extends StatefulWidget {
  final DateTime fechaInicial;
  const GestionMenuPage({super.key, required this.fechaInicial});

  @override
  State<GestionMenuPage> createState() => _GestionMenuPageState();
}

class _PlatoForm {
  final nombre = TextEditingController();
  final ingredientes = TextEditingController();
  final descripcion = TextEditingController();

  _PlatoForm([Plato? p]) {
    if (p != null) {
      nombre.text = p.nombre;
      ingredientes.text = p.ingredientes;
      descripcion.text = p.descripcion ?? '';
    }
  }

  void dispose() {
    nombre.dispose();
    ingredientes.dispose();
    descripcion.dispose();
  }

  Plato aPlato() => Plato(
        nombre: nombre.text.trim(),
        ingredientes: ingredientes.text.trim(),
        descripcion: descripcion.text.trim(),
      );
}

class _GestionMenuPageState extends State<GestionMenuPage> {
  final _form = GlobalKey<FormState>();
  late DateTime _fecha;
  String _turno = 'Almuerzo';
  final _observacion = TextEditingController();
  List<_PlatoForm> _platos = [_PlatoForm()];
  MenuDiario? _existente;
  bool _cargando = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _fecha = widget.fechaInicial;
    _cargarExistente();
  }

  @override
  void dispose() {
    _observacion.dispose();
    for (final p in _platos) {
      p.dispose();
    }
    super.dispose();
  }

  /// Si ya existe un menú para la fecha y turno, se cargan sus platos para editarlo.
  Future<void> _cargarExistente() async {
    setState(() => _cargando = true);
    final api = context.read<ApiClient>();
    MenuDiario? encontrado;
    try {
      final r =
          await api.get('/menus', query: {'fecha': MenuProvider.formato(_fecha)});
      for (final m in (r['menus'] as List? ?? [])) {
        final menu = MenuDiario.fromJson(m as Map<String, dynamic>);
        if (menu.turno == _turno) encontrado = menu;
      }
    } on ApiException catch (e) {
      if (mounted) mostrarMensaje(context, e.mensaje, error: true);
    }
    if (!mounted) return;
    for (final p in _platos) {
      p.dispose();
    }
    setState(() {
      _existente = encontrado;
      _observacion.text = encontrado?.observacion ?? '';
      _platos = encontrado == null || encontrado.platos.isEmpty
          ? [_PlatoForm()]
          : encontrado.platos.map((p) => _PlatoForm(p)).toList();
      _cargando = false;
    });
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final error = await context.read<MenuProvider>().guardar(
          fecha: _fecha,
          turno: _turno,
          platos: _platos.map((p) => p.aPlato()).toList(),
          observacion: _observacion.text.trim(),
        );
    if (!mounted) return;
    setState(() => _guardando = false);
    if (error == null) {
      mostrarMensaje(context, 'Menú diario publicado correctamente.');
      _cargarExistente();
    } else {
      mostrarMensaje(context, error, error: true);
    }
  }

  Future<void> _eliminar() async {
    final menu = _existente;
    if (menu == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar menú'),
        content: Text('¿Eliminar el ${menu.turno.toLowerCase()} del ${menu.fecha}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final error = await context.read<MenuProvider>().eliminar(menu);
    if (!mounted) return;
    if (error == null) {
      mostrarMensaje(context, 'Menú eliminado.');
      _cargarExistente();
    } else {
      mostrarMensaje(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fechaTxt = DateFormat('EEE d MMM yyyy', 'es').format(_fecha);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestionar menú'),
        actions: [
          if (_existente != null)
            IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline),
              onPressed: _eliminar,
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event),
                    label: Text(fechaTxt),
                    onPressed: () async {
                      final hoy = DateTime.now();
                      final f = await showDatePicker(
                        context: context,
                        initialDate: _fecha,
                        firstDate: hoy.subtract(const Duration(days: 7)),
                        lastDate: hoy.add(const Duration(days: 90)),
                      );
                      if (f != null) {
                        setState(() => _fecha = f);
                        _cargarExistente();
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: MenuDiario.turnos
                  .map((t) => ButtonSegment(value: t, label: Text(t)))
                  .toList(),
              selected: {_turno},
              onSelectionChanged: (s) {
                setState(() => _turno = s.first);
                _cargarExistente();
              },
            ),
            const SizedBox(height: 12),
            if (_cargando) const LinearProgressIndicator(),
            Text(
              _existente == null
                  ? 'Nuevo menú'
                  : 'Editando el menú publicado (se reemplazará al guardar)',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _observacion,
              maxLength: 255,
              decoration: const InputDecoration(
                labelText: 'Observación (opcional)',
                hintText: 'Ej.: Se atiende de 12:00 a 14:30',
              ),
            ),
            ..._platos.asMap().entries.map((e) => _tarjetaPlato(e.key, e.value)),
            TextButton.icon(
              onPressed: _platos.length >= 10
                  ? null
                  : () => setState(() => _platos.add(_PlatoForm())),
              icon: const Icon(Icons.add),
              label: const Text('Agregar plato'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _guardando || _cargando ? null : _guardar,
              style:
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.publish),
              label: Text(_existente == null ? 'Publicar menú' : 'Actualizar menú'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaPlato(int i, _PlatoForm p) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 6, 14),
          child: Column(
            children: [
              Row(
                children: [
                  Text('Plato ${i + 1}',
                      style: Theme.of(context).textTheme.titleSmall),
                  const Spacer(),
                  if (_platos.length > 1)
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        _platos.removeAt(i).dispose();
                      }),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  children: [
                    TextFormField(
                      controller: p.nombre,
                      maxLength: 100,
                      textCapitalization: TextCapitalization.sentences,
                      decoration:
                          const InputDecoration(labelText: 'Nombre del plato'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Ingresa el nombre del plato.'
                          : null,
                    ),
                    TextFormField(
                      controller: p.ingredientes,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                          labelText: 'Ingredientes principales',
                          hintText: 'Quinua, papa, carne de res…'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Ingresa los ingredientes.'
                          : null,
                    ),
                    TextFormField(
                      controller: p.descripcion,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                          labelText: 'Descripción (opcional)'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
