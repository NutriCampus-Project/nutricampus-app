<?php

namespace App\Http\Controllers;

use App\Models\ConsumoAgua;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Validator;

/**
 * Meta calórica (RF17) y consumo de agua (RF18) sincronizados con el servidor,
 * para que el usuario no los pierda al cambiar de teléfono.
 */
class PreferenciasController extends Controller
{
    public function mostrar(Request $request): JsonResponse
    {
        /** @var User $usuario */
        $usuario = $request->user();

        return response()->json([
            'estado' => 'OK',
            'preferencias' => $this->formatear($usuario),
        ]);
    }

    public function actualizar(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'meta_kcal' => 'nullable|integer|between:800,6000',
            'meta_vasos_agua' => 'nullable|integer|between:1,20',
        ], [
            'meta_kcal.between' => 'La meta calórica debe estar entre 800 y 6000 kcal.',
            'meta_vasos_agua.between' => 'La meta de agua debe estar entre 1 y 20 vasos.',
        ]);

        if ($validator->fails()) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => $validator->errors()->first()], 422);
        }

        /** @var User $usuario */
        $usuario = $request->user();
        if ($request->has('meta_kcal')) {
            $usuario->meta_kcal = $request->input('meta_kcal');
        }
        if ($request->filled('meta_vasos_agua')) {
            $usuario->meta_vasos_agua = (int) $request->input('meta_vasos_agua');
        }
        $usuario->save();

        return response()->json([
            'estado' => 'OK',
            'mensaje' => 'Preferencias guardadas.',
            'preferencias' => $this->formatear($usuario),
        ]);
    }

    public function agua(Request $request): JsonResponse
    {
        $fecha = $this->fecha($request->query('fecha'));
        if ($fecha === null) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'La fecha debe tener el formato AAAA-MM-DD.'], 422);
        }

        /** @var User $usuario */
        $usuario = $request->user();
        $desde = Carbon::parse($fecha)->subDays(6)->toDateString();

        $registros = ConsumoAgua::query()
            ->where('user_id', $usuario->id)
            ->whereBetween('fecha', [$desde, $fecha])
            ->orderBy('fecha')
            ->get();

        $delDia = $registros->first(fn (ConsumoAgua $c): bool => $c->fecha->toDateString() === $fecha);

        return response()->json([
            'estado' => 'OK',
            'fecha' => $fecha,
            'vasos' => $delDia?->vasos ?? 0,
            'meta_vasos' => (int) ($usuario->meta_vasos_agua ?? 8),
            'ultimos_7_dias' => $registros->map(fn (ConsumoAgua $c): array => [
                'fecha' => $c->fecha->toDateString(),
                'vasos' => $c->vasos,
            ])->values()->all(),
        ]);
    }

    public function guardarAgua(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'fecha' => 'nullable|date_format:Y-m-d',
            'vasos' => 'required|integer|between:0,30',
        ], [
            'vasos.required' => 'Indique la cantidad de vasos.',
            'vasos.between' => 'La cantidad de vasos debe estar entre 0 y 30.',
        ]);

        if ($validator->fails()) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => $validator->errors()->first()], 422);
        }

        $fecha = $this->fecha($request->input('fecha'));
        if ($fecha === null || $fecha > now()->toDateString()) {
            return response()->json(['estado' => 'ERROR', 'mensaje' => 'No se puede registrar agua en una fecha futura.'], 422);
        }

        /** @var User $usuario */
        $usuario = $request->user();
        $registro = ConsumoAgua::query()->updateOrCreate(
            ['user_id' => $usuario->id, 'fecha' => $fecha],
            ['vasos' => (int) $request->input('vasos')]
        );

        return response()->json([
            'estado' => 'OK',
            'mensaje' => 'Consumo de agua guardado.',
            'fecha' => $fecha,
            'vasos' => $registro->vasos,
            'meta_vasos' => (int) ($usuario->meta_vasos_agua ?? 8),
        ]);
    }

    /**
     * @return array{meta_kcal: ?int, meta_vasos_agua: int}
     */
    private function formatear(User $usuario): array
    {
        return [
            'meta_kcal' => $usuario->meta_kcal !== null ? (int) $usuario->meta_kcal : null,
            'meta_vasos_agua' => (int) ($usuario->meta_vasos_agua ?? 8),
        ];
    }

    private function fecha(mixed $valor): ?string
    {
        if ($valor === null || $valor === '') {
            return now()->toDateString();
        }

        $texto = (string) $valor;
        if (! preg_match('/^\d{4}-\d{2}-\d{2}$/', $texto)) {
            return null;
        }

        try {
            return Carbon::createFromFormat('Y-m-d', $texto)->toDateString();
        } catch (\Throwable) {
            return null;
        }
    }
}
