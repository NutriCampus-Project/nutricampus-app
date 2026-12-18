# NutriCampus · App móvil (Flutter)

Aplicación Android del sistema **NutriCampus** de la Universidad Nacional del Altiplano (UNA Puno): consulta del menú diario del comedor universitario y escáner nutricional con inteligencia artificial, habilitado solo dentro del campus mediante GPS.

Proyecto del curso Ingeniería de Software 2026-II, Grupo 4: Mestas Huanca, Julissa Esther · Soncco Machaca, Jordan Oliber · Huamantuma Aviles, David · Laura Chura, Walter Raúl.

El backend (Laravel + MySQL) está en [nutricampus-api](https://github.com/NutriCampus-Project/nutricampus-api).

## Funcionalidades

| Pantalla | Funcionalidad | Requisito |
|---|---|---|
| Registro | Nombres, apellidos, correo institucional (@est.unap.edu.pe o @unap.edu.pe), modo (Estudiante o Encargado) y contraseña | RF01 |
| Inicio de sesión | Correo y contraseña, token guardado en el dispositivo | RF02 |
| Gestión del menú (Encargado) | Registrar, editar y eliminar desayuno o almuerzo con sus platos | RF03 |
| Menú del día (principal) | Menú vigente, navegación por fechas, botón "Escanear alimento" | RF04, RNF05 |
| Aviso de ubicación | Mensaje cuando el GPS está fuera del campus, desactivado o sin permiso | RF05, RF06 |
| Cámara / galería | Tomar o elegir la foto del plato (solo con ubicación validada) | RF07 |
| Reporte nutricional | Alimentos detectados con kcal, proteínas y carbohidratos | RF08, RF09 |
| Historial y perfil | Análisis anteriores, resumen del día, detalle y eliminación | RF10 |
| Meta y agua | Meta calórica y vasos de agua guardados en el teléfono y en el servidor | RF17, RF18 |
| Recordatorio del menú | Notificación diaria con el desayuno y el almuerzo (Configuración) | — |
| Rendimiento | Tiempos de la API frente a los objetivos y disponibilidad (Configuración) | RNF01, RNF02, RNF07 |
| Panel web del Encargado | Publicar, editar y eliminar menús desde el navegador en `/panel` de la API | RF03 |

Flujo del escáner: 1 toque en **Escanear alimento** → validación GPS (polígono del campus con margen de 15 m) → 1 toque en **Tomar foto** o **Elegir de la galería** → 1 toque para capturar → reporte. Son 3 toques como máximo (RNF05).

## Estructura

```
nutri_campus/lib/
├── main.dart                    MultiProvider + navegación según la sesión
├── core/                        ApiClient (HTTP + token Bearer), AppConfig (URL de la API)
├── models/                      Usuario, MenuDiario/Plato, AnalisisNutricional/AlimentoDetectado
├── providers/                   AuthProvider, MenuProvider, EscanerProvider (patrón Observer con ChangeNotifier)
├── geolocalizacion/             ZonaCampus (punto en polígono, distancia al borde), GeolocalizacionService
├── escaner/                     escaner_gate (flujo RF05→RF09), CamaraEscanerPage, AvisoUbicacionPage
├── pantallas/                   login, registro, inicio, menú del día, gestión del menú,
│                                reporte nutricional, historial, perfil, servidor
└── widgets/                     componentes comunes
```

## Cómo ejecutar

Requisitos: Flutter 3.41 o superior (Dart 3.11), Android Studio con un emulador o un celular Android 8.0+.

1. Levanta la API (ver el README de nutricampus-api): `php artisan serve --host=0.0.0.0 --port=8000`.
2. En esta carpeta:

```bash
cd nutri_campus
flutter pub get
flutter run
```

Por defecto la app usa la API desplegada en AWS: `https://13-185-33-65.sslip.io/api`. Para usar una API local, toca el ícono de engranaje en la pantalla de inicio de sesión y escribe `http://IP-DE-TU-PC:8000/api` (la PC y el celular en la misma Wi-Fi), o compila con la URL fija:

```bash
flutter build apk --release --dart-define=API_URL=https://tu-servidor/api
```

El APK queda en `nutri_campus/build/app/outputs/flutter-apk/app-release.apk`. GitHub Actions también genera el APK en cada push (pestaña Actions → artefacto `NutriCampus-apk`).

### Probar el escáner fuera del campus

En modo debug se aceptan ubicaciones simuladas. En el emulador, abre *Extended controls → Location* y fija, por ejemplo, `-15.824007, -70.015913` (centro de la Ciudad Universitaria). En release la app rechaza ubicaciones simuladas.

Usuarios de prueba: `encargado@unap.edu.pe` / `Comedor2026` y `estudiante@unap.edu.pe` / `Estudiante2026`.

## Pruebas

```bash
cd nutri_campus
flutter test
```

Incluye las pruebas de geocerca (P05, P06, P13), del flujo de login y menú (P02, P04, RNF05) y del escáner e historial con la API simulada (P06, P08, P09, P10).

## Permisos

Android: `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `CAMERA`. Android 8.0 (API 26) como versión mínima (RNF06).
