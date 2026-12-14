<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Rol extends Model
{
    public const ESTUDIANTE = 'Estudiante';
    public const DOCENTE = 'Docente';
    public const ADMINISTRATIVO = 'Administrativo';
    public const ENCARGADO = 'Encargado';

    public const TODOS = [self::ESTUDIANTE, self::DOCENTE, self::ADMINISTRATIVO, self::ENCARGADO];

    protected $table = 'roles';

    protected $fillable = ['nombre', 'descripcion'];

    public function usuarios(): HasMany
    {
        return $this->hasMany(Usuario::class, 'rol_id');
    }
}
