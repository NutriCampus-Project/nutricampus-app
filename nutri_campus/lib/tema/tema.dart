import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Paleta y gradientes de la marca NutriCampus.
class NcColores {
  // Marca
  static const verde = Color(0xFF059669);
  static const verdeVivo = Color(0xFF10B981);
  static const verdeOscuro = Color(0xFF064E3B);
  static const verdeClaro = Color(0xFFE7F8F1);
  static const menta = Color(0xFFA7F3D0);

  // Neutros
  static const fondo = Color(0xFFF5F8F7);
  static const superficie = Colors.white;
  static const tinta = Color(0xFF0F1F1A);
  static const tintaSuave = Color(0xFF5B6B66);
  static const borde = Color(0xFFE3EAE7);

  // Macronutrientes
  static const calorias = Color(0xFFF97316);
  static const proteinas = Color(0xFF3B82F6);
  static const carbohidratos = Color(0xFF8B5CF6);
  static const otros = Color(0xFFF59E0B);

  // Estados
  static const error = Color(0xFFDC2626);
  static const aviso = Color(0xFFF59E0B);

  static const gradienteMarca = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10B981), Color(0xFF047857)],
  );

  static const gradienteProfundo = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF059669), Color(0xFF064E3B)],
  );

  static const gradienteCalorias = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFB923C), Color(0xFFEA580C)],
  );

  /// Gradiente por turno del comedor.
  static LinearGradient gradienteTurno(String turno) => switch (turno) {
    'Desayuno' => const LinearGradient(
      colors: [Color(0xFFFBBF24), Color(0xFFF97316)],
    ),
    'Almuerzo' => const LinearGradient(
      colors: [Color(0xFF34D399), Color(0xFF059669)],
    ),
    _ => const LinearGradient(colors: [Color(0xFF818CF8), Color(0xFF4F46E5)]),
  };

  static Color colorTurno(String turno) => switch (turno) {
    'Desayuno' => const Color(0xFFF97316),
    'Almuerzo' => verde,
    _ => const Color(0xFF4F46E5),
  };
}

/// Colores que cambian entre modo claro y oscuro.
@immutable
class NcPaleta extends ThemeExtension<NcPaleta> {
  final Color fondo;
  final Color superficie;
  final Color relleno;
  final Color tinta;
  final Color tintaSuave;
  final Color borde;
  final Color verdeSuave;
  final Color sombra;
  final bool oscuro;

  const NcPaleta({
    required this.fondo,
    required this.superficie,
    required this.relleno,
    required this.tinta,
    required this.tintaSuave,
    required this.borde,
    required this.verdeSuave,
    required this.sombra,
    required this.oscuro,
  });

  static const claro = NcPaleta(
    fondo: NcColores.fondo,
    superficie: Colors.white,
    relleno: Color(0xFFF1F5F3),
    tinta: NcColores.tinta,
    tintaSuave: NcColores.tintaSuave,
    borde: NcColores.borde,
    verdeSuave: NcColores.verdeClaro,
    sombra: Color(0x120F1F1A),
    oscuro: false,
  );

  static const noche = NcPaleta(
    fondo: Color(0xFF0B1411),
    superficie: Color(0xFF15211D),
    relleno: Color(0xFF1C2A25),
    tinta: Color(0xFFE8F1EE),
    tintaSuave: Color(0xFF94A8A1),
    borde: Color(0xFF26352F),
    verdeSuave: Color(0xFF12352A),
    sombra: Color(0x40000000),
    oscuro: true,
  );

  @override
  NcPaleta copyWith() => this;

  @override
  NcPaleta lerp(NcPaleta? other, double t) {
    if (other == null) return this;
    return NcPaleta(
      fondo: Color.lerp(fondo, other.fondo, t)!,
      superficie: Color.lerp(superficie, other.superficie, t)!,
      relleno: Color.lerp(relleno, other.relleno, t)!,
      tinta: Color.lerp(tinta, other.tinta, t)!,
      tintaSuave: Color.lerp(tintaSuave, other.tintaSuave, t)!,
      borde: Color.lerp(borde, other.borde, t)!,
      verdeSuave: Color.lerp(verdeSuave, other.verdeSuave, t)!,
      sombra: Color.lerp(sombra, other.sombra, t)!,
      oscuro: t < 0.5 ? oscuro : other.oscuro,
    );
  }
}

extension NcContexto on BuildContext {
  /// Paleta activa (claro u oscuro).
  NcPaleta get nc => Theme.of(this).extension<NcPaleta>() ?? NcPaleta.claro;
}

/// Sombras suaves reutilizables.
class NcSombras {
  static List<BoxShadow> suaveDe(BuildContext context) => [
    BoxShadow(
      color: context.nc.sombra,
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> marca = [
    BoxShadow(
      color: NcColores.verde.withValues(alpha: 0.35),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];
}

/// Tema global de la aplicación (Material 3 + tipografía Poppins).
class NcTema {
  static const fuente = 'Poppins';

  static ThemeData claro() => _construir(NcPaleta.claro);
  static ThemeData oscuro() => _construir(NcPaleta.noche);

  static ThemeData _construir(NcPaleta p) {
    final brillo = p.oscuro ? Brightness.dark : Brightness.light;
    final esquema = ColorScheme.fromSeed(
      seedColor: NcColores.verde,
      brightness: brillo,
      primary: p.oscuro ? NcColores.verdeVivo : NcColores.verde,
      secondary: NcColores.verdeVivo,
      surface: p.superficie,
      error: NcColores.error,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brillo,
      colorScheme: esquema,
      fontFamily: fuente,
      scaffoldBackgroundColor: p.fondo,
      splashFactory: InkSparkle.splashFactory,
      extensions: [p],
    );
    final texto = base.textTheme.apply(
      bodyColor: p.tinta,
      displayColor: p.tinta,
    );
    final redondeo = BorderRadius.circular(16);
    final acento = esquema.primary;

    return base.copyWith(
      textTheme: texto.copyWith(
        headlineMedium: texto.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineSmall: texto.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleLarge: texto.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        titleMedium: texto.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        bodySmall: texto.bodySmall?.copyWith(color: p.tintaSuave),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: p.tinta,
        systemOverlayStyle: p.oscuro
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          fontFamily: fuente,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: p.tinta,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.superficie,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.borde),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.relleno,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        prefixIconColor: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.focused) ? acento : p.tintaSuave,
        ),
        labelStyle: TextStyle(color: p.tintaSuave),
        floatingLabelStyle: TextStyle(
          color: acento,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: p.tintaSuave.withValues(alpha: .6)),
        border: OutlineInputBorder(
          borderRadius: redondeo,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: redondeo,
          borderSide: const BorderSide(color: Colors.transparent),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: redondeo,
          borderSide: BorderSide(color: acento, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: redondeo,
          borderSide: const BorderSide(color: NcColores.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: redondeo,
          borderSide: const BorderSide(color: NcColores.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 54),
          shape: RoundedRectangleBorder(borderRadius: redondeo),
          textStyle: const TextStyle(
            fontFamily: fuente,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 54),
          foregroundColor: acento,
          side: BorderSide(color: p.borde, width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: redondeo),
          textStyle: const TextStyle(
            fontFamily: fuente,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: acento,
          textStyle: const TextStyle(
            fontFamily: fuente,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        side: BorderSide(color: p.borde),
        labelStyle: const TextStyle(
          fontFamily: fuente,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: NcColores.verde,
          selectedForegroundColor: Colors.white,
          side: BorderSide(color: p.borde),
          textStyle: const TextStyle(
            fontFamily: fuente,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? NcColores.verde : null,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: p.superficie,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.verdeSuave,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: fuente,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? acento : p.tintaSuave,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? acento : p.tintaSuave,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: NcColores.tinta,
        contentTextStyle: const TextStyle(
          fontFamily: fuente,
          color: Colors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.superficie,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: TextStyle(
          fontFamily: fuente,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: p.tinta,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.superficie,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.superficie,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: NcColores.verde,
        foregroundColor: Colors.white,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: acento),
      dividerTheme: DividerThemeData(color: p.borde, space: 1),
      listTileTheme: ListTileThemeData(iconColor: p.tintaSuave),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
