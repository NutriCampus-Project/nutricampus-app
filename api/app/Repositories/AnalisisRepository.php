<?php

namespace App\Repositories;

use App\Models\AnalisisNutricional;
use App\Services\Vision\ResultadoVision;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

/**
 * Patrón Repository: historial de análisis nutricionales (RF10).
 */
class AnalisisRepository
{
    public function guardar(int $usuarioId, string $rutaImagen, float $lat, float $lng, ResultadoVision $resultado, string $proveedor, int $tiempoMs): AnalisisNutricional
    {
        return DB::transaction(function () use ($usuarioId, $rutaImagen, $lat, $lng, $resultado, $proveedor, $tiempoMs) {
            $analisis = AnalisisNutricional::create([
                'usuario_id' => $usuarioId,
                'imagen' => $rutaImagen,
                'latitud' => $lat,
                'longitud' => $lng,
                'calorias' => $resultado->totalCalorias(),
                'proteinas' => $resultado->totalProteinas(),
                'carbohidratos' => $resultado->totalCarbohidratos(),
                'proveedor_ia' => $proveedor,
                'tiempo_ms' => $tiempoMs,
            ]);
            foreach ($resultado->alimentos as $a) {
                $analisis->alimentos()->create($a);
            }

            return $analisis->load('alimentos');
        });
    }

    public function historialDe(int $usuarioId, int $porPagina = 20): LengthAwarePaginator
    {
        return AnalisisNutricional::with('alimentos')
            ->where('usuario_id', $usuarioId)
            ->latest('id')
            ->paginate($porPagina);
    }

    public function delUsuario(int $usuarioId, int $id): ?AnalisisNutricional
    {
        return AnalisisNutricional::with('alimentos')
            ->where('usuario_id', $usuarioId)
            ->find($id);
    }

    /** Totales del día para el resumen del perfil. */
    public function resumenDelDia(int $usuarioId, string $fecha): array
    {
        $fila = AnalisisNutricional::where('usuario_id', $usuarioId)
            ->whereDate('created_at', $fecha)
            ->selectRaw('COUNT(*) as cantidad, COALESCE(SUM(calorias),0) as calorias, COALESCE(SUM(proteinas),0) as proteinas, COALESCE(SUM(carbohidratos),0) as carbohidratos')
            ->first();

        return [
            'fecha' => $fecha,
            'cantidad' => (int) $fila->cantidad,
            'calorias' => round((float) $fila->calorias, 1),
            'proteinas' => round((float) $fila->proteinas, 1),
            'carbohidratos' => round((float) $fila->carbohidratos, 1),
        ];
    }
}
