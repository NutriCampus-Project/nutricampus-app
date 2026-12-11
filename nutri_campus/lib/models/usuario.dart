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

  static const roles = ['Estudiante', 'Docente', 'Administrativo', 'Encargado'];

  bool get esEncargado => rol == 'Encargado';
  String get nombreCompleto => '$nombres $apellidos';
  String get iniciales =>
      '${nombres.isNotEmpty ? nombres[0] : ''}${apellidos.isNotEmpty ? apellidos[0] : ''}'
          .toUpperCase();

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        id: (j['id'] as num).toInt(),
        nombres: j['nombres'] ?? '',
        apellidos: j['apellidos'] ?? '',
        correo: j['correo'] ?? '',
        rol: j['rol'] ?? 'Estudiante',
      );
}
