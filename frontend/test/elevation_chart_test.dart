import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/estudiantes/progreso_models.dart';
import 'package:frontend/estudiantes/widgets/elevation_chart.dart';

void main() {
  testWidgets('selecciona el semestre correspondiente al punto tocado', (
    tester,
  ) async {
    int? selectedLevel;
    const levels = [
      NivelProgreso(
        nivel: 1,
        creditosTotales: 100,
        creditosAprobados: 50,
        porcentaje: 50,
      ),
      NivelProgreso(
        nivel: 2,
        creditosTotales: 0,
        creditosAprobados: 0,
        porcentaje: 0,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SizedBox(
              width: 300,
              height: 230,
              child: ElevationChart(
                niveles: levels,
                enCursoPorNivel: const {1: 15},
                onSeleccion: (level) => selectedLevel = level,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(40, 100));
    await tester.pump();

    expect(selectedLevel, 1);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(40, 100));
    await mouse.moveTo(const Offset(40, 100));
    await tester.pump();
    await mouse.moveTo(const Offset(280, 100));
    await tester.pump();
    await mouse.removePointer();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('no grafica cuando hay menos de dos semestres', (tester) async {
    const levels = [
      NivelProgreso(
        nivel: 1,
        creditosTotales: 100,
        creditosAprobados: 50,
        porcentaje: 50,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElevationChart(
            niveles: levels,
            enCursoPorNivel: const {},
            onSeleccion: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Aún no hay semestres para graficar.'), findsOneWidget);
  });
}
