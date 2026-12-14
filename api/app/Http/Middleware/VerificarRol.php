<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Restringe una ruta a uno o más roles. Uso: ->middleware('rol:Encargado')
 */
class VerificarRol
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $usuario = $request->user();
        if (! $usuario || ! in_array($usuario->rol?->nombre, $roles, true)) {
            return response()->json([
                'estado' => 'ERROR',
                'mensaje' => 'Acceso denegado: solo el encargado del comedor puede realizar esta operación.',
            ], 403);
        }

        return $next($request);
    }
}
