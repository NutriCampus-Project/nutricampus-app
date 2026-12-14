<?php

namespace App\Services\Vision;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;

/**
 * Clase "adaptada" del patrón Adapter: cliente HTTP de la API externa
 * Google Gemini (generateContent). No conoce nada del dominio NutriCampus.
 */
class ClienteApiGemini
{
    public function __construct(
        private string $apiKey,
        private string $modelo,
        private string $urlBase = 'https://generativelanguage.googleapis.com/v1beta',
        private int $timeoutSegundos = 20,
    ) {}

    /**
     * Envía una imagen + instrucción y devuelve el texto JSON de la respuesta.
     *
     * @throws ErrorVisionIA
     */
    public function generarContenido(string $instruccion, string $imagenBase64, string $mimeType, array $esquema): string
    {
        if ($this->apiKey === '') {
            throw new ErrorVisionIA('No se configuró GEMINI_API_KEY en el servidor.');
        }

        try {
            $respuesta = Http::timeout($this->timeoutSegundos)
                ->withHeaders(['x-goog-api-key' => $this->apiKey])
                ->post("{$this->urlBase}/models/{$this->modelo}:generateContent", [
                    'contents' => [[
                        'role' => 'user',
                        'parts' => [
                            ['inline_data' => ['mime_type' => $mimeType, 'data' => $imagenBase64]],
                            ['text' => $instruccion],
                        ],
                    ]],
                    'generationConfig' => [
                        'temperature' => 0.2,
                        'responseMimeType' => 'application/json',
                        'responseSchema' => $esquema,
                    ],
                ]);
        } catch (ConnectionException $e) {
            throw new ErrorVisionIA('No se pudo conectar con el servicio de IA: '.$e->getMessage());
        }

        if ($respuesta->failed()) {
            $detalle = $respuesta->json('error.message') ?? $respuesta->body();
            throw new ErrorVisionIA("El servicio de IA respondió con error {$respuesta->status()}: {$detalle}");
        }

        $texto = $respuesta->json('candidates.0.content.parts.0.text');
        if (! is_string($texto) || $texto === '') {
            throw new ErrorVisionIA('El servicio de IA no devolvió contenido.');
        }

        return $texto;
    }
}
