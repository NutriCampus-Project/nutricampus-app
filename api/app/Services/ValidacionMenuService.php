<?php

namespace App\Services;

use App\Models\MenuDiario;
use DateTime;

/**
 * Reglas de negocio para publicar el menú diario (RF03).
 * Evolución del ValidacionMenuService original del Sprint 1:
 * ahora valida un menú completo con uno o más platos.
 */
class ValidacionMenuService
{
    public const MAX_NOMBRE_PLATO = 100;

    public const MAX_PLATOS = 10;

    /**
     * @param  array<int, array{nombre?: string, ingredientes?: string}>  $platos
     * @return string|null mensaje de error o null si es válido
     */
    public function validar(string $fecha, string $turno, array $platos): ?string
    {
        $fechaValida = DateTime::createFromFormat('Y-m-d', $fecha);
        if (! $fechaValida || $fechaValida->format('Y-m-d') !== $fecha) {
            return 'Fecha no válida. Use el formato AAAA-MM-DD.';
        }
        if (! in_array($turno, MenuDiario::TURNOS, true)) {
            return 'Turno no válido. Seleccione Desayuno, Almuerzo o Cena.';
        }
        if (count($platos) === 0) {
            return 'El menú debe tener al menos un plato.';
        }
        if (count($platos) > self::MAX_PLATOS) {
            return 'El menú no puede tener más de '.self::MAX_PLATOS.' platos.';
        }
        foreach ($platos as $plato) {
            $nombre = trim((string) ($plato['nombre'] ?? ''));
            $ingredientes = trim((string) ($plato['ingredientes'] ?? ''));
            if ($nombre === '' || $ingredientes === '') {
                return 'El nombre del plato y los ingredientes son obligatorios.';
            }
            if (mb_strlen($nombre) > self::MAX_NOMBRE_PLATO) {
                return 'El nombre del plato no puede superar los '.self::MAX_NOMBRE_PLATO.' caracteres.';
            }
        }

        return null;
    }
}
