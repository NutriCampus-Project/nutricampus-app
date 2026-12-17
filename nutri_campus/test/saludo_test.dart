import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_campus/providers/config_provider.dart';

void main() {
  test('El saludo depende de la hora de Lima', () {
    DateTime h(int hora) => DateTime(2026, 12, 15, hora, 30);
    expect(saludoSegunHora(h(0)), 'Buenas noches');
    expect(saludoSegunHora(h(4)), 'Buenas noches');
    expect(saludoSegunHora(h(5)), 'Buenos días');
    expect(saludoSegunHora(h(11)), 'Buenos días');
    expect(saludoSegunHora(h(12)), 'Buenas tardes');
    expect(saludoSegunHora(h(18)), 'Buenas tardes');
    expect(saludoSegunHora(h(19)), 'Buenas noches');
  });

  test('La hora del Perú es UTC-5', () {
    final utc = DateTime.now().toUtc();
    final peru = ahoraPeru();
    expect(utc.difference(peru).inMinutes, closeTo(300, 1));
  });
}
