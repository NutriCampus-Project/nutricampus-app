<?php

namespace Tests\Feature;

use App\Mail\CodigoVerificacionMail;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CuentaTest extends TestCase
{
    use RefreshDatabase;

    private function usuario(string $clave = 'ClaveSegura123'): User
    {
        return User::factory()->create([
            'name' => 'Ana Quispe',
            'email' => 'ana@est.unap.edu.pe',
            'rol' => 'Estudiante',
            'password' => Hash::make($clave),
            'email_verified_at' => now(),
        ]);
    }

    public function test_recuperar_contrasena_con_codigo_e_iniciar_sesion(): void
    {
        Mail::fake();
        $usuario = $this->usuario();
        $codigo = null;

        $this->postJson('/api/forgot-password', ['correo' => 'ana@est.unap.edu.pe'])
            ->assertStatus(200)->assertJsonPath('estado', 'OK');

        Mail::assertSent(CodigoVerificacionMail::class, function (CodigoVerificacionMail $m) use (&$codigo) {
            $codigo = $m->codigo;

            return $m->proposito === 'recuperacion';
        });

        $this->postJson('/api/reset-password', [
            'correo' => 'ana@est.unap.edu.pe', 'codigo' => '000000', 'password' => 'NuevaClave2026',
        ])->assertStatus(422);

        $this->postJson('/api/reset-password', [
            'correo' => 'ana@est.unap.edu.pe', 'codigo' => $codigo, 'password' => 'NuevaClave2026',
        ])->assertStatus(200)->assertJsonStructure(['token', 'usuario']);

        $this->assertTrue(Hash::check('NuevaClave2026', $usuario->fresh()->password));
        $this->postJson('/api/login', ['correo' => 'ana@est.unap.edu.pe', 'password' => 'NuevaClave2026'])
            ->assertStatus(200);
    }

    public function test_forgot_password_no_revela_si_el_correo_existe(): void
    {
        Mail::fake();
        $this->postJson('/api/forgot-password', ['correo' => 'nadie@est.unap.edu.pe'])
            ->assertStatus(200)->assertJsonPath('estado', 'OK');
        Mail::assertNothingSent();
    }

    public function test_editar_perfil_y_cambiar_contrasena(): void
    {
        $usuario = $this->usuario();
        Sanctum::actingAs($usuario);

        $this->putJson('/api/me', ['nombres' => 'Ana Lucía', 'apellidos' => 'Quispe Mamani'])
            ->assertStatus(200)
            ->assertJsonPath('usuario.nombre_completo', 'Ana Lucía Quispe Mamani');

        $this->putJson('/api/me/password', ['password_actual' => 'mala', 'password' => 'OtraClave2026'])
            ->assertStatus(422);
        $this->putJson('/api/me/password', ['password_actual' => 'ClaveSegura123', 'password' => 'OtraClave2026'])
            ->assertStatus(200);
        $this->assertTrue(Hash::check('OtraClave2026', $usuario->fresh()->password));
    }

    public function test_eliminar_cuenta_borra_usuario_historial_y_fotos(): void
    {
        Storage::fake('public');
        $usuario = $this->usuario();
        Sanctum::actingAs($usuario);

        $escaneo = $this->post('/api/escaneos', [
            'foto' => UploadedFile::fake()->image('almuerzo.jpg', 64, 64),
            'porciones' => ['trucha_frita' => 150],
        ], ['Accept' => 'application/json'])->assertStatus(200);

        $id = $escaneo->json('analisis_id');
        $this->assertNotNull($escaneo->json('imagen_url'));
        $historial = $this->getJson('/api/historial')->assertStatus(200);
        $historial->assertJsonPath('resumen_hoy.cantidad', 1);
        $this->assertNotNull($historial->json('historial.0.imagen_url'));
        $this->assertCount(1, Storage::disk('public')->allFiles('analisis'));

        $this->deleteJson('/api/me', ['password' => 'mala'])->assertStatus(422);
        $this->deleteJson('/api/me', ['password' => 'ClaveSegura123'])->assertStatus(200);

        $this->assertDatabaseMissing('users', ['id' => $usuario->id]);
        $this->assertDatabaseMissing('analisis_nutricionales', ['id' => $id]);
        $this->assertCount(0, Storage::disk('public')->allFiles('analisis'));
    }

    public function test_health_indica_si_la_ia_esta_configurada(): void
    {
        config()->set('services.gemini.api_key', '');
        $this->getJson('/api/health')
            ->assertStatus(200)
            ->assertJsonPath('ia.gemini_configurado', false);
    }
}
