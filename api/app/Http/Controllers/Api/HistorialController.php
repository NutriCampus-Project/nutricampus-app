<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AnalisisNutricional;
use App\Repositories\AnalisisRepository;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

/**
 * Historial de análisis nutricionales del usuario (RF10).
 */
class HistorialController extends Controller
{
    public function __construct(private AnalisisRepository $analisis) {}

    public function index(Request $request): JsonResponse
    {
        $pagina = $this->analisis->historialDe($request->user()->id, (int) $request->input('por_pagina', 20));

        return response()->json([
            'estado' => 'OK',
            'resumen_hoy' => $this->analisis->resumenDelDia($request->user()->id, now()->toDateString()),
            'analisis' => collect($pagina->items())->map(fn (AnalisisNutricional $a) => $a->aPublico())->values(),
            'pagina' => $pagina->currentPage(),
            'ultima_pagina' => $pagina->lastPage(),
            'total' => $pagina->total(),
        ]);
    }

    public function show(Request $request, int $id): JsonResponse
    {
        $a = $this->analisis->delUsuario($request->user()->id, $id);
        if (! $a) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'Análisis no encontrado.'], 404);
        }

        return response()->json(['estado' => 'OK', 'analisis' => $a->aPublico()]);
    }

    public function destroy(Request $request, int $id): JsonResponse
    {
        $a = $this->analisis->delUsuario($request->user()->id, $id);
        if (! $a) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'Análisis no encontrado.'], 404);
        }
        Storage::disk('public')->delete($a->imagen);
        $a->delete();

        return response()->json(['estado' => 'OK', 'mensaje' => 'Análisis eliminado del historial.']);
    }
}
