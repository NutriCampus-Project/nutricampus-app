<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('analisis_nutricionales', function (Blueprint $table) {
            $table->id();
            $table->foreignId('usuario_id')->constrained('usuarios')->cascadeOnDelete();
            $table->string('imagen');
            $table->decimal('latitud', 10, 7);
            $table->decimal('longitud', 10, 7);
            $table->decimal('calorias', 8, 2);
            $table->decimal('proteinas', 8, 2);
            $table->decimal('carbohidratos', 8, 2);
            $table->string('proveedor_ia', 40);
            $table->unsignedInteger('tiempo_ms')->nullable();
            $table->timestamps();
        });

        Schema::create('alimentos_detectados', function (Blueprint $table) {
            $table->id();
            $table->foreignId('analisis_id')->constrained('analisis_nutricionales')->cascadeOnDelete();
            $table->string('nombre', 100);
            $table->string('porcion', 60);
            $table->decimal('calorias', 8, 2);
            $table->decimal('proteinas', 8, 2);
            $table->decimal('carbohidratos', 8, 2);
            $table->decimal('confianza', 4, 2)->nullable();
            $table->timestamps();
        });

        Schema::create('zonas_campus', function (Blueprint $table) {
            $table->id();
            $table->string('nombre', 100);
            $table->json('poligono'); // [[lat,lng], ...]
            $table->decimal('margen_metros', 6, 2)->default(15);
            $table->boolean('activa')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('zonas_campus');
        Schema::dropIfExists('alimentos_detectados');
        Schema::dropIfExists('analisis_nutricionales');
    }
};
