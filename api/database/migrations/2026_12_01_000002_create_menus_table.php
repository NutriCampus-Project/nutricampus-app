<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('menus', function (Blueprint $table) {
            $table->id();
            $table->date('fecha');
            $table->string('turno', 20); // Desayuno, Almuerzo, Cena
            $table->string('observacion', 255)->nullable();
            $table->foreignId('usuario_id')->constrained('usuarios'); // encargado que lo publicó
            $table->timestamps();
            $table->unique(['fecha', 'turno']);
        });

        Schema::create('platos', function (Blueprint $table) {
            $table->id();
            $table->foreignId('menu_id')->constrained('menus')->cascadeOnDelete();
            $table->string('nombre', 100);
            $table->string('descripcion', 255)->nullable();
            $table->text('ingredientes');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('platos');
        Schema::dropIfExists('menus');
    }
};
