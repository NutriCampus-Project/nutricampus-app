<?php

namespace App\Providers;

use App\Services\Vision\ClienteApiGemini;
use App\Services\Vision\ProveedorVisionDemo;
use App\Services\Vision\ProveedorVisionIA;
use App\Services\Vision\ServicioVisionIA;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // Patrón Adapter: aquí se elige qué adaptador implementa ServicioVisionIA (RNF08).
        $this->app->bind(ServicioVisionIA::class, function () {
            if (config('nutricampus.proveedor_ia') === 'demo') {
                return new ProveedorVisionDemo;
            }

            return new ProveedorVisionIA(new ClienteApiGemini(
                (string) config('nutricampus.gemini.api_key'),
                (string) config('nutricampus.gemini.modelo'),
                (string) config('nutricampus.gemini.url_base'),
                (int) config('nutricampus.gemini.timeout'),
            ));
        });
    }

    public function boot(): void
    {
        //
    }
}
