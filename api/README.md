# NutriCampus API (Laravel)

API REST del sistema **NutriCampus**: Sistema de Información y Análisis Nutricional Inteligente para los Servicios de Alimentación de la Universidad Nacional del Altiplano (UNA Puno).

Proyecto del curso Ingeniería de Software 2026-II, Grupo 4: Mestas Huanca, Julissa Esther · Soncco Machaca, Jordan Oliber · Huamantuma Aviles, David · Laura Chura, Walter Raúl.

La app móvil (Flutter) está en [nutricampus-app](https://github.com/NutriCampus-Project/nutricampus-app).

## Tecnologías

| Elemento | Uso |
|---|---|
| PHP 8.3 + Laravel 13 | API REST con patrón MVC |
| Laravel Sanctum | Autenticación con token Bearer |
| MySQL / MariaDB | Base de datos relacional |
| Google Gemini (API de visión) | Identificación de alimentos y estimación nutricional |
| PHPUnit | Pruebas automáticas P01 a P18 |

## Instalación local (XAMPP / Laragon)

Requisitos: PHP 8.3 o superior, Composer y MySQL.

```bash
git clone https://github.com/NutriCampus-Project/nutricampus-api.git
cd nutricampus-api
composer install
cp .env.example .env          # en Windows: copy .env.example .env
php artisan key:generate
```

1. Crea la base de datos `nutricampus` en phpMyAdmin o con
   `CREATE DATABASE nutricampus CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`
2. Revisa en `.env` los datos `DB_*` (por defecto usuario `root` sin contraseña).
3. Configura la IA en `.env`:
   - **Google Gemini (recomendado):** crea una clave gratuita en <https://aistudio.google.com/apikey> y colócala en `GEMINI_API_KEY`. Deja `VISION_PROVEEDOR=gemini`.
   - **Modo demostración (sin internet):** `VISION_PROVEEDOR=demo`. Devuelve estimaciones de una tabla local de platos del comedor.
4. Crea las tablas y los datos de ejemplo, publica la carpeta de imágenes y levanta el servidor:

```bash
php artisan migrate --seed
php artisan storage:link
php artisan serve --host=0.0.0.0 --port=8000
```

La API queda en `http://localhost:8000/api`. Desde el emulador Android se usa `http://10.0.2.2:8000/api` y desde un celular en la misma red Wi-Fi `http://IP-DE-TU-PC:8000/api`.

### Usuarios de prueba (creados por el seeder)

| Rol | Correo | Contraseña |
|---|---|---|
| Encargado del comedor | encargado@unap.edu.pe | Comedor2026 |
| Estudiante | estudiante@unap.edu.pe | Estudiante2026 |

El seeder también publica el menú (desayuno y almuerzo) de los próximos 7 días y el polígono del campus.

## Endpoints

Todas las rutas, salvo registro, login y estado, requieren la cabecera `Authorization: Bearer <token>`.

| Método | Ruta | Descripción | Requisito |
|---|---|---|---|
| GET | `/api/estado` | Estado del servicio y proveedor de IA activo | — |
| POST | `/api/register` | Registro (nombres, apellidos, correo @est.unap.edu.pe o @unap.edu.pe, rol, password) | RF01 |
| POST | `/api/login` | Inicio de sesión, devuelve token y rol | RF02 |
| GET / POST | `/api/me`, `/api/logout` | Usuario actual / cerrar sesión | RF02 |
| GET | `/api/menus?fecha=AAAA-MM-DD` | Menú del día (por defecto hoy) | RF04 |
| POST | `/api/menus` | Registrar o actualizar el menú de una fecha y turno (solo Encargado) | RF03 |
| PUT / DELETE | `/api/menus/{id}` | Editar / eliminar menú (solo Encargado) | RF03 |
| GET | `/api/zona-campus` | Polígono del campus y margen (15 m) | RF05 |
| POST | `/api/zona-campus/validar` | Valida una coordenada | RF05, RF06 |
| POST | `/api/analisis` | Multipart: `imagen` (máx. 5 MB), `latitud`, `longitud`. Revalida el perímetro y analiza con IA | RF06 a RF09 |
| GET | `/api/historial` | Historial del usuario y resumen del día | RF10 |
| GET / DELETE | `/api/historial/{id}` | Detalle / eliminar análisis | RF10 |

Ejemplo de respuesta de `POST /api/analisis`:

```json
{
  "estado": "OK",
  "analisis": {
    "id": 1, "fecha": "2026-12-11T12:30:00-05:00",
    "calorias": 431, "proteinas": 30, "carbohidratos": 45,
    "proveedor_ia": "gemini", "tiempo_ms": 2300,
    "alimentos": [
      {"nombre": "Arroz blanco", "porcion": "150 g", "calorias": 195, "proteinas": 4, "carbohidratos": 42},
      {"nombre": "Trucha frita", "porcion": "120 g", "calorias": 236, "proteinas": 26, "carbohidratos": 3}
    ]
  }
}
```

## Arquitectura y patrones

```
app/
├── Http/Controllers/Api/   AuthController, MenuController, EscanerController,
│                           HistorialController, ZonaCampusController
├── Http/Middleware/        VerificarRol (rol:Encargado)
├── Models/                 Usuario, Rol, MenuDiario, Plato, AnalisisNutricional,
│                           AlimentoDetectado, ZonaCampus
├── Repositories/           UsuarioRepository, MenuRepository, AnalisisRepository   (patrón Repository)
└── Services/
    ├── ValidacionMenuService.php
    ├── Geo/                ValidadorZonaCampus (punto en polígono + margen), ZonaCampusService
    └── Vision/             ServicioVisionIA (interfaz)                            (patrón Adapter)
                            ProveedorVisionIA (adaptador Gemini) -> ClienteApiGemini (adaptado)
                            ProveedorVisionDemo (segundo adaptador, sin internet)
                            ResultadoVision
```

- **Adapter (RNF08):** `EscanerController` depende solo de `ServicioVisionIA`. El adaptador se elige en `AppServiceProvider` con `VISION_PROVEEDOR`. Cambiar de proveedor no toca la autenticación ni el menú (prueba P18).
- **Repository:** las consultas a MySQL se concentran en los repositorios; los controladores no escriben SQL.
- **Seguridad (RNF04):** contraseñas con bcrypt (cast `hashed`), tokens Sanctum, control de rol por middleware y revalidación del GPS en el servidor. En producción se publica detrás de HTTPS.

Tablas: `roles`, `usuarios`, `menus`, `platos`, `analisis_nutricionales`, `alimentos_detectados`, `zonas_campus` y `personal_access_tokens` (Sanctum).

## Pruebas

```bash
php artisan test
```

Usan SQLite en memoria y simulan la API de Gemini, así que no necesitan MySQL ni clave. Cubren P01 a P04, P06, P08 a P14 (parte del servidor) y P18.

## Despliegue en AWS (Ubuntu)

```bash
sudo apt install nginx mysql-server php8.3-fpm php8.3-mysql php8.3-mbstring php8.3-xml php8.3-curl php8.3-gd php8.3-zip unzip
# clonar, composer install --no-dev, configurar .env (APP_ENV=production, APP_DEBUG=false, APP_URL=https://...)
php artisan migrate --seed --force && php artisan storage:link && php artisan config:cache
sudo chown -R www-data:www-data storage bootstrap/cache
# Nginx con root en /public y certificado HTTPS con certbot
```

## Prototipos del Sprint 1

La carpeta `prototipos/sprint1` conserva el primer prototipo del registro de menú (PHP + PDO), que evolucionó al `MenuController` y `ValidacionMenuService` actuales.
