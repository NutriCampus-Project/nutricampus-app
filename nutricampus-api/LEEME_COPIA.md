# Copia de nutricampus-api con los cambios de cuenta

Esta carpeta es una copia del repositorio `NutriCampus-Project/nutricampus-api`
(rama `main` al 18/12/2026, incluye el interruptor de GPS de Jordan) con estos cambios agregados:

- Recuperar contraseña con código (`POST /api/forgot-password`, `POST /api/reset-password`).
- Editar perfil, cambiar contraseña y eliminar cuenta (`PUT /api/me`, `PUT /api/me/password`, `DELETE /api/me`).
- Foto del plato en el historial (`imagen_url`) y `resumen_hoy`.
- Correos con códigos enviados después de responder.
- `/api/health` indica si Gemini y Groq están configurados.

Detalle en `docs/API_CONTRACT.md` (secciones 5.7 a 5.9).

## Pasarla al repositorio de la API

Desde una copia de `nutricampus-api`:

```
cp -r ../nutricampus-app/nutricampus-api/* .
git add -A && git commit -m "feat(cuenta): recuperar contraseña, perfil, eliminar cuenta y fotos"
git push
```

## Actualizar el servidor

```
git pull
composer install --no-dev
php artisan migrate --force
php artisan storage:link
php artisan config:clear
```
