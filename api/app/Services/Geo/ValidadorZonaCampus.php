<?php

namespace App\Services\Geo;

/**
 * Validación geográfica del perímetro del campus (RF05, RF06, RNF03).
 * Misma lógica que la clase ZonaCampus de la app Flutter:
 * punto en polígono (ray casting) + distancia mínima al borde en metros.
 */
class ValidadorZonaCampus
{
    private const METROS_POR_GRADO = 111195.0;

    /**
     * @param  array<int, array{0: float, 1: float}>  $vertices  [[lat, lng], ...]
     */
    public function __construct(
        private array $vertices,
        private float $margenMetros = 15.0,
    ) {}

    public function contiene(float $lat, float $lng): bool
    {
        $dentro = false;
        $n = count($this->vertices);
        for ($i = 0, $j = $n - 1; $i < $n; $j = $i++) {
            [$aLat, $aLng] = $this->vertices[$i];
            [$bLat, $bLng] = $this->vertices[$j];
            $cruza = (($aLat > $lat) !== ($bLat > $lat))
                && ($lng < ($bLng - $aLng) * ($lat - $aLat) / ($bLat - $aLat) + $aLng);
            if ($cruza) {
                $dentro = ! $dentro;
            }
        }

        return $dentro;
    }

    public function distanciaAlBordeM(float $lat, float $lng): float
    {
        $kx = self::METROS_POR_GRADO * cos(deg2rad($lat));
        $ky = self::METROS_POR_GRADO;
        $minimo = INF;
        $n = count($this->vertices);

        for ($i = 0; $i < $n; $i++) {
            [$aLat, $aLng] = $this->vertices[$i];
            [$bLat, $bLng] = $this->vertices[($i + 1) % $n];

            $ax = ($aLng - $lng) * $kx;
            $ay = ($aLat - $lat) * $ky;
            $bx = ($bLng - $lng) * $kx;
            $by = ($bLat - $lat) * $ky;

            $dx = $bx - $ax;
            $dy = $by - $ay;
            $len2 = $dx * $dx + $dy * $dy;
            $t = $len2 == 0 ? 0.0 : max(0.0, min(1.0, -($ax * $dx + $ay * $dy) / $len2));

            $px = $ax + $t * $dx;
            $py = $ay + $t * $dy;
            $minimo = min($minimo, sqrt($px * $px + $py * $py));
        }

        return $minimo;
    }

    /** Dentro del polígono o a no más de margenMetros del borde. */
    public function permiteUbicacion(float $lat, float $lng): bool
    {
        return $this->contiene($lat, $lng) || $this->distanciaAlBordeM($lat, $lng) <= $this->margenMetros;
    }
}
