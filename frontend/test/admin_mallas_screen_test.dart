import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/administracion/admin_mallas_screen.dart';
import 'package:frontend/administracion/service/admin_service.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/token_storage.dart';
import 'package:frontend/curriculo/malla_service.dart';
import 'package:http/http.dart' as http;

class _MallasClient extends http.BaseClient {
  final List<http.BaseRequest> requests = [];
  int programasFallidos = 0;
  bool falloAlGuardar = false;
  Map<String, dynamic>? mallaEnviada;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);

    if (request.url.path == '/programas/administracion') {
      if (programasFallidos > 0) {
        programasFallidos--;
        return _response(500, {'detail': 'No se pudieron cargar programas.'});
      }
      return _response(200, [_programa]);
    }

    if (request.url.path == '/malla' && request.method == 'POST') {
      mallaEnviada =
          jsonDecode((request as http.Request).body) as Map<String, dynamic>;
      if (falloAlGuardar) {
        return _response(409, {'detail': 'El programa ya tiene una malla.'});
      }
      return _response(201, {
        'programa': _programa['nombre'],
        'plan': mallaEnviada!['plan'],
        'creditos_totales': mallaEnviada!['creditos_totales'],
        'cursos': mallaEnviada!['cursos'],
      });
    }

    return _response(404, {'detail': 'No encontrado.'});
  }

  http.StreamedResponse _response(int status, Object data) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(data))),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}

final _programa = <String, dynamic>{
  'id': 1,
  'codigo': 'ISC',
  'nombre': 'Ingeniería de Sistemas',
  'facultad': 'Ingeniería',
  'duracion_semestres': 10,
  'activo': true,
  'estudiantes_asociados': 0,
};

Widget _screen(_MallasClient client) {
  final api = ApiClient(
    baseUrl: 'https://test.dinamikutb.dev',
    tokenStorage: InMemoryTokenStorage(),
    client: client,
  );
  return MaterialApp(
    home: AdminMallasScreen(
      service: AdminService(api),
      mallaService: MallaService(api),
    ),
  );
}

Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.text('Registrar malla'));
  await tester.pumpAndSettle();
}

Future<void> _chooseProgram(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownButtonFormField<AdminProgram>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Ingeniería de Sistemas').last);
  await tester.pumpAndSettle();
}

Future<void> _fillMallaForm(WidgetTester tester) async {
  await _chooseProgram(tester);
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Código del plan'),
    '2026A',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Código'),
    'MAT-101',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Nombre'),
    'Matemáticas I',
  );
}

void main() {
  testWidgets('registra una malla y envía cursos con sus prerrequisitos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = _MallasClient();

    await tester.pumpWidget(_screen(client));
    await tester.pumpAndSettle();
    await _openForm(tester);
    await _fillMallaForm(tester);
    await tester.tap(find.text('Guardar malla'));
    await tester.pumpAndSettle();

    expect(client.mallaEnviada, isNotNull);
    expect(client.mallaEnviada!['programa_id'], 1);
    expect(client.mallaEnviada!['plan'], '2026A');
    final cursos = client.mallaEnviada!['cursos'] as List<dynamic>;
    expect(cursos.single['codigo'], 'MAT-101');
    expect(cursos.single['nombre'], 'Matemáticas I');
    expect(cursos.single['prerequisitos'], isEmpty);
    expect(find.text('Guardar malla'), findsNothing);
  });

  testWidgets('valida campos requeridos antes de enviar la malla', (
    tester,
  ) async {
    final client = _MallasClient();
    await tester.pumpWidget(_screen(client));
    await tester.pumpAndSettle();
    await _openForm(tester);

    await tester.tap(find.text('Guardar malla'));
    await tester.pumpAndSettle();

    expect(find.text('Selecciona un programa.'), findsOneWidget);
    expect(find.text('Requerido'), findsOneWidget);
    expect(client.mallaEnviada, isNull);
  });

  testWidgets('muestra errores del servidor al guardar la malla', (
    tester,
  ) async {
    final client = _MallasClient()..falloAlGuardar = true;
    await tester.pumpWidget(_screen(client));
    await tester.pumpAndSettle();
    await _openForm(tester);
    await _fillMallaForm(tester);

    await tester.tap(find.text('Guardar malla'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No se pudo registrar la malla:'),
      findsOneWidget,
    );
    expect(find.text('Registrar malla'), findsNWidgets(2));
  });

  testWidgets('permite agregar y eliminar cursos del formulario', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = _MallasClient();
    await tester.pumpWidget(_screen(client));
    await tester.pumpAndSettle();
    await _openForm(tester);

    expect(find.text('Curso 1'), findsOneWidget);
    await tester.ensureVisible(find.text('Agregar curso'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agregar curso'));
    await tester.pumpAndSettle();
    expect(find.text('Curso 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar curso').last);
    await tester.pumpAndSettle();
    expect(find.text('Curso 2'), findsNothing);
  });

  testWidgets('permite reintentar la carga fallida de programas', (
    tester,
  ) async {
    final client = _MallasClient()..programasFallidos = 1;
    await tester.pumpWidget(_screen(client));
    await tester.pumpAndSettle();
    await _openForm(tester);

    expect(
      find.text('El servidor no está disponible. Intenta más tarde.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Programa académico'), findsOneWidget);
    expect(
      client.requests.where(
        (request) => request.url.path == '/programas/administracion',
      ),
      hasLength(2),
    );
  });
}
