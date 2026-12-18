@extends('panel.layout')
@section('titulo', $menu ? 'Editar menú' : 'Publicar menú')
@section('contenido')
@php
    $platosForm = old('platos', $platos);
@endphp
<div class="tarjeta" style="max-width:720px;margin:0 auto">
    <h2 style="margin-top:0">{{ $menu ? 'Editar menú' : 'Publicar menú' }}</h2>
    <form method="POST" action="{{ $menu ? route('panel.menus.actualizar', $menu->id) : route('panel.menus.guardar') }}">
        @csrf
        @if ($menu) @method('PUT') @endif
        <div style="display:grid;grid-template-columns:1fr 1fr;gap:12px">
            <div>
                <label for="fecha">Fecha</label>
                <input id="fecha" type="date" name="fecha" value="{{ old('fecha', $fecha) }}" required>
            </div>
            <div>
                <label for="turno">Turno</label>
                <select id="turno" name="turno">
                    @foreach ($turnos as $t)
                        <option value="{{ $t }}" @selected(old('turno', $turno) === $t)>{{ $t }}</option>
                    @endforeach
                </select>
            </div>
        </div>
        <div id="platos">
            @foreach ($platosForm as $i => $p)
                <div class="plato" style="margin-top:16px;padding:12px;border:1px solid #E5E7EB;border-radius:12px">
                    <div style="display:flex;justify-content:space-between;align-items:center">
                        <strong>Plato <span class="num">{{ $loop->iteration }}</span></strong>
                        <button type="button" class="boton peligro chico quitar">Quitar</button>
                    </div>
                    <label>Nombre del plato</label>
                    <input name="platos[{{ $i }}][nombre]" maxlength="100" value="{{ $p['nombre'] ?? '' }}" required>
                    <label>Ingredientes</label>
                    <textarea name="platos[{{ $i }}][ingredientes]" required>{{ $p['ingredientes'] ?? '' }}</textarea>
                    <label>Descripción (opcional)</label>
                    <input name="platos[{{ $i }}][descripcion]" value="{{ $p['descripcion'] ?? '' }}">
                </div>
            @endforeach
        </div>
        <div style="display:flex;gap:8px;margin-top:16px;flex-wrap:wrap">
            <button type="button" class="boton sec" id="agregar">+ Agregar plato</button>
            <span style="flex:1"></span>
            <a class="boton sec" href="{{ route('panel.inicio', ['semana' => $fecha]) }}">Cancelar</a>
            <button class="boton" type="submit">{{ $menu ? 'Guardar cambios' : 'Publicar' }}</button>
        </div>
    </form>
</div>
<script>
(function () {
    const cont = document.getElementById('platos');
    let siguiente = cont.querySelectorAll('.plato').length;
    function renumerar() {
        cont.querySelectorAll('.plato').forEach((el, i) => { el.querySelector('.num').textContent = i + 1; });
    }
    cont.addEventListener('click', (e) => {
        if (!e.target.classList.contains('quitar')) return;
        if (cont.querySelectorAll('.plato').length <= 1) return;
        e.target.closest('.plato').remove();
        renumerar();
    });
    document.getElementById('agregar').addEventListener('click', () => {
        const base = cont.querySelector('.plato').cloneNode(true);
        base.querySelectorAll('input, textarea').forEach((campo) => {
            campo.name = campo.name.replace(/platos\[\d+\]/, 'platos[' + siguiente + ']');
            campo.value = '';
        });
        siguiente++;
        cont.appendChild(base);
        renumerar();
    });
})();
</script>
@endsection
