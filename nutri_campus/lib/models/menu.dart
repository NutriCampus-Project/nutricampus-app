class Plato {
  final int? id;
  final String nombre;
  final String? descripcion;
  final String ingredientes;

  const Plato({
    this.id,
    required this.nombre,
    this.descripcion,
    required this.ingredientes,
  });

  factory Plato.fromJson(Map<String, dynamic> j) => Plato(
        id: (j['id'] as num?)?.toInt(),
        nombre: j['nombre'] ?? '',
        descripcion: j['descripcion'],
        ingredientes: j['ingredientes'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        if (descripcion != null && descripcion!.isNotEmpty)
          'descripcion': descripcion,
        'ingredientes': ingredientes,
      };
}

class MenuDiario {
  final int id;
  final String fecha;
  final String turno;
  final String? observacion;
  final String? publicadoPor;
  final DateTime? actualizadoEn;
  final List<Plato> platos;

  const MenuDiario({
    required this.id,
    required this.fecha,
    required this.turno,
    this.observacion,
    this.publicadoPor,
    this.actualizadoEn,
    required this.platos,
  });

  static const turnos = ['Desayuno', 'Almuerzo', 'Cena'];

  factory MenuDiario.fromJson(Map<String, dynamic> j) => MenuDiario(
        id: (j['id'] as num).toInt(),
        fecha: j['fecha'] ?? '',
        turno: j['turno'] ?? '',
        observacion: j['observacion'],
        publicadoPor: j['publicado_por'],
        actualizadoEn: DateTime.tryParse(j['actualizado_en'] ?? ''),
        platos: ((j['platos'] as List?) ?? [])
            .map((p) => Plato.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}
