<?php

namespace Tests\Feature;

use App\Models\Usuario;
use Illuminate\Support\Facades\DB;

class AutenticacionTest extends NutriCampusTestCase
{
    private array $datos = [
        'nombres' => 'David',
        'apellidos' => 'Huamantuma Aviles',
        'correo' => 'dhuamantuma@est.unap.edu.pe',
        'rol' => 'Estudiante',
        'password' => 'ClaveSegura2026',
    ];

    /** P01 — RF01 */
    public function test_p01_registro_valido_crea_cuenta_y_rechaza_correo_repetido(): void
    {
        $this->postJson('/api/register', $this->datos)
            ->assertCreated()
            ->assertJsonPath('estado', 'OK')
            ->assertJsonPath('usuario.rol', 'Estudiante')
            ->assertJsonStructure(['token']);

        $this->postJson('/api/register', $this->datos)
            ->assertStatus(422)
            ->assertJsonPath('mensaje', 'El correo ya está registrado.');
    }

    public function test_p01_registro_rechaza_datos_invalidos(): void
    {
        $this->postJson('/api/register', array_merge($this->datos, ['correo' => 'david@gmail.com']))
            ->assertStatus(422)->assertJsonValidationErrors('correo');
        $this->postJson('/api/register', array_merge($this->datos, ['correo' => 'david@falsounap.edu.pe']))
            ->assertStatus(422)->assertJsonValidationErrors('correo');
        // Dominio principal también aceptado (personal y docentes)
        $this->postJson('/api/register', array_merge($this->datos, ['correo' => 'docente@unap.edu.pe']))
            ->assertCreated();
        $this->postJson('/api/register', array_merge($this->datos, ['password' => '123']))
            ->assertStatus(422)->assertJsonValidationErrors('password');
        $this->postJson('/api/register', array_merge($this->datos, ['rol' => 'Rector']))
            ->assertStatus(422)->assertJsonValidationErrors('rol');
        $this->postJson('/api/register', array_merge($this->datos, ['nombres' => '']))
            ->assertStatus(422)->assertJsonValidationErrors('nombres');
    }

    /** P02 — RF02 */
    public function test_p02_login_correcto_e_incorrecto(): void
    {
        $this->crearUsuario();

        $this->postJson('/api/login', ['correo' => 'alumno@unap.edu.pe', 'password' => 'Secreta2026'])
            ->assertOk()
            ->assertJsonPath('usuario.correo', 'alumno@unap.edu.pe')
            ->assertJsonStructure(['token', 'usuario' => ['id', 'nombres', 'rol']]);

        $this->postJson('/api/login', ['correo' => 'alumno@unap.edu.pe', 'password' => 'otraClave'])
            ->assertUnauthorized()
            ->assertJsonPath('estado', 'ERROR');
    }

    public function test_rutas_protegidas_requieren_token_y_logout_lo_revoca(): void
    {
        $this->getJson('/api/menus')->assertUnauthorized();

        $u = $this->crearUsuario();
        $token = $u->createToken('t')->plainTextToken;
        $this->withToken($token)->getJson('/api/me')->assertOk()->assertJsonPath('usuario.rol', 'Estudiante');
        $this->withToken($token)->postJson('/api/logout')->assertOk();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    /** P14 — RNF04: contraseñas con bcrypt */
    public function test_p14_contrasena_guardada_con_bcrypt(): void
    {
        $this->postJson('/api/register', $this->datos)->assertCreated();
        $hash = DB::table('usuarios')->where('correo', $this->datos['correo'])->value('password');

        $this->assertNotSame('ClaveSegura2026', $hash);
        $this->assertMatchesRegularExpression('/^\$2y\$\d{2}\$/', $hash);
        $this->assertArrayNotHasKey('password', Usuario::first()->toArray());
    }
}
