<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\MenuDiario;
use App\Repositories\MenuRepository;
use App\Services\ValidacionMenuService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Gestión (RF03) y consulta (RF04) del menú diario del comedor.
 */
class MenuController extends Controller
{
    public function __construct(
        private ValidacionMenuService $validador,
        private MenuRepository $repositorio,
    ) {}

    /** GET /api/menus?fecha=AAAA-MM-DD (por defecto hoy) o ?desde=&hasta= */
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'fecha' => ['nullable', 'date_format:Y-m-d'],
            'desde' => ['nullable', 'date_format:Y-m-d'],
            'hasta' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:desde'],
        ]);

        if ($request->filled('desde') && $request->filled('hasta')) {
            $menus = $this->repositorio->rango($request->input('desde'), $request->input('hasta'));

            return response()->json([
                'estado' => 'OK',
                'menus' => $menus->map(fn (MenuDiario $m) => $m->aPublico())->values(),
            ]);
        }

        $fecha = $request->input('fecha', now()->toDateString());
        $menus = $this->repositorio->porFecha($fecha);

        return response()->json([
            'estado' => 'OK',
            'fecha' => $fecha,
            'menus' => $menus->map(fn (MenuDiario $m) => $m->aPublico())->values(),
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $menu = $this->repositorio->buscar($id);
        if (! $menu) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'Menú no encontrado.'], 404);
        }

        return response()->json(['estado' => 'OK', 'menu' => $menu->aPublico()]);
    }

    /** POST /api/menus — registra o actualiza el menú de una fecha y turno (solo Encargado). */
    public function store(Request $request): JsonResponse
    {
        return $this->guardar($request, 201);
    }

    /** PUT /api/menus/{id} — actualiza un menú existente (solo Encargado). */
    public function update(Request $request, int $id): JsonResponse
    {
        $menu = $this->repositorio->buscar($id);
        if (! $menu) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'Menú no encontrado.'], 404);
        }
        $request->merge([
            'fecha' => $request->input('fecha', $menu->fecha->format('Y-m-d')),
            'turno' => $request->input('turno', $menu->turno),
        ]);

        if ($request->input('fecha') !== $menu->fecha->format('Y-m-d') || $request->input('turno') !== $menu->turno) {
            $this->repositorio->eliminar($menu);
        }

        return $this->guardar($request, 200);
    }

    public function destroy(int $id): JsonResponse
    {
        $menu = $this->repositorio->buscar($id);
        if (! $menu) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'Menú no encontrado.'], 404);
        }
        $this->repositorio->eliminar($menu);

        return response()->json(['estado' => 'OK', 'mensaje' => 'Menú eliminado.']);
    }

    private function guardar(Request $request, int $codigo): JsonResponse
    {
        $fecha = (string) $request->input('fecha', '');
        $turno = (string) $request->input('turno', '');
        $platos = $request->input('platos', []);
        $platos = is_array($platos) ? array_values(array_filter($platos, 'is_array')) : [];

        $error = $this->validador->validar($fecha, $turno, $platos);
        if ($error !== null) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => $error], 422);
        }

        $menu = $this->repositorio->guardar(
            $fecha, $turno, $platos, $request->user()->id,
            $request->input('observacion') ? mb_substr((string) $request->input('observacion'), 0, 255) : null,
        );

        return response()->json([
            'estado' => 'OK',
            'mensaje' => 'Menú diario publicado correctamente.',
            'menu' => $menu->aPublico(),
        ], $codigo);
    }
}
