<?php

namespace App\Repositories;

use App\Models\MenuDiario;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

/**
 * Patrón Repository: concentra el acceso a las tablas menus y platos.
 */
class MenuRepository
{
    /** @return Collection<int, MenuDiario> */
    public function porFecha(string $fecha): Collection
    {
        return MenuDiario::with(['platos', 'encargado'])
            ->whereDate('fecha', $fecha)
            ->get()
            ->sortBy(fn (MenuDiario $m) => array_search($m->turno, MenuDiario::TURNOS))
            ->values();
    }

    /** @return Collection<int, MenuDiario> */
    public function rango(string $desde, string $hasta): Collection
    {
        return MenuDiario::with(['platos', 'encargado'])
            ->whereDate('fecha', '>=', $desde)
            ->whereDate('fecha', '<=', $hasta)
            ->orderBy('fecha')
            ->get();
    }

    public function buscar(int $id): ?MenuDiario
    {
        return MenuDiario::with(['platos', 'encargado'])->find($id);
    }

    /**
     * Crea o reemplaza el menú de una fecha y turno (registrar o actualizar, RF03).
     */
    public function guardar(string $fecha, string $turno, array $platos, int $usuarioId, ?string $observacion = null): MenuDiario
    {
        return DB::transaction(function () use ($fecha, $turno, $platos, $usuarioId, $observacion) {
            $menu = MenuDiario::whereDate('fecha', $fecha)->where('turno', $turno)->first()
                ?? new MenuDiario(['fecha' => $fecha, 'turno' => $turno]);

            $menu->usuario_id = $usuarioId;
            $menu->observacion = $observacion;
            $menu->save();
            $menu->touch();

            $menu->platos()->delete();
            foreach ($platos as $p) {
                $menu->platos()->create([
                    'nombre' => trim($p['nombre']),
                    'descripcion' => isset($p['descripcion']) ? trim((string) $p['descripcion']) : null,
                    'ingredientes' => trim($p['ingredientes']),
                ]);
            }

            return $menu->load(['platos', 'encargado']);
        });
    }

    public function eliminar(MenuDiario $menu): void
    {
        $menu->delete();
    }
}
