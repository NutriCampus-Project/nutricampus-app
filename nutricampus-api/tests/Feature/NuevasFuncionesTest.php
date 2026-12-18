<?php

namespace Tests\Feature;

use App\Models\Menu;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NuevasFuncionesTest extends TestCase
{
    use RefreshDatabase;

    public function test_solo_acepta_los_modos_estudiante_y_encargado(): void
    {
        Mail::fake();

        foreach (['Docente', 'Administrativo'] as $rol) {
            $this->postJson('/api/register', [
                'nombres' => 'Ana',
                'apellidos' => 'Quispe',
                'correo' => 'aquispe@unap.edu.pe',
                'rol' => $rol,
                'password' => 'ClaveSegura123',
            ])->assertStatus(422)->assertJsonPath('estado', 'ERROR');
        }
    }

    public function test_preferencias_meta_calorica_se_guardan_en_el_servidor(): void
    {
        $usuario = User::factory()->create();
        Sanctum::actingAs($usuario);

        $this->getJson('/api/me/preferencias')
            ->assertOk()
            ->assertJsonPath('preferencias.meta_kcal', null)
            ->assertJsonPath('preferencias.meta_vasos_agua', 8);

        $this->putJson('/api/me/preferencias', ['meta_kcal' => 2300, 'meta_vasos_agua' => 10])
            ->assertOk()
            ->assertJsonPath('preferencias.meta_kcal', 2300)
            ->assertJsonPath('preferencias.meta_vasos_agua', 10);

        $this->putJson('/api/me/preferencias', ['meta_kcal' => 100])->assertStatus(422);
        $this->assertSame(2300, (int) $usuario->fresh()->meta_kcal);
    }

    public function test_consumo_de_agua_por_dia_y_por_usuario(): void
    {
        $a = User::factory()->create();
        $b = User::factory()->create();
        $hoy = now()->toDateString();

        Sanctum::actingAs($a);
        $this->putJson('/api/agua', ['vasos' => 3])->assertOk()->assertJsonPath('vasos', 3);
        $this->putJson('/api/agua', ['fecha' => $hoy, 'vasos' => 5])->assertOk()->assertJsonPath('vasos', 5);
        $this->putJson('/api/agua', ['fecha' => now()->addDay()->toDateString(), 'vasos' => 1])->assertStatus(422);
        $this->putJson('/api/agua', ['vasos' => 99])->assertStatus(422);

        $this->getJson('/api/agua')
            ->assertOk()
            ->assertJsonPath('vasos', 5)
            ->assertJsonCount(1, 'ultimos_7_dias');
        $this->assertDatabaseCount('consumos_agua', 1);

        Sanctum::actingAs($b);
        $this->getJson('/api/agua?fecha='.$hoy)->assertOk()->assertJsonPath('vasos', 0);
    }

    public function test_preferencias_y_agua_exigen_sesion(): void
    {
        $this->getJson('/api/me/preferencias')->assertStatus(401);
        $this->putJson('/api/agua', ['vasos' => 2])->assertStatus(401);
    }

    public function test_respuestas_de_la_api_informan_su_tiempo(): void
    {
        $respuesta = $this->getJson('/api/health');
        $respuesta->assertOk()->assertJsonPath('base_datos', 'OK');
        $this->assertTrue($respuesta->headers->has('X-Response-Time-Ms'));
        $this->assertStringStartsWith('app;dur=', (string) $respuesta->headers->get('Server-Timing'));
    }

    public function test_panel_web_solo_para_el_encargado(): void
    {
        $encargado = User::factory()->create([
            'email' => 'encargado@unap.edu.pe',
            'rol' => 'Encargado',
            'password' => 'ClaveSegura123',
        ]);
        $estudiante = User::factory()->create([
            'email' => 'alumno@est.unap.edu.pe',
            'rol' => 'Estudiante',
            'password' => 'ClaveSegura123',
        ]);

        $this->get('/panel')->assertRedirect('/panel/login');
        $this->get('/panel/login')->assertOk()->assertSee('Iniciar sesión');

        $this->post('/panel/login', ['correo' => $estudiante->email, 'password' => 'ClaveSegura123'])
            ->assertSessionHasErrors('correo');
        $this->assertGuest();

        $this->post('/panel/login', ['correo' => $encargado->email, 'password' => 'mala'])
            ->assertSessionHasErrors('correo');

        $this->post('/panel/login', ['correo' => $encargado->email, 'password' => 'ClaveSegura123'])
            ->assertRedirect('/panel');
        $this->assertAuthenticatedAs($encargado);
    }

    public function test_encargado_publica_edita_y_elimina_menu_desde_el_panel(): void
    {
        $encargado = User::factory()->create(['rol' => 'Encargado']);
        $fecha = now()->toDateString();

        $this->actingAs($encargado)->get('/panel')->assertOk()->assertSee('Menús de la semana');

        $this->actingAs($encargado)->post('/panel/menus', [
            'fecha' => $fecha,
            'turno' => 'Almuerzo',
            'platos' => [
                ['nombre' => 'Trucha frita', 'ingredientes' => 'Trucha, arroz, papa', 'descripcion' => ''],
                ['nombre' => '', 'ingredientes' => '', 'descripcion' => ''],
            ],
        ])->assertRedirect()->assertSessionHas('ok');

        $menu = Menu::with('platos')->firstOrFail();
        $this->assertSame('Almuerzo', $menu->turno);
        $this->assertCount(1, $menu->platos);

        // Duplicado por fecha y turno.
        $this->actingAs($encargado)->post('/panel/menus', [
            'fecha' => $fecha,
            'turno' => 'Almuerzo',
            'platos' => [['nombre' => 'Otro', 'ingredientes' => 'Algo']],
        ])->assertSessionHasErrors('menu');

        // Turno Cena ya no existe.
        $this->actingAs($encargado)->post('/panel/menus', [
            'fecha' => $fecha,
            'turno' => 'Cena',
            'platos' => [['nombre' => 'Sopa', 'ingredientes' => 'Agua']],
        ])->assertSessionHasErrors('menu');

        // La siguiente visita limpia los datos del formulario rechazado.
        $this->actingAs($encargado)->get('/panel')->assertOk()->assertSee('Trucha frita');
        $this->actingAs($encargado)->get('/panel/menus/'.$menu->id.'/editar')->assertOk()->assertSee('Trucha frita');
        $this->actingAs($encargado)->put('/panel/menus/'.$menu->id, [
            'fecha' => $fecha,
            'turno' => 'Desayuno',
            'platos' => [['nombre' => 'Quinua con leche', 'ingredientes' => 'Quinua, leche']],
        ])->assertRedirect();
        $this->assertSame('Desayuno', $menu->fresh()->turno);

        $this->actingAs($encargado)->delete('/panel/menus/'.$menu->id)->assertRedirect();
        $this->assertDatabaseCount('menus', 0);
    }

    public function test_estudiante_con_sesion_no_entra_al_panel(): void
    {
        $estudiante = User::factory()->create(['rol' => 'Estudiante']);
        $this->actingAs($estudiante)->get('/panel')->assertRedirect('/panel/login');
        $this->assertDatabaseCount('menus', 0);
    }
}
