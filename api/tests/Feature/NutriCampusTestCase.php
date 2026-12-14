<?php

namespace Tests\Feature;

use App\Models\Rol;
use App\Models\Usuario;
use Database\Seeders\RolSeeder;
use Database\Seeders\ZonaCampusSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

abstract class NutriCampusTestCase extends TestCase
{
    use RefreshDatabase;

    /** Punto dentro del campus y punto a ~1.3 km fuera. */
    protected const DENTRO = [-15.824007, -70.015913];

    protected const FUERA = [-15.8400, -70.0170];

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed([RolSeeder::class, ZonaCampusSeeder::class]);
    }

    protected function crearUsuario(string $rol = Rol::ESTUDIANTE, string $correo = 'alumno@unap.edu.pe'): Usuario
    {
        return Usuario::create([
            'nombres' => 'Ana',
            'apellidos' => 'Quispe Mamani',
            'correo' => $correo,
            'password' => 'Secreta2026',
            'rol_id' => Rol::where('nombre', $rol)->value('id'),
        ])->load('rol');
    }

    protected function token(Usuario $u): array
    {
        // Evita que el guard reutilice el usuario autenticado en la petición anterior.
        $this->app['auth']->forgetGuards();

        return ['Authorization' => 'Bearer '.$u->createToken('test')->plainTextToken, 'Accept' => 'application/json'];
    }
}
