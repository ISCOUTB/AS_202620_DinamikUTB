
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:frontend/administracion/service/admin_service.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/token_storage.dart';
import 'package:frontend/estudiantes/estudiantes_service.dart';
import 'package:frontend/requisitos/models.dart';
import 'package:frontend/requisitos/requisitos_service.dart';
import 'package:frontend/requisitos/gestion_requisitos_screen.dart';

// Cliente HTTP simulado.
class FakeHttpClient extends http.BaseClient {
  FakeHttpClient(this.handler, {this.searchHandler});

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
      handler;
  final Future<http.StreamedResponse> Function(Uri url)? searchHandler;

  final List<http.BaseRequest> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    if (request.method == 'GET' && request.url.path == '/estudiantes') {
      return searchHandler?.call(request.url) ??
          Future.value(respuesta(200, [estudianteJson()]));
    }
    return handler(request);
  }
}

// Crea respuestas HTTP para el cliente falso.
http.StreamedResponse respuesta(
  int status,
  Object? data,
) {
  final body = data == null ? '' : jsonEncode(data);

  return http.StreamedResponse(
    Stream.value(utf8.encode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> estudianteJson() => {
      'id': 1,
      'codigo_estudiantil': '1234',
      'nombre': 'Juan Pérez',
      'email': 'juan@utb.edu.co',
      'programa': 'Ingeniería de Sistemas',
      'semestre': 6,
      'activo': true,
    };

Map<String, dynamic> requisitoJson({
  int id = 10,
  String estado = 'pendiente',
}) =>
    {
      'id': id,
      'nombre': 'Prácticas profesionales',
      'estado': estado,
    };

Future<void> montarPantalla(
  WidgetTester tester,
  FakeHttpClient client,
) async {
  final api = ApiClient(
    baseUrl: 'https://test.dinamikutb.dev',
    tokenStorage: InMemoryTokenStorage(),
    client: client,
  );

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: GestionRequisitosScreen(
          estudiantes: EstudiantesService(api),
          requisitos: RequisitosService(
            api,
            esperaBase: Duration.zero,
          ),
          administracion: AdminService(api),
        ),
      ),
    ),
  );
}

void main() {
  group('GestionRequisitosScreen', () {
    testWidgets(
      'muestra estudiantes y el buscador en vivo',
      (tester) async {
        final client = FakeHttpClient((request) async {
          return respuesta(200, []);
        });

        await montarPantalla(tester, client);
        await tester.pumpAndSettle();

        expect(find.text('Buscar estudiante'), findsOneWidget);
        expect(find.text('Juan Pérez'), findsWidgets);
        expect(find.text('Registrar estudiante'), findsOneWidget);
        expect(client.requests.single.url.path, '/estudiantes');
      },
    );

    testWidgets(
      'busca coincidencias al digitar sin presionar un botón',
      (tester) async {
        final client = FakeHttpClient((request) async {
          return respuesta(200, []);
        });

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '123',
        );
        await tester.pumpAndSettle();

        expect(find.text('Juan Pérez'), findsWidgets);
        expect(
          client.requests.any(
            (request) => request.url.queryParameters['buscar'] == '123',
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'actualiza resultados al cambiar el texto buscado',
      (tester) async {
        final client = FakeHttpClient(
          (request) async => respuesta(200, []),
          searchHandler: (url) async {
            final query = url.queryParameters['buscar'];
            return respuesta(
              200,
              query == '5678'
                  ? [
                      {
                        ...estudianteJson(),
                        'codigo_estudiantil': '5678',
                        'nombre': 'María López',
                      },
                    ]
                  : [estudianteJson()],
            );
          },
        );

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );
        await tester.pumpAndSettle();
        expect(find.text('Juan Pérez'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField),
          '5678',
        );
        await tester.pumpAndSettle();

        expect(find.text('María López'), findsOneWidget);
        expect(find.text('Juan Pérez'), findsNothing);
      },
    );

    testWidgets(
      'busca un estudiante y muestra sus requisitos',
      (tester) async {
        final client = FakeHttpClient((request) async {
          if (request.url.path == '/estudiantes/1234') {
            return respuesta(200, estudianteJson());
          }

          if (request.url.path == '/requisitos/1234') {
            return respuesta(200, [
              requisitoJson(),
            ]);
          }

          return respuesta(404, null);
        });

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Juan Pérez').first);
        await tester.pumpAndSettle();

        expect(find.text('Juan Pérez'), findsWidgets);
        expect(
          find.text('Ingeniería de Sistemas · 1234'),
          findsOneWidget,
        );
        expect(
          find.text('Prácticas profesionales'),
          findsOneWidget,
        );
        expect(find.text('Pendiente'), findsWidgets);

        expect(
          client.requests.map((request) => request.url.path),
          containsAll([
            '/estudiantes',
            '/estudiantes/1234',
            '/requisitos/1234',
          ]),
        );
      },
    );

    testWidgets(
      'muestra un error cuando falla la búsqueda en vivo',
      (tester) async {
        final falloBusqueda = Completer<http.StreamedResponse>();
        final client = FakeHttpClient(
          (request) async => respuesta(200, []),
          searchHandler: (url) => url.queryParameters.containsKey('buscar')
              ? falloBusqueda.future
              : Future.value(respuesta(200, [estudianteJson()])),
        );

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );

        await tester.pump();
        falloBusqueda.complete(respuesta(500, {'detail': 'Error interno'}));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'El servidor no está disponible. Intenta más tarde.',
          ),
          findsOneWidget,
        );

        expect(find.text('Reintentar'), findsOneWidget);
      },
    );

    testWidgets(
      'permite reintentar una consulta fallida',
      (tester) async {
        var intentos = 0;
        final primerFallo = Completer<http.StreamedResponse>();

        final client = FakeHttpClient(
          (request) async => respuesta(200, []),
          searchHandler: (url) {
            if (!url.queryParameters.containsKey('buscar')) {
              return Future.value(respuesta(200, []));
            }
            intentos++;
            return intentos == 1
                ? primerFallo.future
                : Future.value(respuesta(200, [estudianteJson()]));
          },
        );

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );

        await tester.pump();
        primerFallo.complete(respuesta(500, null));
        await tester.pumpAndSettle();

        expect(find.text('Reintentar'), findsOneWidget);

        await tester.tap(find.text('Reintentar'));
        await tester.pumpAndSettle();

        expect(find.text('Juan Pérez'), findsOneWidget);
        expect(intentos, 2);
      },
    );

    testWidgets(
      'muestra el mensaje cuando no hay requisitos',
      (tester) async {
        final client = FakeHttpClient((request) async {
          if (request.url.path == '/estudiantes/1234') {
            return respuesta(200, estudianteJson());
          }

          if (request.url.path == '/requisitos/1234') {
            return respuesta(200, []);
          }

          return respuesta(404, null);
        });

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Juan Pérez').first);
        await tester.pumpAndSettle();

        expect(find.text('Juan Pérez'), findsWidgets);

        expect(
          find.text(
            'Este estudiante no tiene requisitos registrados.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'actualiza correctamente el estado de un requisito',
      (tester) async {
        final client = FakeHttpClient((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/estudiantes/1234') {
            return respuesta(200, estudianteJson());
          }

          if (request.method == 'GET' &&
              request.url.path == '/requisitos/1234') {
            return respuesta(200, [
              requisitoJson(),
            ]);
          }

          if (request.method == 'PUT' &&
              request.url.path == '/requisitos/10/estado') {
            final body = jsonDecode(
              (request as http.Request).body,
            ) as Map<String, dynamic>;

            return respuesta(
              200,
              requisitoJson(
                estado: body['estado'] as String,
              ),
            );
          }

          return respuesta(404, null);
        });

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Juan Pérez').first);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byType(DropdownButton<EstadoRequisito>),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.text('Cumplido').last);
        await tester.pumpAndSettle();

        expect(
          find.text('Estado actualizado.'),
          findsOneWidget,
        );

        expect(
          find.text('Cumplido'),
          findsWidgets,
        );

        expect(
          client.requests.any(
            (request) =>
                request.method == 'PUT' &&
                request.url.path == '/requisitos/10/estado',
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'muestra el error cuando falla la actualización',
      (tester) async {
        final client = FakeHttpClient((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/estudiantes/1234') {
            return respuesta(200, estudianteJson());
          }

          if (request.method == 'GET' &&
              request.url.path == '/requisitos/1234') {
            return respuesta(200, [
              requisitoJson(),
            ]);
          }

          if (request.method == 'PUT') {
            return respuesta(403, {
              'detail': 'No tienes permiso para actualizar.',
            });
          }

          return respuesta(404, null);
        });

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Juan Pérez').first);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byType(DropdownButton<EstadoRequisito>),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.text('Cumplido').last);
        await tester.pumpAndSettle();

        expect(
          find.text('No tienes permiso para actualizar.'),
          findsOneWidget,
        );

        expect(find.text('Pendiente'), findsWidgets);
      },
    );

    testWidgets(
      'envía la consulta desde el cambio del campo de búsqueda',
      (tester) async {
        final client = FakeHttpClient((request) async {
          return respuesta(404, null);
        });

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );

        await tester.pumpAndSettle();

        expect(
          client.requests.any(
            (request) => request.url.queryParameters['buscar'] == '1234',
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'permite buscar otro estudiante',
      (tester) async {
        final client = FakeHttpClient(
          (request) async => respuesta(404, null),
          searchHandler: (url) async {
            final query = url.queryParameters['buscar'];
            if (query == '5678') {
              return respuesta(200, [
                {
                  ...estudianteJson(),
                  'codigo_estudiantil': '5678',
                  'nombre': 'María López',
                },
              ]);
            }
            return respuesta(200, [estudianteJson()]);
          },
        );

        await montarPantalla(tester, client);

        await tester.enterText(
          find.byType(TextFormField),
          '1234',
        );

        await tester.pumpAndSettle();

        expect(find.text('Juan Pérez'), findsOneWidget);

        await tester.enterText(
          find.byType(TextFormField),
          '5678',
        );

        await tester.pumpAndSettle();

        expect(find.text('María López'), findsOneWidget);
        expect(find.text('Juan Pérez'), findsNothing);
      },
    );
  });
}
