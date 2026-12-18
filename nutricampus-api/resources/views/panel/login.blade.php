@extends('panel.layout')
@section('titulo', 'Iniciar sesión')
@section('contenido')
<div class="tarjeta" style="max-width:420px;margin:40px auto">
    <h2 style="margin-top:0">Iniciar sesión</h2>
    <p class="muted">Usa la misma cuenta de Encargado que en la app móvil.</p>
    <form method="POST" action="{{ route('panel.login.enviar') }}">
        @csrf
        <label for="correo">Correo institucional</label>
        <input id="correo" name="correo" type="email" value="{{ old('correo') }}" required autofocus>
        <label for="password">Contraseña</label>
        <input id="password" name="password" type="password" required>
        <div style="margin-top:18px"><button class="boton" type="submit" style="width:100%;justify-content:center">Entrar</button></div>
    </form>
</div>
@endsection
