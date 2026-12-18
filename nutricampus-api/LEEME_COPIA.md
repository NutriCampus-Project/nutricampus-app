# Copia de nutricampus-api con los cambios nuevos

Esta carpeta es una copia del repositorio `NutriCampus-Project/nutricampus-api`
(rama `main` al 18/12/2026, ya sin el turno Cena) con estos cambios agregados:

- Registro solo con los modos Estudiante y Encargado (docentes y administrativos usan Estudiante).
- Meta calórica y agua guardadas en el servidor: `GET/PUT /api/me/preferencias`, `GET/PUT /api/agua`.
- Panel web del Encargado en `/panel` para publicar, editar y eliminar menús desde el navegador.
- Medición de tiempos: cabeceras `X-Response-Time-Ms` y `Server-Timing`, registro de solicitudes lentas
  y `/api/health` que comprueba la base de datos.
- Pruebas nuevas en `tests/Feature/NuevasFuncionesTest.php` (41 pruebas en total pasan).

Detalle en `docs/API_CONTRACT.md` (secciones 5.7 a 5.9).

## Pasarla al repositorio de la API

Desde una copia de `nutricampus-api`:

```
cp -r ../nutricampus-app/nutricampus-api/* .
rm LEEME_COPIA.md
git add -A && git commit -m "feat(api): panel web del Encargado, meta y agua en el servidor y medicion de tiempos"
git push
```

## Actualizar el servidor

```
git pull
composer install --no-dev
php artisan migrate --force
php artisan config:clear
php artisan view:clear
```

El panel queda en `https://<servidor>/panel` (sin `/api`).
