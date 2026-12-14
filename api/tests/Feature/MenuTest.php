<?php

namespace Tests\Feature;

use App\Models\Rol;

class MenuTest extends NutriCampusTestCase
{
    private function menuAlmuerzo(string $fecha): array
    {
        return [
            'fecha' => $fecha,
            'turno' => 'Almuerzo',
            'platos' => [
                ['nombre' => 'Sopa de quinua', 'ingredientes' => 'Quinua, papa, zanahoria'],
                ['nombre' => 'Trucha frita', 'ingredientes' => 'Trucha, arroz, papa, ensalada'],
            ],
        ];
    }

    /** P03 — RF03 */
    public function test_p03_encargado_registra_y_edita_menu_y_otros_no_pueden(): void
    {
        $encargado = $this->crearUsuario(Rol::ENCARGADO, 'comedor@unap.edu.pe');
        $hoy = now()->toDateString();

        $id = $this->withHeaders($this->token($encargado))
            ->postJson('/api/menus', $this->menuAlmuerzo($hoy))
            ->assertCreated()
            ->assertJsonCount(2, 'menu.platos')
            ->json('menu.id');

        $edit = $this->menuAlmuerzo($hoy);
        $edit['platos'][1] = ['nombre' => 'Pollo al horno', 'ingredientes' => 'Pollo, arroz'];
        $this->withHeaders($this->token($encargado))
            ->putJson("/api/menus/{$id}", $edit)
            ->assertOk()
            ->assertJsonPath('menu.platos.1.nombre', 'Pollo al horno');

        $estudiante = $this->crearUsuario();
        $this->withHeaders($this->token($estudiante))
            ->postJson('/api/menus', $this->menuAlmuerzo($hoy))
            ->assertForbidden();
    }

    public function test_p03_validaciones_del_menu(): void
    {
        $h = $this->token($this->crearUsuario(Rol::ENCARGADO, 'comedor@unap.edu.pe'));
        $base = $this->menuAlmuerzo(now()->toDateString());

        $this->withHeaders($h)->postJson('/api/menus', array_merge($base, ['fecha' => '30/10/2026']))
            ->assertStatus(422)->assertJsonPath('mensaje', 'Fecha no válida. Use el formato AAAA-MM-DD.');
        $this->withHeaders($h)->postJson('/api/menus', array_merge($base, ['turno' => 'Lonche']))
            ->assertStatus(422);
        $this->withHeaders($h)->postJson('/api/menus', array_merge($base, ['platos' => [['nombre' => str_repeat('A', 101), 'ingredientes' => 'x']]]))
            ->assertStatus(422)->assertJsonPath('mensaje', 'El nombre del plato no puede superar los 100 caracteres.');
        $this->withHeaders($h)->postJson('/api/menus', array_merge($base, ['platos' => []]))
            ->assertStatus(422);
    }

    /** P04 — RF04 */
    public function test_p04_consulta_menu_vigente_con_desayuno_y_almuerzo(): void
    {
        $h = $this->token($this->crearUsuario(Rol::ENCARGADO, 'comedor@unap.edu.pe'));
        $hoy = now()->toDateString();
        $this->withHeaders($h)->postJson('/api/menus', $this->menuAlmuerzo($hoy))->assertCreated();
        $this->withHeaders($h)->postJson('/api/menus', [
            'fecha' => $hoy, 'turno' => 'Desayuno',
            'platos' => [['nombre' => 'Avena con leche', 'ingredientes' => 'Avena, leche']],
        ])->assertCreated();

        $this->withHeaders($this->token($this->crearUsuario()))
            ->getJson('/api/menus')
            ->assertOk()
            ->assertJsonPath('fecha', $hoy)
            ->assertJsonCount(2, 'menus')
            ->assertJsonPath('menus.0.turno', 'Desayuno')
            ->assertJsonPath('menus.1.turno', 'Almuerzo');
    }

    /** P11 — RNF01: la consulta del menú responde en menos de 3 s (medido en el servidor). */
    public function test_p11_tiempo_de_consulta_del_menu(): void
    {
        $this->seed();
        $h = $this->token($this->crearUsuario());
        $inicio = microtime(true);
        $this->withHeaders($h)->getJson('/api/menus')->assertOk();
        $this->assertLessThan(3.0, microtime(true) - $inicio);
    }
}
