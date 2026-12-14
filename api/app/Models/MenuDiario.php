<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class MenuDiario extends Model
{
    public const TURNOS = ['Desayuno', 'Almuerzo', 'Cena'];

    protected $table = 'menus';

    protected $fillable = ['fecha', 'turno', 'observacion', 'usuario_id'];

    protected function casts(): array
    {
        return ['fecha' => 'date:Y-m-d'];
    }

    public function platos(): HasMany
    {
        return $this->hasMany(Plato::class, 'menu_id');
    }

    public function encargado(): BelongsTo
    {
        return $this->belongsTo(Usuario::class, 'usuario_id');
    }

    public function aPublico(): array
    {
        return [
            'id' => $this->id,
            'fecha' => $this->fecha->format('Y-m-d'),
            'turno' => $this->turno,
            'observacion' => $this->observacion,
            'publicado_por' => $this->encargado ? trim($this->encargado->nombres.' '.$this->encargado->apellidos) : null,
            'actualizado_en' => $this->updated_at?->toIso8601String(),
            'platos' => $this->platos->map(fn (Plato $p) => [
                'id' => $p->id,
                'nombre' => $p->nombre,
                'descripcion' => $p->descripcion,
                'ingredientes' => $p->ingredientes,
            ])->values()->all(),
        ];
    }
}
