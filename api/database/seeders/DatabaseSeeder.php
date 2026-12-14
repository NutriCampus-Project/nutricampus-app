<?php

namespace Database\Seeders;

use App\Models\Rol;
use App\Models\Usuario;
use App\Models\ZonaCampus;
use App\Repositories\MenuRepository;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call(RolSeeder::class);
        $this->call(ZonaCampusSeeder::class);

        $encargado = Usuario::firstOrCreate(['correo' => 'encargado@unap.edu.pe'], [
            'nombres' => 'Encargado',
            'apellidos' => 'Comedor Universitario',
            'password' => 'Comedor2026',
            'rol_id' => Rol::where('nombre', Rol::ENCARGADO)->value('id'),
        ]);
        Usuario::firstOrCreate(['correo' => 'estudiante@unap.edu.pe'], [
            'nombres' => 'Estudiante',
            'apellidos' => 'de Prueba',
            'password' => 'Estudiante2026',
            'rol_id' => Rol::where('nombre', Rol::ESTUDIANTE)->value('id'),
        ]);

        // Menú de ejemplo para hoy y los próximos días.
        $repo = app(MenuRepository::class);
        $semana = [
            [
                'Desayuno' => [['nombre' => 'Quinua con manzana', 'ingredientes' => 'Quinua, manzana, canela, azúcar'], ['nombre' => 'Pan con queso', 'ingredientes' => 'Pan, queso fresco']],
                'Almuerzo' => [['nombre' => 'Sopa de quinua', 'ingredientes' => 'Quinua, papa, zanahoria, habas'], ['nombre' => 'Trucha frita con arroz', 'ingredientes' => 'Trucha, arroz, papa sancochada, ensalada']],
            ],
            [
                'Desayuno' => [['nombre' => 'Avena con leche', 'ingredientes' => 'Avena, leche, canela'], ['nombre' => 'Pan con huevo', 'ingredientes' => 'Pan, huevo']],
                'Almuerzo' => [['nombre' => 'Chairo puneño', 'ingredientes' => 'Chuño, carne de res, chalona, habas, papa'], ['nombre' => 'Pesque de quinua con guiso de res', 'ingredientes' => 'Quinua, carne de res, queso, leche, arroz']],
            ],
            [
                'Desayuno' => [['nombre' => 'Api de maíz morado', 'ingredientes' => 'Maíz morado, canela, clavo'], ['nombre' => 'Pan con mantequilla', 'ingredientes' => 'Pan, mantequilla']],
                'Almuerzo' => [['nombre' => 'Sopa de verduras', 'ingredientes' => 'Zapallo, zanahoria, papa, fideos'], ['nombre' => 'Pollo al horno con arroz', 'ingredientes' => 'Pollo, arroz, papa dorada, ensalada']],
            ],
        ];
        foreach (range(0, 6) as $d) {
            $fecha = now()->addDays($d)->toDateString();
            foreach ($semana[$d % 3] as $turno => $platos) {
                $repo->guardar($fecha, $turno, $platos, $encargado->id);
            }
        }
    }
}
