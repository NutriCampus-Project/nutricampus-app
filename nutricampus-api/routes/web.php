<?php

use App\Http\Controllers\PanelController;
use App\Http\Middleware\SoloEncargadoPanel;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// Panel web del Encargado del comedor.
Route::prefix('panel')->name('panel.')->group(function (): void {
    Route::get('/login', [PanelController::class, 'formularioLogin'])->name('login');
    Route::post('/login', [PanelController::class, 'login'])->name('login.enviar');

    Route::middleware(['auth', SoloEncargadoPanel::class])->group(function (): void {
        Route::post('/logout', [PanelController::class, 'logout'])->name('logout');
        Route::get('/', [PanelController::class, 'inicio'])->name('inicio');
        Route::get('/menus/nuevo', [PanelController::class, 'crear'])->name('menus.crear');
        Route::post('/menus', [PanelController::class, 'guardar'])->name('menus.guardar');
        Route::get('/menus/{id}/editar', [PanelController::class, 'editar'])->whereNumber('id')->name('menus.editar');
        Route::put('/menus/{id}', [PanelController::class, 'actualizar'])->whereNumber('id')->name('menus.actualizar');
        Route::delete('/menus/{id}', [PanelController::class, 'eliminar'])->whereNumber('id')->name('menus.eliminar');
    });
});
