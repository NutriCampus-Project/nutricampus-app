class Usuario {
  final int id;
  final String nombres;
  final String apellidos;
  final String correo;
  final String rol;

  const Usuario({
    required this.id,
    required this.nombres,
    required this.apellidos,
    required this.correo,
    required this.rol,
  });

  /// Docentes y personal administrativo usan el modo Estudiante.
  static const roles = ['Estudiante', 'Encargado'];

  bool get esEncargado => rol == 'Encargado';
  String get nombreCompleto => '$nombres $apellidos';
  String get iniciales =>
      '${nombres.isNotEmpty ? nombres[0] : ''}${apellidos.isNotEmpty ? apellidos[0] : ''}'
          .toUpperCase();

  factory Usuario.fromJson(Map<String, dynamic> j) {
    var nombres = (j['nombres'] ?? '').toString();
    var apellidos = (j['apellidos'] ?? '').toString();
    // Algunas versiones de la API envían solo "nombre_completo".
    final completo = (j['nombre_completo'] ?? '').toString().trim();
    if (nombres.isEmpty && completo.isNotEmpty) {
      final partes = completo.split(RegExp(r'\s+'));
      final corte = partes.length >= 4 ? 2 : 1;
      nombres = partes.take(corte).join(' ');
      apellidos = partes.skip(corte).join(' ');
    }
    return Usuario(
      id: (j['id'] as num).toInt(),
      nombres: nombres,
      apellidos: apellidos,
      correo: (j['correo'] ?? j['email'] ?? '').toString(),
      rol: (j['rol'] ?? 'Estudiante').toString(),
    );
  }
}
