<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Repositories\AnalisisRepository;
use App\Services\Geo\ZonaCampusService;
use App\Services\Vision\ErrorVisionIA;
use App\Services\Vision\ServicioVisionIA;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;

/**
 * Escáner nutricional (RF05 a RF09). Cliente del patrón Adapter:
 * depende solo de la interfaz ServicioVisionIA.
 */
class EscanerController extends Controller
{
    public function __construct(
        private ServicioVisionIA $vision,
        private ZonaCampusService $zonas,
        private AnalisisRepository $analisis,
    ) {}

    /** POST /api/analisis (multipart: imagen, latitud, longitud) */
    public function analizar(Request $request): JsonResponse
    {
        $datos = $request->validate([
            'imagen' => ['required', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'], // 5 MB (RNF02)
            'latitud' => ['required', 'numeric', 'between:-90,90'],
            'longitud' => ['required', 'numeric', 'between:-180,180'],
        ], [
            'imagen.max' => 'La imagen no puede superar los 5 MB.',
            'imagen.image' => 'El archivo debe ser una imagen.',
        ]);

        $lat = (float) $datos['latitud'];
        $lng = (float) $datos['longitud'];

        // El servidor revalida la ubicación (no confía solo en la app) — RF05/RF06.
        $validador = $this->zonas->validador();
        if ($validador && ! $validador->permiteUbicacion($lat, $lng)) {
            return response()->json([
                'estado' => 'FUERA_DEL_CAMPUS',
                'mensaje' => 'El escáner nutricional solo está disponible dentro del campus de la UNA Puno.',
                'distancia_borde_m' => round($validador->distanciaAlBordeM($lat, $lng), 1),
            ], 403);
        }

        $archivo = $request->file('imagen');
        $contenido = $archivo->get();
        $mime = $archivo->getMimeType() ?: 'image/jpeg';

        $inicio = hrtime(true);
        try {
            $resultado = $this->vision->analizarImagen($contenido, $mime);
        } catch (ErrorVisionIA $e) {
            Log::warning('Error del servicio de IA', ['mensaje' => $e->getMessage()]);

            return response()->json([
                'estado' => 'ERROR_IA',
                'mensaje' => 'No se pudo analizar la imagen en este momento. Inténtalo nuevamente.',
                'detalle' => config('app.debug') ? $e->getMessage() : null,
            ], 502);
        }
        $tiempoMs = (int) round((hrtime(true) - $inicio) / 1e6);

        if (! $resultado->esComida || count($resultado->alimentos) === 0) {
            return response()->json([
                'estado' => 'SIN_ALIMENTOS',
                'mensaje' => 'No se identificaron alimentos en la fotografía. Toma la foto del plato completo, con buena luz.',
            ], 422);
        }

        $ruta = $archivo->store('analisis/'.$request->user()->id, 'public');

        $registro = $this->analisis->guardar(
            $request->user()->id, $ruta, $lat, $lng, $resultado, $this->vision->nombre(), $tiempoMs,
        );

        return response()->json([
            'estado' => 'OK',
            'mensaje' => 'Análisis nutricional completado.',
            'aviso' => 'Valores estimados por inteligencia artificial; no reemplazan la evaluación de un nutricionista.',
            'analisis' => $registro->aPublico(),
        ], 201);
    }
}
