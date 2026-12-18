import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/config_provider.dart';
import '../widgets/comunes.dart';

/// Calcula el IMC y las calorías diarias recomendadas
/// (ecuación de Mifflin-St Jeor por nivel de actividad).
class CalculadoraMetaPage extends StatefulWidget {
  const CalculadoraMetaPage({super.key});

  @override
  State<CalculadoraMetaPage> createState() => _CalculadoraMetaPageState();
}

class _CalculadoraMetaPageState extends State<CalculadoraMetaPage> {
  bool _mujer = false;
  double _edad = 20;
  double _peso = 60;
  double _talla = 165;
  int _actividad = 1;

  static const _actividades = [
    ('Sedentaria', 'Clases y poco movimiento', 1.2),
    ('Ligera', 'Caminas por el campus a diario', 1.375),
    ('Moderada', 'Ejercicio 3 a 5 días por semana', 1.55),
    ('Intensa', 'Deporte casi todos los días', 1.725),
  ];

  double get _imc => _peso / ((_talla / 100) * (_talla / 100));

  int get _kcal {
    final tmb = 10 * _peso + 6.25 * _talla - 5 * _edad + (_mujer ? -161 : 5);
    final total = tmb * _actividades[_actividad].$3;
    return ((total / 50).round() * 50).clamp(
      ConfigProvider.metaMinima,
      ConfigProvider.metaMaxima,
    );
  }

  (String, Color) get _categoriaImc {
    final i = _imc;
    if (i < 18.5) return ('Bajo peso', NcColores.proteinas);
    if (i < 25) return ('Peso saludable', NcColores.verde);
    if (i < 30) return ('Sobrepeso', NcColores.otros);
    return ('Obesidad', NcColores.error);
  }

  @override
  Widget build(BuildContext context) {
    final nc = context.nc;
    final (cat, colorCat) = _categoriaImc;
    return Scaffold(
      appBar: barraSecundaria(context, 'Calcular mi meta'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          // ---------- Resultado ----------
          NcTarjeta(
            gradiente: NcColores.gradienteProfundo,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calorías recomendadas',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              '$_kcal',
                              key: ValueKey(_kcal),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'kcal/día',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'IMC ${_imc.toStringAsFixed(1)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: colorCat,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        cat,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colorCat,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).entrada(0),
          const SizedBox(height: 22),

          // ---------- Datos ----------
          const TituloSeccion('Tus datos').entrada(1),
          NcTarjeta(
            child: Column(
              children: [
                Row(
                  children: [
                    for (final (mujer, texto, icono) in const [
                      (false, 'Hombre', Icons.male_rounded),
                      (true, 'Mujer', Icons.female_rounded),
                    ])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            avatar: Icon(
                              icono,
                              size: 18,
                              color: _mujer == mujer
                                  ? Colors.white
                                  : NcColores.verde,
                            ),
                            label: SizedBox(
                              width: double.infinity,
                              child: Text(texto),
                            ),
                            selected: _mujer == mujer,
                            showCheckmark: false,
                            selectedColor: NcColores.verde,
                            labelStyle: TextStyle(
                              color: _mujer == mujer ? Colors.white : nc.tinta,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _mujer = mujer);
                            },
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _Deslizador(
                  etiqueta: 'Edad',
                  valor: _edad,
                  unidad: 'años',
                  min: 15,
                  max: 70,
                  onChanged: (v) => setState(() => _edad = v),
                ),
                _Deslizador(
                  etiqueta: 'Peso',
                  valor: _peso,
                  unidad: 'kg',
                  min: 35,
                  max: 140,
                  onChanged: (v) => setState(() => _peso = v),
                ),
                _Deslizador(
                  etiqueta: 'Talla',
                  valor: _talla,
                  unidad: 'cm',
                  min: 130,
                  max: 210,
                  onChanged: (v) => setState(() => _talla = v),
                ),
              ],
            ),
          ).entrada(2),
          const SizedBox(height: 22),
          const TituloSeccion('Nivel de actividad').entrada(3),
          for (var i = 0; i < _actividades.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Presionable(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _actividad = i);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _actividad == i ? nc.verdeSuave : nc.superficie,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _actividad == i ? NcColores.verde : nc.borde,
                      width: 1.6,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _actividad == i
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: _actividad == i
                            ? NcColores.verde
                            : nc.tintaSuave,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _actividades[i].$1,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _actividades[i].$2,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ).entrada(4 + i),
            ),
          const SizedBox(height: 14),
          BotonGradiente(
            texto: 'Usar $_kcal kcal como mi meta',
            icono: Icons.flag_rounded,
            onPressed: () {
              context.read<ConfigProvider>().cambiarMeta(_kcal);
              HapticFeedback.mediumImpact();
              mostrarMensaje(context, 'Meta diaria actualizada a $_kcal kcal.');
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Cálculo referencial (ecuación de Mifflin-St Jeor). Consulta a un '
            'nutricionista para un plan personalizado.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Deslizador extends StatelessWidget {
  final String etiqueta;
  final double valor;
  final String unidad;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _Deslizador({
    required this.etiqueta,
    required this.valor,
    required this.unidad,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      children: [
        Row(
          children: [
            Text(etiqueta, style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(
              '${valor.round()} $unidad',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: NcColores.verde,
              ),
            ),
          ],
        ),
        Slider(
          value: valor,
          min: min,
          max: max,
          divisions: (max - min).round(),
          onChanged: onChanged,
        ),
      ],
    ),
  );
}
