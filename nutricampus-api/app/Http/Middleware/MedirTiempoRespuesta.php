<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Symfony\Component\HttpFoundation\Response;

/**
 * Mide el tiempo de cada solicitud a la API (RNF01: menú en menos de 3 s; RNF02: análisis en menos de 8 s).
 * Agrega las cabeceras X-Response-Time-Ms y Server-Timing, y registra en el log las solicitudes lentas.
 */
class MedirTiempoRespuesta
{
    public function handle(Request $request, Closure $next): Response
    {
        $inicio = hrtime(true);

        /** @var Response $respuesta */
        $respuesta = $next($request);

        $ms = (hrtime(true) - $inicio) / 1_000_000;
        $respuesta->headers->set('X-Response-Time-Ms', number_format($ms, 1, '.', ''));
        $respuesta->headers->set('Server-Timing', 'app;dur='.number_format($ms, 1, '.', ''));

        $umbral = (int) config('services.nutricampus.slow_request_ms', 3000);
        if ($ms > $umbral) {
            Log::warning('Solicitud lenta', [
                'metodo' => $request->method(),
                'ruta' => $request->path(),
                'estado' => $respuesta->getStatusCode(),
                'ms' => round($ms, 1),
            ]);
        }

        return $respuesta;
    }
}
