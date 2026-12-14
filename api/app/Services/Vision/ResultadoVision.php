<?php

namespace App\Services\Vision;

/**
 * Resultado normalizado e independiente del proveedor de IA.
 */
class ResultadoVision
{
    /**
     * @param  array<int, array{nombre: string, porcion: string, calorias: float, proteinas: float, carbohidratos: float, confianza: ?float}>  $alimentos
     */
    public function __construct(
        public readonly array $alimentos,
        public readonly bool $esComida = true,
        public readonly ?string $observacion = null,
    ) {}

    public function totalCalorias(): float
    {
        return round(array_sum(array_column($this->alimentos, 'calorias')), 2);
    }

    public function totalProteinas(): float
    {
        return round(array_sum(array_column($this->alimentos, 'proteinas')), 2);
    }

    public function totalCarbohidratos(): float
    {
        return round(array_sum(array_column($this->alimentos, 'carbohidratos')), 2);
    }

    /**
     * Construye el resultado a partir de un arreglo crudo, validando y
     * acotando los valores (la IA puede devolver datos incompletos).
     */
    public static function desdeArreglo(array $datos): self
    {
        $alimentos = [];
        foreach (($datos['alimentos'] ?? []) as $a) {
            if (! is_array($a) || empty($a['nombre'])) {
                continue;
            }
            $alimentos[] = [
                'nombre' => mb_substr(trim((string) $a['nombre']), 0, 100),
                'porcion' => mb_substr(trim((string) ($a['porcion'] ?? '1 porción')), 0, 60),
                'calorias' => self::numero($a['calorias'] ?? 0, 3000),
                'proteinas' => self::numero($a['proteinas'] ?? 0, 300),
                'carbohidratos' => self::numero($a['carbohidratos'] ?? 0, 500),
                'confianza' => isset($a['confianza']) ? self::numero($a['confianza'], 1) : null,
            ];
        }

        return new self(
            $alimentos,
            (bool) ($datos['es_comida'] ?? count($alimentos) > 0),
            isset($datos['observacion']) ? mb_substr((string) $datos['observacion'], 0, 255) : null,
        );
    }

    private static function numero(mixed $valor, float $maximo): float
    {
        $n = is_numeric($valor) ? (float) $valor : 0.0;

        return round(max(0.0, min($maximo, $n)), 2);
    }
}
