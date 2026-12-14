<?php

namespace Tests\Feature;

use App\Services\Vision\ProveedorVisionDemo;
use App\Services\Vision\ServicioVisionIA;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;

class EscanerTest extends NutriCampusTestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('public');
        config([
            'nutricampus.proveedor_ia' => 'gemini',
            'nutricampus.gemini.api_key' => 'clave-de-prueba',
            'nutricampus.gemini.modelo' => 'gemini-3.8-flash',
        ]);
    }

    private function respuestaGemini(array $json): array
    {
        return ['candidates' => [['content' => ['parts' => [['text' => json_encode($json)]]]]]];
    }

    private function fakeGeminiPlato(): void
    {
        Http::fake([
            'generativelanguage.googleapis.com/*' => Http::response($this->respuestaGemini([
                'es_comida' => true,
                'alimentos' => [
                    ['nombre' => 'Arroz blanco', 'porcion' => '150 g', 'calorias' => 195, 'proteinas' => 4, 'carbohidratos' => 42, 'confianza' => 0.9],
                    ['nombre' => 'Trucha frita', 'porcion' => '120 g', 'calorias' => 236, 'proteinas' => 26, 'carbohidratos' => 3, 'confianza' => 0.85],
                ],
            ])),
        ]);
    }

    private function foto(int $kb = 200): UploadedFile
    {
        return UploadedFile::fake()->image('plato.jpg', 800, 600)->size($kb);
    }

    /** P05/P07/P08/P09 — dentro del campus: se analiza y devuelve kcal, proteínas y carbohidratos */
    public function test_p05_p07_p08_p09_analisis_dentro_del_campus(): void
    {
        $this->fakeGeminiPlato();
        $h = $this->token($this->crearUsuario());

        $r = $this->withHeaders($h)->post('/api/analisis', [
            'imagen' => $this->foto(),
            'latitud' => self::DENTRO[0],
            'longitud' => self::DENTRO[1],
        ])->assertCreated()
            ->assertJsonPath('estado', 'OK')
            ->assertJsonCount(2, 'analisis.alimentos')
            ->assertJsonPath('analisis.alimentos.0.nombre', 'Arroz blanco')
            ->assertJsonPath('analisis.calorias', 431)
            ->assertJsonPath('analisis.proteinas', 30)
            ->assertJsonPath('analisis.carbohidratos', 45)
            ->assertJsonPath('analisis.proveedor_ia', 'gemini');

        Http::assertSent(fn ($req) => str_contains($req->url(), 'models/gemini-3.8-flash:generateContent')
            && $req->hasHeader('x-goog-api-key', 'clave-de-prueba')
            && isset($req['contents'][0]['parts'][0]['inline_data']['data']));

        Storage::disk('public')->assertExists(\App\Models\AnalisisNutricional::first()->imagen);
        $this->assertIsInt($r->json('analisis.tiempo_ms'));
    }

    /** P06 — RF06: fuera del perímetro el servidor rechaza el análisis y no llama a la IA */
    public function test_p06_fuera_del_campus_se_rechaza(): void
    {
        Http::fake();
        $h = $this->token($this->crearUsuario());

        $this->withHeaders($h)->post('/api/analisis', [
            'imagen' => $this->foto(),
            'latitud' => self::FUERA[0],
            'longitud' => self::FUERA[1],
        ])->assertForbidden()->assertJsonPath('estado', 'FUERA_DEL_CAMPUS');

        Http::assertNothingSent();
        $this->assertDatabaseCount('analisis_nutricionales', 0);
    }

    /** P12 — RNF02: imágenes de hasta 5 MB se aceptan; mayores se rechazan */
    public function test_p12_limite_de_5_mb(): void
    {
        $this->fakeGeminiPlato();
        $h = $this->token($this->crearUsuario());

        $inicio = microtime(true);
        $this->withHeaders($h)->post('/api/analisis', [
            'imagen' => $this->foto(5000), 'latitud' => self::DENTRO[0], 'longitud' => self::DENTRO[1],
        ])->assertCreated();
        $this->assertLessThan(8.0, microtime(true) - $inicio);

        $this->withHeaders($h)->post('/api/analisis', [
            'imagen' => $this->foto(6000), 'latitud' => self::DENTRO[0], 'longitud' => self::DENTRO[1],
        ])->assertStatus(422)->assertJsonValidationErrors('imagen');
    }

    public function test_imagen_sin_comida_y_error_de_ia(): void
    {
        $h = $this->token($this->crearUsuario());
        $datos = fn () => ['imagen' => $this->foto(), 'latitud' => self::DENTRO[0], 'longitud' => self::DENTRO[1]];

        Http::fakeSequence()
            ->push($this->respuestaGemini(['es_comida' => false, 'alimentos' => []]))
            ->push(['error' => ['message' => 'quota']], 429);
        $this->withHeaders($h)->post('/api/analisis', $datos())->assertStatus(422)->assertJsonPath('estado', 'SIN_ALIMENTOS');

        $this->withHeaders($h)->post('/api/analisis', $datos())->assertStatus(502)->assertJsonPath('estado', 'ERROR_IA');

        $this->assertDatabaseCount('analisis_nutricionales', 0);
    }

    /** P10 — RF10: el análisis queda en el historial con fecha y valores */
    public function test_p10_historial(): void
    {
        $this->fakeGeminiPlato();
        $u = $this->crearUsuario();
        $h = $this->token($u);
        $id = $this->withHeaders($h)->post('/api/analisis', [
            'imagen' => $this->foto(), 'latitud' => self::DENTRO[0], 'longitud' => self::DENTRO[1],
        ])->json('analisis.id');

        $this->withHeaders($h)->getJson('/api/historial')
            ->assertOk()
            ->assertJsonPath('total', 1)
            ->assertJsonPath('analisis.0.id', $id)
            ->assertJsonPath('analisis.0.calorias', 431)
            ->assertJsonPath('resumen_hoy.cantidad', 1)
            ->assertJsonStructure(['analisis' => [['fecha', 'imagen_url', 'alimentos']]]);

        // Otro usuario no ve ni borra el análisis ajeno.
        $otro = $this->token($this->crearUsuario(correo: 'otro@unap.edu.pe'));
        $this->withHeaders($otro)->getJson("/api/historial/{$id}")->assertNotFound();
        $this->withHeaders($otro)->getJson('/api/historial')->assertJsonPath('total', 0);

        $this->app['auth']->forgetGuards();
        $this->withHeaders($h)->deleteJson("/api/historial/{$id}")->assertOk();
        $this->assertDatabaseCount('analisis_nutricionales', 0);
    }

    /** P18 — RNF08: se cambia el adaptador de IA y autenticación + menú siguen funcionando */
    public function test_p18_reemplazo_del_proveedor_de_ia(): void
    {
        config(['nutricampus.proveedor_ia' => 'demo']);
        $this->assertInstanceOf(ProveedorVisionDemo::class, app(ServicioVisionIA::class));
        Http::fake();

        // P02 se repite con el otro proveedor
        $this->crearUsuario();
        $token = $this->postJson('/api/login', ['correo' => 'alumno@unap.edu.pe', 'password' => 'Secreta2026'])
            ->assertOk()->json('token');
        // P04 se repite con el otro proveedor
        $this->withToken($token)->getJson('/api/menus')->assertOk();

        $this->withToken($token)->post('/api/analisis', [
            'imagen' => $this->foto(), 'latitud' => self::DENTRO[0], 'longitud' => self::DENTRO[1],
        ], ['Accept' => 'application/json'])->assertCreated()->assertJsonPath('analisis.proveedor_ia', 'demo');

        Http::assertNothingSent();
    }
}
