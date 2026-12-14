<?php

namespace Tests\Feature;

use App\Services\Geo\ValidadorZonaCampus;
use Database\Seeders\ZonaCampusSeeder;

class ZonaCampusTest extends NutriCampusTestCase
{
    public function test_entrega_el_poligono_del_campus(): void
    {
        $this->withHeaders($this->token($this->crearUsuario()))
            ->getJson('/api/zona-campus')
            ->assertOk()
            ->assertJsonCount(6, 'zona.vertices')
            ->assertJsonPath('zona.margen_metros', 15);
    }

    /** P13 — RNF03: margen de 15 m en el borde (mismos puntos que la prueba Flutter) */
    public function test_p13_margen_de_15_metros(): void
    {
        $v = new ValidadorZonaCampus(ZonaCampusSeeder::POLIGONO_UNA_PUNO, 15);

        $this->assertTrue($v->contiene(-15.824007, -70.015913));        // centro
        $this->assertFalse($v->permiteUbicacion(-15.8400, -70.0170));    // ~1.3 km fuera
        $this->assertTrue($v->permiteUbicacion(-15.826738, -70.014192)); // 5 m dentro
        $this->assertTrue($v->permiteUbicacion(-15.826857, -70.014126)); // 10 m fuera
        $this->assertFalse($v->permiteUbicacion(-15.826976, -70.014060)); // 25 m fuera
    }

    public function test_validar_punto_por_api(): void
    {
        $h = $this->token($this->crearUsuario());
        $this->withHeaders($h)->postJson('/api/zona-campus/validar', ['latitud' => self::DENTRO[0], 'longitud' => self::DENTRO[1]])
            ->assertOk()->assertJsonPath('dentro', true);
        $this->withHeaders($h)->postJson('/api/zona-campus/validar', ['latitud' => self::FUERA[0], 'longitud' => self::FUERA[1]])
            ->assertOk()->assertJsonPath('dentro', false);
    }
}
