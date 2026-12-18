double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

/// Primer valor no nulo entre varias claves (la API tiene dos versiones del
/// contrato: `calorias` / `calorias_kcal`, `proteinas` / `proteinas_g`...).
dynamic _clave(Map<String, dynamic> j, List<String> claves) {
  for (final c in claves) {
    if (j[c] != null) return j[c];
  }
  return null;
}

/// "trucha_frita" -> "Trucha frita".
String _bonito(String s) {
  final t = s.replaceAll('_', ' ').trim();
  return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
}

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
        nombre: _bonito((j['nombre'] ?? '').toString()),
        porcion:
            j['porcion']?.toString() ??
            (j['porcion_g'] != null
                ? '${_num(j['porcion_g']).toStringAsFixed(0)} g'
                : ''),
        calorias: _num(_clave(j, ['calorias', 'calorias_kcal'])),
        proteinas: _num(_clave(j, ['proteinas', 'proteinas_g'])),
        carbohidratos: _num(_clave(j, ['carbohidratos', 'carbohidratos_g'])),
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
        id: (_clave(j, ['id', 'analisis_id']) as num?)?.toInt() ?? 0,
        fecha:
            (DateTime.tryParse(
                      (_clave(j, ['fecha', 'created_at']) ?? '').toString(),
                    ) ??
                    DateTime.now())
                .toLocal(),
        imagenUrl: (j['imagen_url'] ?? '').toString(),
        calorias: _num(_clave(j, ['calorias', 'calorias_kcal'])),
        proteinas: _num(_clave(j, ['proteinas', 'proteinas_g'])),
        carbohidratos: _num(_clave(j, ['carbohidratos', 'carbohidratos_g'])),
        proveedorIa: (_clave(j, ['proveedor_ia', 'proveedor']) ?? '')
            .toString(),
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
