<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\Storage;

class AnalisisNutricional extends Model
{
    protected $table = 'analisis_nutricionales';

    protected $fillable = [
        'user_id',
        'archivo',
        'imagen_path',
        'tamano_kb',
        'proveedor',
        'confianza',
        'latitud',
        'longitud',
        'calorias_kcal',
        'proteinas_g',
        'carbohidratos_g',
        'evaluacion_nutricional',
    ];

    protected function casts(): array
    {
        return [
            'tamano_kb' => 'integer',
            'confianza' => 'float',
            'latitud' => 'float',
            'longitud' => 'float',
            'calorias_kcal' => 'float',
            'proteinas_g' => 'float',
            'carbohidratos_g' => 'float',
            'evaluacion_nutricional' => 'array',
        ];
    }

    public function usuario(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function alimentos(): HasMany
    {
        return $this->hasMany(AlimentoDetectado::class, 'analisis_nutricional_id');
    }

    /**
     * URL pública de la foto del plato (requiere `php artisan storage:link`).
     */
    public function imagenUrl(): ?string
    {
        return $this->imagen_path !== null
            ? Storage::disk('public')->url($this->imagen_path)
            : null;
    }
}
