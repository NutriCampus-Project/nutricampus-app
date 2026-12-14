<?php

namespace Database\Seeders;

use App\Models\Rol;
use Illuminate\Database\Seeder;

class RolSeeder extends Seeder
{
    public function run(): void
    {
        $roles = [
            Rol::ESTUDIANTE => 'Estudiante de la UNA Puno',
            Rol::DOCENTE => 'Docente de la UNA Puno',
            Rol::ADMINISTRATIVO => 'Personal administrativo',
            Rol::ENCARGADO => 'Encargado del comedor universitario (publica el menú)',
        ];
        foreach ($roles as $nombre => $descripcion) {
            Rol::firstOrCreate(['nombre' => $nombre], ['descripcion' => $descripcion]);
        }
    }
}
