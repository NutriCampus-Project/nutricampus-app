<?php

namespace App\Support;

use Illuminate\Mail\Mailable;
use Illuminate\Support\Facades\Mail;
use Throwable;

/**
 * Envía correos sin hacer esperar al usuario: por defecto el envío se
 * ejecuta después de responder la petición HTTP (no requiere un worker de
 * colas). Con NUTRICAMPUS_CORREO_SEGUNDO_PLANO=false se envía en el acto.
 */
class EnvioCorreo
{
    public static function enviar(string $destinatario, Mailable $correo): void
    {
        $enviar = static function () use ($destinatario, $correo): void {
            try {
                Mail::to($destinatario)->send($correo);
            } catch (Throwable $e) {
                report($e);
            }
        };

        if ((bool) config('services.nutricampus.correo_segundo_plano', true)) {
            app()->terminating($enviar);

            return;
        }

        Mail::to($destinatario)->send($correo);
    }
}
