<?php

return [
    'required' => 'El campo :attribute es obligatorio.',
    'string' => 'El campo :attribute debe ser texto.',
    'email' => 'El campo :attribute debe ser un correo electrónico válido.',
    'max' => [
        'string' => 'El campo :attribute no puede superar :max caracteres.',
        'file' => 'El archivo :attribute no puede superar :max KB.',
        'numeric' => 'El campo :attribute no puede ser mayor que :max.',
    ],
    'min' => [
        'string' => 'El campo :attribute debe tener al menos :min caracteres.',
        'numeric' => 'El campo :attribute debe ser al menos :min.',
    ],
    'numeric' => 'El campo :attribute debe ser numérico.',
    'between' => ['numeric' => 'El campo :attribute debe estar entre :min y :max.'],
    'in' => 'El valor de :attribute no es válido.',
    'ends_with' => 'El campo :attribute debe terminar en: :values.',
    'image' => 'El archivo :attribute debe ser una imagen.',
    'file' => 'El campo :attribute debe ser un archivo.',
    'uploaded' => 'No se pudo subir :attribute (revise el tamaño máximo).',
    'mimes' => 'El archivo :attribute debe ser de tipo: :values.',
    'date_format' => 'El campo :attribute debe tener el formato :format.',
    'after_or_equal' => 'El campo :attribute debe ser una fecha posterior o igual a :date.',
    'attributes' => [
        'nombres' => 'nombres',
        'apellidos' => 'apellidos',
        'correo' => 'correo',
        'password' => 'contraseña',
        'rol' => 'rol',
        'imagen' => 'imagen',
        'latitud' => 'latitud',
        'longitud' => 'longitud',
        'fecha' => 'fecha',
        'desde' => 'desde',
        'hasta' => 'hasta',
    ],
];
