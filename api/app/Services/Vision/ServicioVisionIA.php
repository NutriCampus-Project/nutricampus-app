<?php

namespace App\Services\Vision;

/**
 * Interfaz objetivo del patrón Adapter (RNF08).
 * El EscanerController depende solo de esta interfaz; cambiar de proveedor
 * de IA consiste en registrar otro adaptador en AppServiceProvider.
 */
interface ServicioVisionIA
{
    /**
     * Analiza la fotografía de un plato y devuelve los alimentos detectados
     * con su porción y valores nutricionales estimados.
     *
     * @throws ErrorVisionIA
     */
    public function analizarImagen(string $contenidoBinario, string $mimeType): ResultadoVision;

    /** Nombre corto del proveedor, se guarda en el historial. */
    public function nombre(): string;
}
