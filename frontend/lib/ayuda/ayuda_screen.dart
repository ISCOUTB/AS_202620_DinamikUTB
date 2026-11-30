import 'package:flutter/material.dart';

import 'ayuda_service.dart';

class AyudaScreen extends StatefulWidget {
  const AyudaScreen({
    super.key,
    required this.service,
    required this.esGestion,
  });

  final AyudaService service;
  final bool esGestion;

  @override
  State<AyudaScreen> createState() => _AyudaScreenState();
}

class _AyudaScreenState extends State<AyudaScreen> {
  bool cargando = true;
  String? error;
  List<SolicitudAyuda> solicitudes = [];
  CoordinadorAyuda? coordinador;

  final tipos = const [
    'materia_sin_marca',
    'error_fecha_o_nota',
    'homologacion',
    'ingles_saber_pro',
    'prerrequisito_bloqueado',
    'otro',
  ];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      cargando = true;
      error = null;
    });
    try {
      final lista = await widget.service.solicitudes();
      CoordinadorAyuda? coord;
      if (!widget.esGestion) coord = await widget.service.coordinador();
      if (!mounted) return;
      setState(() {
        solicitudes = lista;
        coordinador = coord;
        cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        cargando = false;
      });
    }
  }

  Future<void> _crearSolicitud() async {
    final formKey = GlobalKey<FormState>();
    String tipo = tipos.first;
    String elemento = '';
    String descripcion = '';
    final creada = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nueva solicitud'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: tipo,
                  items: tipos
                      .map((value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ))
                      .toList(),
                  onChanged: (value) => tipo = value ?? tipo,
                ),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Elemento afectado'),
                  onChanged: (value) => elemento = value,
                  validator: (value) =>
                      (value == null || value.trim().length < 3) ? 'Dato requerido' : null,
                ),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Descripción'),
                  minLines: 3,
                  maxLines: 5,
                  onChanged: (value) => descripcion = value,
                  validator: (value) =>
                      (value == null || value.trim().length < 10) ? 'Mínimo 10 caracteres' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await widget.service.crear(
                tipo: tipo,
                elemento: elemento,
                descripcion: descripcion,
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            },
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    if (creada == true) await _cargar();
  }

  Future<void> _gestionar(SolicitudAyuda solicitud) async {
    String estado = solicitud.estado;
    String respuesta = solicitud.respuesta;
    final guardada = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(solicitud.radicado),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: estado,
              items: const ['pendiente', 'en_revision', 'resuelta']
                  .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                  .toList(),
              onChanged: (value) => estado = value ?? estado,
            ),
            TextFormField(
              initialValue: respuesta,
              decoration: const InputDecoration(labelText: 'Respuesta'),
              maxLength: 1500,
              onChanged: (value) => respuesta = value,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () async {
              await widget.service.actualizarEstado(
                id: solicitud.id,
                estado: estado,
                respuesta: respuesta,
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (guardada == true) await _cargar();
  }

  @override
  Widget build(BuildContext context) {
    if (cargando) return const Center(child: CircularProgressIndicator());
    if (error != null) return Center(child: Text(error!));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Centro de ayuda'),
        actions: [
          if (!widget.esGestion)
            IconButton(onPressed: _crearSolicitud, icon: const Icon(Icons.add)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (coordinador != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.support_agent),
                title: Text(coordinador!.nombre),
                subtitle: Text('${coordinador!.cargo}\n${coordinador!.correo}\n'
                    '${coordinador!.oficina} · ${coordinador!.horario}'),
              ),
            ),
          for (final solicitud in solicitudes)
            Card(
              child: ListTile(
                title: Text(solicitud.radicado),
                subtitle: Text('${solicitud.tipo} · ${solicitud.estado}\n${solicitud.elemento}\n'
                    '${solicitud.descripcion}${solicitud.respuesta.isEmpty ? '' : '\nRespuesta: ${solicitud.respuesta}'}'),
                trailing: widget.esGestion
                    ? IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _gestionar(solicitud),
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
