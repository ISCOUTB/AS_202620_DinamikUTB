import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:frontend/ayuda/ayuda_screen.dart';
import 'package:frontend/ayuda/ayuda_service.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/token_storage.dart';

const _coordinador = {
  'programa': 'Ingeniería de Sistemas y Computación',
  'nombre': 'Ana Torres',
  'cargo': 'Coordinación de programa',
  'correo': 'coord.sistemas@dinamikutb.dev',
  'oficina': 'Oficina 204',
  'campus': 'Ternera',
  'horario': 'Lunes a viernes, 8:00 - 17:00',
};

Map<String, dynamic> _solicitud({
  int id = 1,
  String estado = 'pendiente',
  String respuesta = '',
}) => {
  'id': id,
  'radicado': 'UTB-RAD-2026-0001',
  'tipo_discrepancia': 'materia_sin_marca',
  'elemento_afectado': 'CBAS-M01A Cálculo Diferencial',
  'descripcion': 'Aprobé la materia en 2025-1 y no aparece con la marca.',
  'estado': estado,
  'respuesta_coordinador': respuesta,
};

class _ClienteAyuda extends http.BaseClient {
  _ClienteAyuda({List<Map<String, dynamic>>? solicitudes, this.estado = 200})
    : _solicitudes = solicitudes ?? [_solicitud()];

  final List<Map<String, dynamic>> _solicitudes;
  int estado;
  final List<String> peticiones = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    peticiones.add('${request.method} ${request.url.path}');
    final metodo = request.method;
    final ruta = request.url.path;

    if (estado >= 500) {
      return _respuesta(estado, {'detail': 'Fallo de prueba'});
    }

    if (metodo == 'GET' && ruta.endsWith('/ayuda/coordinador')) {
      return _respuesta(200, _coordinador);
    }
    if (metodo == 'GET' && ruta.endsWith('/ayuda/solicitudes')) {
      return _respuesta(200, _solicitudes);
    }
    if (metodo == 'POST' && ruta.endsWith('/ayuda/solicitudes')) {
      final cuerpo =
          jsonDecode((request as http.Request).body) as Map<String, dynamic>;
      final creada = Map<String, dynamic>.from(
        _solicitud(id: _solicitudes.length + 1).map(
          (clave, valor) => MapEntry(clave, switch (clave) {
            'tipo_discrepancia' => cuerpo['tipo_discrepancia'],
            'elemento_afectado' => cuerpo['elemento_afectado'],
            'descripcion' => cuerpo['descripcion'],
            _ => valor,
          }),
        ),
      );
      _solicitudes.add(creada);
      return _respuesta(201, creada);
    }
    if (metodo == 'PUT' && ruta.contains('/estado')) {
      final partes = ruta.split('/');
      final id = int.parse(partes.elementAt(partes.length - 2));
      final cuerpo =
          jsonDecode((request as http.Request).body) as Map<String, dynamic>;
      final indice = _solicitudes.indexWhere((s) => s['id'] == id);
      if (indice >= 0) {
        _solicitudes[indice] = {
          ..._solicitudes[indice],
          'estado': cuerpo['estado'],
          'respuesta_coordinador': cuerpo['respuesta_coordinador'],
        };
        return _respuesta(200, _solicitudes[indice]);
      }
    }
    return _respuesta(404, {'detail': 'Ruta no encontrada'});
  }

  http.StreamedResponse _respuesta(int codigo, Object cuerpo) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(cuerpo))),
        codigo,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}

AyudaService _servicio(_ClienteAyuda cliente) => AyudaService(
  ApiClient(
    baseUrl: 'http://127.0.0.1:8000',
    tokenStorage: InMemoryTokenStorage(),
    client: cliente,
  ),
);

Future<void> _bombear(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  testWidgets('el tablero muestra coordinador, métricas y radicados', (
    tester,
  ) async {
    final cliente = _ClienteAyuda();

    await tester.pumpWidget(
      MaterialApp(
        home: AyudaScreen(service: _servicio(cliente), esGestion: false),
      ),
    );
    await _bombear(tester);

    expect(find.text('Ayuda en movimiento'), findsOneWidget);
    expect(find.text('Tu coordinador de programa'), findsOneWidget);
    expect(find.text('Ana Torres'), findsOneWidget);
    expect(find.text('Materia sin marca'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.text('Radicados en órbita'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('muestra error y permite reintentar', (tester) async {
    final cliente = _ClienteAyuda(estado: 500);

    await tester.pumpWidget(
      MaterialApp(
        home: AyudaScreen(service: _servicio(cliente), esGestion: false),
      ),
    );
    await _bombear(tester);

    expect(
      find.text('No pudimos cargar el tablero de ayuda. Vuelve a intentarlo.'),
      findsOneWidget,
    );

    cliente.peticiones.clear();
    cliente.estado = 200;
    await tester.tap(find.text('Reintentar'));
    await _bombear(tester);

    expect(cliente.peticiones, isNotEmpty);
    expect(
      find.text('No pudimos cargar el tablero de ayuda. Vuelve a intentarlo.'),
      findsNothing,
    );
  });

  testWidgets('el estudiante puede radicar una solicitud', (tester) async {
    final cliente = _ClienteAyuda(solicitudes: []);

    await tester.pumpWidget(
      MaterialApp(
        home: AyudaScreen(service: _servicio(cliente), esGestion: false),
      ),
    );
    await _bombear(tester);
    expect(find.text('Aún no hay solicitudes en órbita'), findsOneWidget);

    await tester.tap(find.text('Nueva solicitud'));
    await tester.pump();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'CBAS-M01A Cálculo Diferencial',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'La nota del examen final no aparece en el sistema.',
    );
    await tester.tap(find.text('Enviar'));
    await _bombear(tester);

    expect(cliente.peticiones.contains('POST /ayuda/solicitudes'), isTrue);
    expect(find.text('Aún no hay solicitudes en órbita'), findsNothing);
    expect(find.text('Materia sin marca'), findsOneWidget);
  });

  testWidgets('gestión puede resolver y responder una solicitud', (
    tester,
  ) async {
    final cliente = _ClienteAyuda();

    await tester.pumpWidget(
      MaterialApp(
        home: AyudaScreen(service: _servicio(cliente), esGestion: true),
      ),
    );
    await _bombear(tester);

    expect(find.text('Tu coordinador de programa'), findsNothing);

    await tester.tap(find.byIcon(Icons.manage_accounts_outlined));
    await tester.pump();

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pump();
    await tester.tap(find.text('Resuelta').last);
    await tester.pump();

    await tester.enterText(
      find.byType(TextFormField).first,
      'Ya está corregido en Banner.',
    );
    await tester.tap(find.text('Guardar'));
    await _bombear(tester);

    expect(
      cliente.peticiones.any((p) => p.startsWith('PUT /ayuda/solicitudes/')),
      isTrue,
    );
    expect(find.text('Ya está corregido en Banner.'), findsOneWidget);
    expect(find.text('Resuelta'), findsWidgets);
  });
}
