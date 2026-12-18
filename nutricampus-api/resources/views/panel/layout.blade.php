<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <title>@yield('titulo', 'Panel del Encargado') · NutriCampus</title>
    <style>
        :root { --verde:#16A34A; --verde-osc:#15803D; --fondo:#F4F7F5; --texto:#1F2937; --suave:#6B7280; --borde:#E5E7EB; --rojo:#DC2626; --naranja:#F97316; }
        * { box-sizing: border-box; }
        body { margin:0; font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; background: var(--fondo); color: var(--texto); }
        header { background: linear-gradient(135deg, #22C55E, #15803D); color:#fff; padding: 14px 24px; display:flex; align-items:center; justify-content:space-between; gap:12px; flex-wrap:wrap; }
        header h1 { font-size: 1.15rem; margin:0; }
        header small { opacity:.85; }
        main { max-width: 1100px; margin: 0 auto; padding: 24px 16px 48px; }
        .tarjeta { background:#fff; border:1px solid var(--borde); border-radius:16px; padding:18px; box-shadow: 0 1px 2px rgba(0,0,0,.04); }
        .boton { display:inline-flex; align-items:center; gap:6px; border:0; border-radius:10px; padding:9px 14px; font-weight:600; font-size:.92rem; cursor:pointer; text-decoration:none; background: var(--verde); color:#fff; }
        .boton:hover { background: var(--verde-osc); }
        .boton.sec { background:#fff; color: var(--texto); border:1px solid var(--borde); }
        .boton.peligro { background:#fff; color: var(--rojo); border:1px solid #FECACA; }
        .boton.chico { padding:6px 10px; font-size:.82rem; }
        label { display:block; font-weight:600; font-size:.88rem; margin: 12px 0 6px; }
        input, select, textarea { width:100%; padding:10px 12px; border:1px solid var(--borde); border-radius:10px; font: inherit; background:#fff; }
        textarea { min-height: 70px; resize: vertical; }
        .aviso { padding: 10px 14px; border-radius: 10px; margin-bottom: 16px; font-size: .92rem; }
        .aviso.ok { background:#DCFCE7; color:#166534; }
        .aviso.error { background:#FEE2E2; color:#991B1B; }
        .muted { color: var(--suave); font-size:.88rem; }
    </style>
</head>
<body>
<header>
    <div>
        <h1>NutriCampus · Panel del Encargado</h1>
        <small>Comedor universitario UNA Puno</small>
    </div>
    @auth
        <form method="POST" action="{{ route('panel.logout') }}">
            @csrf
            <span style="margin-right:10px">{{ auth()->user()->name }}</span>
            <button class="boton sec chico" type="submit">Cerrar sesión</button>
        </form>
    @endauth
</header>
<main>
    @if (session('ok'))
        <div class="aviso ok">{{ session('ok') }}</div>
    @endif
    @if ($errors->any())
        <div class="aviso error">{{ $errors->first() }}</div>
    @endif
    @yield('contenido')
</main>
</body>
</html>
