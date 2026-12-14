<?php

namespace App\Repositories;

use App\Models\Rol;
use App\Models\Usuario;

class UsuarioRepository
{
    public function buscarPorCorreo(string $correo): ?Usuario
    {
        return Usuario::with('rol')->where('correo', mb_strtolower(trim($correo)))->first();
    }

    public function existeCorreo(string $correo): bool
    {
        return Usuario::where('correo', mb_strtolower(trim($correo)))->exists();
    }

    public function crear(array $datos): Usuario
    {
        $rol = Rol::where('nombre', $datos['rol'])->firstOrFail();

        $usuario = Usuario::create([
            'nombres' => trim($datos['nombres']),
            'apellidos' => trim($datos['apellidos']),
            'correo' => mb_strtolower(trim($datos['correo'])),
            'password' => $datos['password'], // el cast 'hashed' aplica bcrypt
            'rol_id' => $rol->id,
        ]);

        return $usuario->load('rol');
    }
}
