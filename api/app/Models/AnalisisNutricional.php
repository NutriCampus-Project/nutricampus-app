<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class AnalisisNutricional extends Model
{
    protected $table = 'analisis_nutricionales';

    protected $fillable = [
        'usuario_id', 'imagen', 'latitud', 'longitud',
        'calorias', 'proteinas', 'carbohidratos', 'proveedor_ia', 'tiempo_ms',
    ];

    protected function casts(): array
    {
        return [
            'latitud' => 'float',
            'longitud' => 'float',
            'calorias' => 'float',
            'proteinas' => 'float',
            'carbohidratos' => 'float',
        ];
    }

    public function usuario(): BelongsTo
    {
        return $this->belongsTo(Usuario::class, 'usuario_id');
    }

    public function alimentos(): HasMany
    {
        return $this->hasMany(AlimentoDetectado::class, 'analisis_id');
    }

    public function aPublico(): array
    {
        return [
            'id' => $this->id,
            'fecha' => $this->created_at?->toIso8601String(),
            'imagen_url' => asset('storage/'.$this->imagen),
            'latitud' => $this->latitud,
            'longitud' => $this->longitud,
            'calorias' => round($this->calorias, 1),
            'proteinas' => round($this->proteinas, 1),
            'carbohidratos' => round($this->carbohidratos, 1),
            'proveedor_ia' => $this->proveedor_ia,
            'tiempo_ms' => $this->tiempo_ms,
            'alimentos' => $this->alimentos->map(fn (AlimentoDetectado $a) => [
                'nombre' => $a->nombre,
                'porcion' => $a->porcion,
                'calorias' => round($a->calorias, 1),
                'proteinas' => round($a->proteinas, 1),
                'carbohidratos' => round($a->carbohidratos, 1),
                'confianza' => $a->confianza,
            ])->values()->all(),
        ];
    }
}
