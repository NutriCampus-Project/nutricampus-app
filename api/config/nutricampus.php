<?php

return [
    // Dominio obligatorio del correo de registro (vacío = cualquier correo).
    'dominio_correo' => env('NUTRICAMPUS_DOMINIO_CORREO', 'unap.edu.pe'),

    // Proveedor de IA: "gemini" (Google Gemini) o "demo" (tabla local, sin internet).
    'proveedor_ia' => env('VISION_PROVEEDOR', 'gemini'),

    'gemini' => [
        'api_key' => env('GEMINI_API_KEY', ''),
        'modelo' => env('GEMINI_MODEL', 'gemini-3.8-flash'),
        'url_base' => env('GEMINI_URL_BASE', 'https://generativelanguage.googleapis.com/v1beta'),
        'timeout' => (int) env('GEMINI_TIMEOUT', 20),
    ],
];
