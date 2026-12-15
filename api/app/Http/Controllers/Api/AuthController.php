<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Rol;
use App\Repositories\UsuarioRepository;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

/**
 * Registro e inicio de sesión (RF01, RF02, RNF04).
 */
class AuthController extends Controller
{
    public function __construct(private UsuarioRepository $usuarios) {}

    public function register(Request $request): JsonResponse
    {
        $dominio = mb_strtolower(trim((string) config('nutricampus.dominio_correo')));

        $datos = $request->validate([
            'nombres' => ['required', 'string', 'max:80'],
            'apellidos' => ['required', 'string', 'max:80'],
            'correo' => array_filter([
                'required', 'email', 'max:120',
                // Acepta el dominio y sus subdominios: unap.edu.pe cubre @est.unap.edu.pe.
                $dominio ? function (string $atributo, mixed $valor, \Closure $falla) use ($dominio) {
                    $dominioCorreo = mb_strtolower(substr(strrchr((string) $valor, '@') ?: '', 1));
                    if ($dominioCorreo !== $dominio && ! str_ends_with($dominioCorreo, '.'.$dominio)) {
                        $falla('Debe ingresar su correo institucional (por ejemplo, usuario@est.unap.edu.pe).');
                    }
                } : null,
            ]),
            'rol' => ['required', Rule::in([Rol::ESTUDIANTE, Rol::DOCENTE, Rol::ADMINISTRATIVO, Rol::ENCARGADO])],
            'password' => ['required', 'string', 'min:8', 'max:72'],
        ], [
            'password.min' => 'La contraseña debe tener mínimo 8 caracteres.',
            'rol.in' => 'Rol no válido en el sistema.',
        ]);

        if ($this->usuarios->existeCorreo($datos['correo'])) {
            return response()->json([
                'estado' => 'ERROR',
                'mensaje' => 'El correo ya está registrado.',
                'errors' => ['correo' => ['El correo ya está registrado.']],
            ], 422);
        }

        $usuario = $this->usuarios->crear($datos);
        $token = $usuario->createToken('app-movil')->plainTextToken;

        return response()->json([
            'estado' => 'OK',
            'mensaje' => 'Usuario registrado correctamente en NutriCampus.',
            'token' => $token,
            'usuario' => $usuario->aPublico(),
        ], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $datos = $request->validate([
            'correo' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $usuario = $this->usuarios->buscarPorCorreo($datos['correo']);

        if (! $usuario || ! $usuario->activo || ! Hash::check($datos['password'], $usuario->password)) {
            return response()->json([
                'estado' => 'ERROR',
                'mensaje' => 'Acceso denegado: correo o contraseña incorrectos.',
            ], 401);
        }

        $token = $usuario->createToken('app-movil')->plainTextToken;

        return response()->json([
            'estado' => 'OK',
            'mensaje' => 'Bienvenido(a), '.$usuario->nombres.'.',
            'token' => $token,
            'usuario' => $usuario->aPublico(),
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json(['estado' => 'OK', 'usuario' => $request->user()->load('rol')->aPublico()]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['estado' => 'OK', 'mensaje' => 'Sesión cerrada.']);
    }
}
