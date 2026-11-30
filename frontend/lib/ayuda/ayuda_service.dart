import 'package:frontend/core/network/api_client.dart';

class CoordinadorAyuda {
  CoordinadorAyuda({
    required this.programa,
    required this.nombre,
    required this.cargo,
    required this.correo,
    required this.oficina,
    required this.campus,
    required this.horario,
  });

  final String programa;
  final String nombre;
  final String cargo;
  final String correo;
  final String oficina;
  final String campus;
  final String horario;

  factory CoordinadorAyuda.fromJson(Map<String, dynamic> json) {
    return CoordinadorAyuda(
      programa: json['programa'] as String,
      nombre: json['nombre'] as String,
      cargo: json['cargo'] as String,
      correo: json['correo'] as String,
      oficina: json['oficina'] as String,
      campus: json['campus'] as String,
      horario: json['horario'] as String,
    );
  }
}

class SolicitudAyuda {
  SolicitudAyuda({
    required this.id,
    required this.radicado,
    required this.tipo,
    required this.elemento,
    required this.descripcion,
    required this.estado,
    required this.respuesta,
  });

  final int id;
  final String radicado;
  final String tipo;
  final String elemento;
  final String descripcion;
  final String estado;
  final String respuesta;

  factory SolicitudAyuda.fromJson(Map<String, dynamic> json) {
    return SolicitudAyuda(
      id: json['id'] as int,
      radicado: json['radicado'] as String,
      tipo: json['tipo_discrepancia'] as String,
      elemento: json['elemento_afectado'] as String,
      descripcion: json['descripcion'] as String,
      estado: json['estado'] as String,
      respuesta: (json['respuesta_coordinador'] as String?) ?? '',
    );
  }
}

class AyudaService {
  AyudaService(this._api);
  final ApiClient _api;

  Future<CoordinadorAyuda> coordinador() async {
    final data = await _api.get('/ayuda/coordinador') as Map<String, dynamic>;
    return CoordinadorAyuda.fromJson(data);
  }

  Future<List<SolicitudAyuda>> solicitudes() async {
    final data = await _api.get('/ayuda/solicitudes') as List<dynamic>;
    return data
        .map((item) => SolicitudAyuda.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<SolicitudAyuda> crear({
    required String tipo,
    required String elemento,
    required String descripcion,
    String soporte = '',
  }) async {
    final data = await _api.post('/ayuda/solicitudes', body: {
      'tipo_discrepancia': tipo,
      'elemento_afectado': elemento,
      'descripcion': descripcion,
      'referencia_soporte': soporte,
    }) as Map<String, dynamic>;
    return SolicitudAyuda.fromJson(data);
  }

  Future<SolicitudAyuda> actualizarEstado({
    required int id,
    required String estado,
    String respuesta = '',
  }) async {
    final data = await _api.put('/ayuda/solicitudes/$id/estado', body: {
      'estado': estado,
      'respuesta_coordinador': respuesta,
    }) as Map<String, dynamic>;
    return SolicitudAyuda.fromJson(data);
  }
}
