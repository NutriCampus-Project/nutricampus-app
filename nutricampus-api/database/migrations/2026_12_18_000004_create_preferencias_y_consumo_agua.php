<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Meta calórica del usuario (RF17) y consumo de agua por día (RF18) guardados en el servidor.
     */
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->unsignedSmallInteger('meta_kcal')->nullable()->after('rol');
            $table->unsignedTinyInteger('meta_vasos_agua')->default(8)->after('meta_kcal');
        });

        Schema::create('consumos_agua', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
            $table->date('fecha');
            $table->unsignedTinyInteger('vasos')->default(0);
            $table->timestamps();
            $table->unique(['user_id', 'fecha'], 'uq_consumo_agua_usuario_fecha');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('consumos_agua');

        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['meta_kcal', 'meta_vasos_agua']);
        });
    }
};
