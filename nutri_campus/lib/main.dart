import 'package:flutter/material.dart';
import 'escaner/escaner_gate.dart';
import 'pantalla/menu_del_dia_page.dart'; // Asegúrate de que apunte a tu pantalla de menú

void main() {
  runApp(const NutriCampusApp());
}

class NutriCampusApp extends StatelessWidget {
  const NutriCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriCampus - UNA Puno',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      // Tu pantalla principal o el menú del día donde está el botón para escanear
      home: const PrincipalPage(),
    );
  }
}

class PrincipalPage extends StatelessWidget {
  const PrincipalPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NutriCampus - Servicios de Alimentación'),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.restaurant_menu, size: 80, color: Colors.green),
              const SizedBox(height: 20),
              const Text(
                'Bienvenido a NutriCampus',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Sistema de validación por GPS (RF05) para el escáner nutricional del campus.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 40),
              // Botón que invoca la validación GPS y abre la compuerta del escáner
              ElevatedButton.icon(
                onPressed: () => onEscanearPressed(context),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Escanear Alimento (Validar GPS)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}