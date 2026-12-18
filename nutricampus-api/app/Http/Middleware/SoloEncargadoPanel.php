<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

/**
 * Deja pasar al panel web solo al Encargado con el correo verificado.
 */
class SoloEncargadoPanel
{
    public function handle(Request $request, Closure $next): Response
    {
        $usuario = Auth::user();

        if ($usuario === null || $usuario->rol !== 'Encargado' || $usuario->email_verified_at === null) {
            Auth::logout();

            return redirect()->route('panel.login')
                ->withErrors(['correo' => 'El panel web es solo para el Encargado del comedor.']);
        }

        return $next($request);
    }
}
