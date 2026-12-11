double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

class AlimentoDetectado {
  final String nombre;
  final String porcion;
  final double calorias;
  final double proteinas;
  final double carbohidratos;
  final double? confianza;

  const AlimentoDetectado({
    required this.nombre,
    required this.porcion,
    required this.calorias,
    required this.proteinas,
    required this.carbohidratos,
    this.confianza,
  });

  factory AlimentoDetectado.fromJson(Map<String, dynamic> j) =>
      AlimentoDetectado(
        nombre: j['nombre'] ?? '',
        porcion: j['porcion'] ?? '',
        calorias: _num(j['calorias']),
        proteinas: _num(j['proteinas']),
        carbohidratos: _num(j['carbohidratos']),
        confianza: j['confianza'] == null ? null : _num(j['confianza']),
      );
}

/// Resultado del escáner guardado en el historial (RF09, RF10).
class AnalisisNutricional {
  final int id;
  final DateTime fecha;
  final String imagenUrl;
  final double calorias;
  final double proteinas;
  final double carbohidratos;
  final String proveedorIa;
  final int? tiempoMs;
  final List<AlimentoDetectado> alimentos;

  const AnalisisNutricional({
    required this.id,
    required this.fecha,
    required this.imagenUrl,
    required this.calorias,
    required this.proteinas,
    required this.carbohidratos,
    required this.proveedorIa,
    this.tiempoMs,
    required this.alimentos,
  });

  factory AnalisisNutricional.fromJson(Map<String, dynamic> j) =>
      AnalisisNutricional(
        id: (j['id'] as num).toInt(),
        fecha: (DateTime.tryParse(j['fecha'] ?? '') ?? DateTime.now()).toLocal(),
        imagenUrl: j['imagen_url'] ?? '',
        calorias: _num(j['calorias']),
        proteinas: _num(j['proteinas']),
        carbohidratos: _num(j['carbohidratos']),
        proveedorIa: j['proveedor_ia'] ?? '',
        tiempoMs: (j['tiempo_ms'] as num?)?.toInt(),
        alimentos: ((j['alimentos'] as List?) ?? [])
            .map((a) => AlimentoDetectado.fromJson(a as Map<String, dynamic>))
            .toList(),
      );
}

class ResumenDia {
  final int cantidad;
  final double calorias;
  final double proteinas;
  final double carbohidratos;

  const ResumenDia({
    this.cantidad = 0,
    this.calorias = 0,
    this.proteinas = 0,
    this.carbohidratos = 0,
  });

  factory ResumenDia.fromJson(Map<String, dynamic>? j) => j == null
      ? const ResumenDia()
      : ResumenDia(
          cantidad: (j['cantidad'] as num?)?.toInt() ?? 0,
          calorias: _num(j['calorias']),
          proteinas: _num(j['proteinas']),
          carbohidratos: _num(j['carbohidratos']),
        );
}
