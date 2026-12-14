<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\EscanerController;
use App\Http\Controllers\Api\HistorialController;
use App\Http\Controllers\Api\MenuController;
use App\Http\Controllers\Api\ZonaCampusController;
use Illuminate\Support\Facades\Route;

Route::get('/estado', fn () => response()->json([
    'estado' => 'OK',
    'servicio' => 'NutriCampus API',
    'version' => '1.0.0',
    'proveedor_ia' => app(\App\Services\Vision\ServicioVisionIA::class)->nombre(),
    'hora' => now()->toIso8601String(),
]));

// RF01, RF02
Route::post('/register', [AuthController::class, 'register'])->middleware('throttle:10,1');
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);

    // RF04 (consulta) y RF03 (gestión, solo Encargado)
    Route::get('/menus', [MenuController::class, 'index']);
    Route::get('/menus/{id}', [MenuController::class, 'show'])->whereNumber('id');
    Route::middleware('rol:Encargado')->group(function () {
        Route::post('/menus', [MenuController::class, 'store']);
        Route::put('/menus/{id}', [MenuController::class, 'update'])->whereNumber('id');
        Route::delete('/menus/{id}', [MenuController::class, 'destroy'])->whereNumber('id');
    });

    // RF05, RF06
    Route::get('/zona-campus', [ZonaCampusController::class, 'show']);
    Route::post('/zona-campus/validar', [ZonaCampusController::class, 'validar']);

    // RF07, RF08, RF09
    Route::post('/analisis', [EscanerController::class, 'analizar'])->middleware('throttle:20,1');

    // RF10
    Route::get('/historial', [HistorialController::class, 'index']);
    Route::get('/historial/{id}', [HistorialController::class, 'show'])->whereNumber('id');
    Route::delete('/historial/{id}', [HistorialController::class, 'destroy'])->whereNumber('id');
});
