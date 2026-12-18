import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutri_campus/core/api_client.dart';
import 'package:nutri_campus/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _usuario() => {
  'id': 4,
  'nombre_completo': 'Ana Quispe',
  'correo': 'ana@est.unap.edu.pe',
  'rol': 'Estudiante',
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('recuperar contraseña: código y luego inicia sesión', () async {
    final cuerpos = <String, Map<String, dynamic>>{};
    final api = ApiClient(
      cliente: MockClient((req) async {
        final ruta = req.url.path.split('/').last;
        cuerpos[ruta] = jsonDecode(req.body) as Map<String, dynamic>;
        if (ruta == 'reset-password') {
          return http.Response(
            jsonEncode({'estado': 'OK', 'token': '9|t', 'usuario': _usuario()}),
            200,
          );
        }
        return http.Response(jsonEncode({'estado': 'OK'}), 200);
      }),
    );
    final auth = AuthProvider(api);

    expect(await auth.olvideContrasena(' Ana@est.unap.edu.pe '), isTrue);
    expect(cuerpos['forgot-password']!['correo'], 'ana@est.unap.edu.pe');

    final ok = await auth.restablecerContrasena(
      correo: 'ana@est.unap.edu.pe',
      codigo: '123456',
      password: 'NuevaClave2026',
    );
    expect(ok, isTrue);
    expect(auth.estado, EstadoSesion.autenticado);
    expect(auth.usuario!.nombres, 'Ana');
  });

  test('registro de Encargado envía el código', () async {
    late Map<String, dynamic> enviado;
    final api = ApiClient(
      cliente: MockClient((req) async {
        enviado = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'estado': 'OK', 'verificacion_pendiente': true}),
          201,
        );
      }),
    );
    final auth = AuthProvider(api);
    await auth.registrar(
      nombres: 'Luis',
      apellidos: 'Mamani',
      correo: 'lmamani@unap.edu.pe',
      rol: 'Encargado',
      password: 'Secreta2026',
      codigoEncargado: 'UNAP-ADMIN-2026',
    );
    expect(enviado['codigo_encargado'], 'UNAP-ADMIN-2026');
    expect(auth.correoPorVerificar, 'lmamani@unap.edu.pe');
  });

  test('eliminar cuenta cierra la sesión; contraseña mala muestra error', () async {
    final api = ApiClient(
      cliente: MockClient((req) async {
        final cuerpo = jsonDecode(req.body) as Map<String, dynamic>;
        if (cuerpo['password'] != 'Secreta2026') {
          return http.Response(
            jsonEncode({
              'estado': 'ERROR',
              'mensaje': 'La contraseña no es correcta.',
            }),
            422,
          );
        }
        return http.Response(jsonEncode({'estado': 'OK'}), 200);
      }),
    );
    await api.guardarToken('1|abc');
    final auth = AuthProvider(api)..estado = EstadoSesion.autenticado;

    expect(await auth.eliminarCuenta('mala'), isFalse);
    expect(auth.error, contains('no es correcta'));
    expect(auth.estado, EstadoSesion.autenticado);

    expect(await auth.eliminarCuenta('Secreta2026'), isTrue);
    expect(auth.estado, EstadoSesion.sinSesion);
    expect(api.tieneToken, isFalse);
  });
}
