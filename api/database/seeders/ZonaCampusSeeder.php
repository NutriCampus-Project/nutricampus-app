<?php

namespace Database\Seeders;

use App\Models\ZonaCampus;
use Illuminate\Database\Seeder;

class ZonaCampusSeeder extends Seeder
{
    /** Perímetro de la Ciudad Universitaria de la UNA Puno (vértices medidos en Google Maps). */
    public const POLIGONO_UNA_PUNO = [
        [-15.828183948756864, -70.01690239357274],
        [-15.825370885616998, -70.01143820889554],
        [-15.82382353978454, -70.01208191746507],
        [-15.822156375426285, -70.01568763167512],
        [-15.82145566996163, -70.01940498364026],
        [-15.82304975876398, -70.01996250086003],
    ];

    public function run(): void
    {
        ZonaCampus::updateOrCreate(
            ['nombre' => 'Ciudad Universitaria UNA Puno'],
            ['poligono' => self::POLIGONO_UNA_PUNO, 'margen_metros' => 15, 'activa' => true],
        );
    }
}
