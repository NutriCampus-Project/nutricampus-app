<?php

namespace App\Services\Vision;

/**
 * Segundo adaptador de ServicioVisionIA que no usa internet.
 * Sirve para demostraciones sin clave de API y para la prueba P18
 * (reemplazo del proveedor de IA sin modificar autenticación ni menú).
 *
 * Elige de forma determinista (según el hash de la imagen) un plato típico
 * del comedor universitario a partir de una tabla nutricional de referencia
 * (valores aproximados de la Tabla Peruana de Composición de Alimentos).
 */
class ProveedorVisionDemo implements ServicioVisionIA
{
    /** Valores por porción servida. */
    private const PLATOS = [
        [
            ['nombre' => 'Arroz blanco', 'porcion' => '150 g', 'calorias' => 195, 'proteinas' => 4.0, 'carbohidratos' => 42.0],
            ['nombre' => 'Trucha frita', 'porcion' => '120 g', 'calorias' => 236, 'proteinas' => 26.0, 'carbohidratos' => 3.0],
            ['nombre' => 'Papa sancochada', 'porcion' => '100 g', 'calorias' => 87, 'proteinas' => 2.0, 'carbohidratos' => 20.0],
            ['nombre' => 'Ensalada de lechuga y tomate', 'porcion' => '60 g', 'calorias' => 12, 'proteinas' => 0.7, 'carbohidratos' => 2.4],
        ],
        [
            ['nombre' => 'Quinua graneada', 'porcion' => '150 g', 'calorias' => 180, 'proteinas' => 6.6, 'carbohidratos' => 32.0],
            ['nombre' => 'Guiso de res', 'porcion' => '120 g', 'calorias' => 210, 'proteinas' => 22.0, 'carbohidratos' => 6.0],
            ['nombre' => 'Chuño sancochado', 'porcion' => '80 g', 'calorias' => 260, 'proteinas' => 1.5, 'carbohidratos' => 62.0],
        ],
        [
            ['nombre' => 'Sopa de quinua', 'porcion' => '1 plato (300 ml)', 'calorias' => 165, 'proteinas' => 6.0, 'carbohidratos' => 26.0],
            ['nombre' => 'Pan', 'porcion' => '1 unidad (40 g)', 'calorias' => 110, 'proteinas' => 3.5, 'carbohidratos' => 22.0],
        ],
        [
            ['nombre' => 'Arroz blanco', 'porcion' => '150 g', 'calorias' => 195, 'proteinas' => 4.0, 'carbohidratos' => 42.0],
            ['nombre' => 'Pollo al horno', 'porcion' => '130 g', 'calorias' => 250, 'proteinas' => 30.0, 'carbohidratos' => 0.0],
            ['nombre' => 'Fideos', 'porcion' => '100 g', 'calorias' => 158, 'proteinas' => 5.8, 'carbohidratos' => 31.0],
        ],
        [
            ['nombre' => 'Avena con leche', 'porcion' => '1 vaso (250 ml)', 'calorias' => 190, 'proteinas' => 7.0, 'carbohidratos' => 30.0],
            ['nombre' => 'Pan con queso', 'porcion' => '1 unidad', 'calorias' => 210, 'proteinas' => 9.0, 'carbohidratos' => 24.0],
        ],
    ];

    public function nombre(): string
    {
        return 'demo';
    }

    public function analizarImagen(string $contenidoBinario, string $mimeType): ResultadoVision
    {
        if ($contenidoBinario === '') {
            throw new ErrorVisionIA('La imagen está vacía.');
        }
        $indice = hexdec(substr(md5($contenidoBinario), 0, 6)) % count(self::PLATOS);
        $alimentos = array_map(
            fn ($a) => $a + ['confianza' => 0.75],
            self::PLATOS[$indice],
        );

        return ResultadoVision::desdeArreglo([
            'es_comida' => true,
            'observacion' => 'Estimación del modo demostración (sin IA externa).',
            'alimentos' => $alimentos,
        ]);
    }
}
