@extends('panel.layout')
@section('titulo', 'Menús de la semana')
@section('contenido')
@php
    \Illuminate\Support\Carbon::setLocale('es');
@endphp
<div style="display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap;margin-bottom:16px">
    <h2 style="margin:0">Menús de la semana</h2>
    <div style="display:flex;gap:8px;flex-wrap:wrap">
        <a class="boton sec chico" href="{{ route('panel.inicio', ['semana' => $anterior]) }}">← Semana anterior</a>
        <a class="boton sec chico" href="{{ route('panel.inicio') }}">Hoy</a>
        <a class="boton sec chico" href="{{ route('panel.inicio', ['semana' => $siguiente]) }}">Semana siguiente →</a>
        <a class="boton chico" href="{{ route('panel.menus.crear') }}">+ Publicar menú</a>
    </div>
</div>
<div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:14px">
@foreach ($dias as $dia)
    @php $fechaC = \Illuminate\Support\Carbon::parse($dia); @endphp
    <div class="tarjeta" @if($dia === $hoy) style="border-color:#22C55E;box-shadow:0 0 0 2px #BBF7D0" @endif>
        <strong style="text-transform:capitalize">{{ $fechaC->translatedFormat('l j \d\e F') }}</strong>
        @if($dia === $hoy) <span class="muted">· hoy</span> @endif
        @foreach ($turnos as $turno)
            @php $menu = ($menus[$dia] ?? collect())->firstWhere('turno', $turno); @endphp
            <div style="margin-top:12px;padding-top:10px;border-top:1px dashed #E5E7EB">
                <div style="font-weight:700;color:{{ $turno === 'Desayuno' ? 'var(--naranja)' : 'var(--verde)' }}">{{ $turno }}</div>
                @if ($menu)
                    <ul style="margin:6px 0 8px;padding-left:18px">
                        @foreach ($menu->platos as $plato)
                            <li>{{ $plato->nombre }} <span class="muted">· {{ $plato->ingredientes }}</span></li>
                        @endforeach
                    </ul>
                    <div style="display:flex;gap:6px">
                        <a class="boton sec chico" href="{{ route('panel.menus.editar', $menu->id) }}">Editar</a>
                        <form method="POST" action="{{ route('panel.menus.eliminar', $menu->id) }}" onsubmit="return confirm('¿Eliminar el {{ strtolower($turno) }} de este día?')">
                            @csrf @method('DELETE')
                            <button class="boton peligro chico" type="submit">Eliminar</button>
                        </form>
                    </div>
                @else
                    <p class="muted" style="margin:6px 0">Sin publicar</p>
                    <a class="boton sec chico" href="{{ route('panel.menus.crear', ['fecha' => $dia, 'turno' => $turno]) }}">+ Publicar</a>
                @endif
            </div>
        @endforeach
    </div>
@endforeach
</div>
@endsection
