<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ConsumoAgua extends Model
{
    protected $table = 'consumos_agua';

    protected $fillable = ['user_id', 'fecha', 'vasos'];

    protected function casts(): array
    {
        return [
            'fecha' => 'date:Y-m-d',
            'vasos' => 'integer',
        ];
    }

    public function usuario(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }
}
