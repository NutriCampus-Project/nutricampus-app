<?php

namespace App\Services\Geo;

use App\Models\ZonaCampus;

/**
 * Obtiene la zona activa del campus (tabla zonas_campus) y crea el validador.
 */
class ZonaCampusService
{
    public function zonaActiva(): ?ZonaCampus
    {
        return ZonaCampus::where('activa', true)->latest('id')->first();
    }

    public function validador(): ?ValidadorZonaCampus
    {
        $zona = $this->zonaActiva();

        return $zona ? new ValidadorZonaCampus($zona->poligono, $zona->margen_metros) : null;
    }
}
