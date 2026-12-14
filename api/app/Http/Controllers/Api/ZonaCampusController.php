<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\Geo\ZonaCampusService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Entrega a la app el polígono del campus (RF05) y permite validar un punto.
 */
class ZonaCampusController extends Controller
{
    public function __construct(private ZonaCampusService $zonas) {}

    public function show(): JsonResponse
    {
        $zona = $this->zonas->zonaActiva();
        if (! $zona) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'No hay una zona de campus configurada.'], 404);
        }

        return response()->json(['estado' => 'OK', 'zona' => $zona->aPublico()]);
    }

    public function validar(Request $request): JsonResponse
    {
        $datos = $request->validate([
            'latitud' => ['required', 'numeric', 'between:-90,90'],
            'longitud' => ['required', 'numeric', 'between:-180,180'],
        ]);
        $validador = $this->zonas->validador();
        if (! $validador) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'No hay una zona de campus configurada.'], 404);
        }
        $lat = (float) $datos['latitud'];
        $lng = (float) $datos['longitud'];

        return response()->json([
            'estado' => 'OK',
            'dentro' => $validador->permiteUbicacion($lat, $lng),
            'distancia_borde_m' => round($validador->distanciaAlBordeM($lat, $lng), 1),
        ]);
    }
}
