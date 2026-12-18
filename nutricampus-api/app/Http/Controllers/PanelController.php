<?php

namespace App\Http\Controllers;

use App\Models\Menu;
use App\Models\User;
use App\Repositories\MenuRepository;
use App\Services\Menu\ValidacionMenuService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\View\View;

/**
 * Panel web del Encargado del comedor: publicar, editar y eliminar el menú diario desde el navegador
 * (mismas reglas que POST/PUT/DELETE /api/menus).
 */
class PanelController extends Controller
{
    public function __construct(
        private readonly MenuRepository $menus,
        private readonly ValidacionMenuService $validador,
    ) {}

    public function formularioLogin(): View|RedirectResponse
    {
        if ($this->esEncargado(Auth::user())) {
            return redirect()->route('panel.inicio');
        }

        return view('panel.login');
    }

    public function login(Request $request): RedirectResponse
    {
        $correo = strtolower(trim((string) $request->input('correo', '')));
        $clave = 'panel_login:'.sha1($correo.'|'.$request->ip());

        if (RateLimiter::tooManyAttempts($clave, 5)) {
            return back()->withInput(['correo' => $correo])
                ->withErrors(['correo' => 'Demasiados intentos. Espera unos minutos e inténtalo otra vez.']);
        }

        if (! Auth::attempt(['email' => $correo, 'password' => (string) $request->input('password', '')])) {
            RateLimiter::hit($clave, 900);

            return back()->withInput(['correo' => $correo])
                ->withErrors(['correo' => 'Correo o contraseña incorrectos.']);
        }

        /** @var User $usuario */
        $usuario = Auth::user();
        if (! $this->esEncargado($usuario)) {
            Auth::logout();

            return back()->withInput(['correo' => $correo])
                ->withErrors(['correo' => 'El panel web es solo para el Encargado del comedor con el correo verificado.']);
        }

        RateLimiter::clear($clave);
        $request->session()->regenerate();

        return redirect()->intended(route('panel.inicio'));
    }

    public function logout(Request $request): RedirectResponse
    {
        Auth::logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('panel.login');
    }

    public function inicio(Request $request): View
    {
        $base = $this->fechaValida($request->query('semana')) ?? now()->toDateString();
        $lunes = Carbon::parse($base)->startOfWeek(Carbon::MONDAY);
        $dias = collect(range(0, 6))->map(fn (int $i): string => $lunes->copy()->addDays($i)->toDateString());

        $menus = Menu::with('platos')
            ->whereIn('turno', ValidacionMenuService::TURNOS_VALIDOS)
            ->whereBetween('fecha', [$dias->first(), $dias->last()])
            ->get()
            ->groupBy(fn (Menu $m): string => $m->fecha->format('Y-m-d'));

        return view('panel.inicio', [
            'dias' => $dias,
            'menus' => $menus,
            'turnos' => ValidacionMenuService::TURNOS_VALIDOS,
            'anterior' => $lunes->copy()->subWeek()->toDateString(),
            'siguiente' => $lunes->copy()->addWeek()->toDateString(),
            'hoy' => now()->toDateString(),
        ]);
    }

    public function crear(Request $request): View
    {
        return view('panel.formulario', [
            'menu' => null,
            'fecha' => $this->fechaValida($request->query('fecha')) ?? now()->toDateString(),
            'turno' => in_array($request->query('turno'), ValidacionMenuService::TURNOS_VALIDOS, true)
                ? $request->query('turno') : 'Almuerzo',
            'platos' => [['nombre' => '', 'descripcion' => '', 'ingredientes' => '']],
            'turnos' => ValidacionMenuService::TURNOS_VALIDOS,
        ]);
    }

    public function guardar(Request $request): RedirectResponse
    {
        $validado = $this->validador->validarPayload($this->payload($request));
        if ($validado['error'] !== null) {
            return back()->withInput()->withErrors(['menu' => $validado['error']]);
        }

        $existente = $this->menus->buscarPorFechaYTurno($validado['fecha'], $validado['turno']);
        if ($existente !== null) {
            return back()->withInput()->withErrors([
                'menu' => 'Ya existe un menú para esa fecha y turno. Edítalo desde la semana.',
            ]);
        }

        $this->menus->crearConPlatos([
            'fecha' => $validado['fecha'],
            'turno' => $validado['turno'],
            'user_id' => Auth::id(),
        ], $validado['platos']);

        return redirect()->route('panel.inicio', ['semana' => $validado['fecha']])
            ->with('ok', 'Menú publicado correctamente.');
    }

    public function editar(int $id): View
    {
        $menu = Menu::with('platos')->findOrFail($id);

        return view('panel.formulario', [
            'menu' => $menu,
            'fecha' => $menu->fecha->format('Y-m-d'),
            'turno' => $menu->turno,
            'platos' => $menu->platos->map(fn ($p): array => [
                'nombre' => $p->nombre,
                'descripcion' => $p->descripcion ?? '',
                'ingredientes' => $p->ingredientes,
            ])->all(),
            'turnos' => ValidacionMenuService::TURNOS_VALIDOS,
        ]);
    }

    public function actualizar(Request $request, int $id): RedirectResponse
    {
        $menu = Menu::findOrFail($id);
        $validado = $this->validador->validarPayload($this->payload($request));
        if ($validado['error'] !== null) {
            return back()->withInput()->withErrors(['menu' => $validado['error']]);
        }

        if ($this->menus->buscarPorFechaYTurno($validado['fecha'], $validado['turno'], $menu->id) !== null) {
            return back()->withInput()->withErrors(['menu' => 'Ya existe otro menú para esa fecha y turno.']);
        }

        $this->menus->actualizarConPlatos($menu, [
            'fecha' => $validado['fecha'],
            'turno' => $validado['turno'],
            'user_id' => Auth::id(),
        ], $validado['platos']);

        return redirect()->route('panel.inicio', ['semana' => $validado['fecha']])
            ->with('ok', 'Menú actualizado.');
    }

    public function eliminar(int $id): RedirectResponse
    {
        $menu = Menu::findOrFail($id);
        $fecha = $menu->fecha->format('Y-m-d');
        $this->menus->eliminar($menu);

        return redirect()->route('panel.inicio', ['semana' => $fecha])->with('ok', 'Menú eliminado.');
    }

    /**
     * @return array<string, mixed>
     */
    private function payload(Request $request): array
    {
        $platos = collect((array) $request->input('platos', []))
            ->filter(fn ($p): bool => is_array($p) && trim(implode('', array_map('strval', $p))) !== '')
            ->values()
            ->all();

        return [
            'fecha' => (string) $request->input('fecha', ''),
            'turno' => (string) $request->input('turno', ''),
            'platos' => $platos,
        ];
    }

    private function esEncargado(?User $usuario): bool
    {
        return $usuario !== null && $usuario->rol === 'Encargado' && $usuario->email_verified_at !== null;
    }

    private function fechaValida(mixed $valor): ?string
    {
        if (! is_string($valor) || ! preg_match('/^\d{4}-\d{2}-\d{2}$/', $valor)) {
            return null;
        }

        try {
            return Carbon::createFromFormat('Y-m-d', $valor)->toDateString();
        } catch (\Throwable) {
            return null;
        }
    }
}
