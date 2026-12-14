<?php

namespace App\Services\Vision;

/**
 * Adaptador (patrón Adapter) que implementa ServicioVisionIA usando Google Gemini.
 * Traduce la respuesta de Gemini al objeto ResultadoVision del dominio.
 */
class ProveedorVisionIA implements ServicioVisionIA
{
    private const INSTRUCCION = <<<'TXT'
Eres un nutricionista que analiza fotografías de platos servidos en el comedor
universitario de la Universidad Nacional del Altiplano (Puno, Perú). Identifica
cada alimento visible en la imagen (por ejemplo: arroz, papa sancochada, chuño,
quinua, trucha frita, pollo, carne de res, ensalada, sopa, pan, fruta, bebida) y
estima, para la porción que se ve en el plato, su peso aproximado y su aporte de
calorías (kcal), proteínas (g) y carbohidratos (g). Usa nombres en español.
Si la imagen no contiene comida, responde es_comida=false y una lista vacía.
Responde solo con el JSON solicitado.
TXT;

    public function __construct(private ClienteApiGemini $cliente) {}

    public function nombre(): string
    {
        return 'gemini';
    }

    public function analizarImagen(string $contenidoBinario, string $mimeType): ResultadoVision
    {
        $json = $this->cliente->generarContenido(
            self::INSTRUCCION,
            base64_encode($contenidoBinario),
            $mimeType,
            self::esquema(),
        );

        $datos = json_decode($json, true);
        if (! is_array($datos)) {
            throw new ErrorVisionIA('La respuesta del servicio de IA no es un JSON válido.');
        }

        return ResultadoVision::desdeArreglo($datos);
    }

    /** Esquema de salida estructurada que se exige a Gemini. */
    public static function esquema(): array
    {
        return [
            'type' => 'OBJECT',
            'properties' => [
                'es_comida' => ['type' => 'BOOLEAN'],
                'observacion' => ['type' => 'STRING'],
                'alimentos' => [
                    'type' => 'ARRAY',
                    'items' => [
                        'type' => 'OBJECT',
                        'properties' => [
                            'nombre' => ['type' => 'STRING'],
                            'porcion' => ['type' => 'STRING', 'description' => 'Porción estimada, por ejemplo "150 g" o "1 taza"'],
                            'calorias' => ['type' => 'NUMBER'],
                            'proteinas' => ['type' => 'NUMBER'],
                            'carbohidratos' => ['type' => 'NUMBER'],
                            'confianza' => ['type' => 'NUMBER', 'description' => 'Entre 0 y 1'],
                        ],
                        'required' => ['nombre', 'porcion', 'calorias', 'proteinas', 'carbohidratos'],
                    ],
                ],
            ],
            'required' => ['es_comida', 'alimentos'],
        ];
    }
}
