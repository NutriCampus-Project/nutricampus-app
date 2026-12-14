<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class AlimentoDetectado extends Model
{
    protected $table = 'alimentos_detectados';

    protected $fillable = ['analisis_id', 'nombre', 'porcion', 'calorias', 'proteinas', 'carbohidratos', 'confianza'];

    protected function casts(): array
    {
        return [
            'calorias' => 'float',
            'proteinas' => 'float',
            'carbohidratos' => 'float',
            'confianza' => 'float',
        ];
    }

    public function analisis(): BelongsTo
    {
        return $this->belongsTo(AnalisisNutricional::class, 'analisis_id');
    }
}
