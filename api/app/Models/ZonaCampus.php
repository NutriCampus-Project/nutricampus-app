<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ZonaCampus extends Model
{
    protected $table = 'zonas_campus';

    protected $fillable = ['nombre', 'poligono', 'margen_metros', 'activa'];

    protected function casts(): array
    {
        return [
            'poligono' => 'array',
            'margen_metros' => 'float',
            'activa' => 'boolean',
        ];
    }

    public function aPublico(): array
    {
        return [
            'id' => $this->id,
            'nombre' => $this->nombre,
            'margen_metros' => $this->margen_metros,
            'vertices' => array_map(fn ($p) => ['lat' => (float) $p[0], 'lng' => (float) $p[1]], $this->poligono),
        ];
    }
}
