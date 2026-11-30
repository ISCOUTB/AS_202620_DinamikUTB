import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/estudiantes/progreso_models.dart';
import 'package:frontend/estudiantes/widgets/requisito_ruta_card.dart';

void main() {
  testWidgets('expande la guía y permite marcar pasos como realizados', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const requirement = RutaRequisito(
      id: 1,
      nombre: 'Competencia en inglés',
      estado: 'pendiente',
      categoria: 'Idiomas',
      creditosRequeridos: 100,
      creditosFaltantes: 25,
      porcentajeCreditosRequerido: 50,
      habilitado: false,
      portalOficial: 'https://idiomas.utb.edu.co',
      tiempoEstimado: 'Un semestre',
      evidencia: 'Certificado institucional',
      guiaResumen: 'Completa el proceso con el centro de idiomas.',
      pasosGuia: [
        PasoGuia(
          titulo: 'Solicita una prueba',
          detalle: 'Agenda la evaluación de clasificación.',
          oficina: 'Centro de Idiomas',
        ),
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RequisitoRutaCard(requisito: requirement)),
      ),
    );

    await tester.tap(find.text('Competencia en inglés'));
    await tester.pumpAndSettle();

    expect(find.text('Cómo cumplirlo paso a paso'), findsOneWidget);
    expect(find.text('75/100 cr'), findsOneWidget);
    expect(find.textContaining('Centro de Idiomas'), findsOneWidget);

    final checkbox = find.byType(CheckboxListTile);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(checkbox).value, isTrue);

    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(checkbox).value, isFalse);
  });
}
