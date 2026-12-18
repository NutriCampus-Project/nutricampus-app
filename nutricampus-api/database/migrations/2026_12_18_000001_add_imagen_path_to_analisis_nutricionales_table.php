<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('analisis_nutricionales', function (Blueprint $table) {
            $table->string('imagen_path', 255)->nullable()->after('archivo');
        });
    }

    public function down(): void
    {
        Schema::table('analisis_nutricionales', function (Blueprint $table) {
            $table->dropColumn('imagen_path');
        });
    }
};
