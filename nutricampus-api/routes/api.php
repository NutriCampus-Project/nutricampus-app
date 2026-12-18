<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\EscanerController;
use App\Http\Controllers\HistorialController;
use App\Http\Controllers\MenuController;
use App\Http\Controllers\PreferenciasController;
use App\Http\Controllers\ZonaCampusController;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

Route::get('/health', function () {
    // Disponibilidad (RNF07): comprueba también la base de datos y cuánto tarda en responder.
    $inicio = hrtime(true);
    try {
        DB::select('select 1');
        $baseDatos = 'OK';
    } catch (Throwable) {
        $baseDatos = 'ERROR';
    }
    $msBaseDatos = round((hrtime(true) - $inicio) / 1_000_000, 1);

    return response()->json([
        'estado' => $baseDatos === 'OK' ? 'OK' : 'DEGRADADO',
        'servicio' => 'nutricampus-api',
        'timestamp' => now()->toIso8601String(),
        'base_datos' => $baseDatos,
        'base_datos_ms' => $msBaseDatos,
    ], $baseDatos === 'OK' ? 200 : 503);
});

Route::post('/register', [AuthController::class, 'register']);
Route::post('/verify-email', [AuthController::class, 'verifyEmail']);
Route::post('/resend-code', [AuthController::class, 'resendCode'])->middleware('throttle:3,15');
Route::post('/forgot-password', [AuthController::class, 'forgotPassword'])->middleware('throttle:3,15');
Route::post('/reset-password', [AuthController::class, 'resetPassword']);
Route::post('/login', [AuthController::class, 'login']);

Route::get('/menus', [MenuController::class, 'index']);
Route::get('/menus/hoy', [MenuController::class, 'hoy']);

Route::get('/zonas-campus', [ZonaCampusController::class, 'index']);
Route::post('/zonas-campus/validar', [ZonaCampusController::class, 'validar']);

Route::middleware('auth:sanctum')->group(function (): void {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);
    Route::put('/me', [AuthController::class, 'updateProfile']);
    Route::put('/me/password', [AuthController::class, 'updatePassword']);
    Route::delete('/me', [AuthController::class, 'deleteAccount']);
    Route::get('/me/preferencias', [PreferenciasController::class, 'mostrar']);
    Route::put('/me/preferencias', [PreferenciasController::class, 'actualizar']);
    Route::get('/agua', [PreferenciasController::class, 'agua']);
    Route::put('/agua', [PreferenciasController::class, 'guardarAgua']);

    Route::get('/historial', [HistorialController::class, 'index']);
    Route::get('/historial/{id}', [HistorialController::class, 'show']);
    Route::delete('/historial/{id}', [HistorialController::class, 'destroy']);

    Route::middleware('role:Encargado')->group(function (): void {
        Route::post('/menus', [MenuController::class, 'store']);
        Route::put('/menus/{id}', [MenuController::class, 'update']);
        Route::delete('/menus/{id}', [MenuController::class, 'destroy']);
    });
});

Route::post('/escaneos', [EscanerController::class, 'escanear']);
