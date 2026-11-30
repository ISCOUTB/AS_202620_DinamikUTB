import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:frontend/administracion/service/admin_service.dart';
import 'package:frontend/administracion/widgets/student_registration_dialog.dart';
import 'package:frontend/core/network/api_exception.dart';
import 'package:frontend/core/theme/app_colors.dart';
import 'package:frontend/core/widgets/page_list.dart';
import 'package:frontend/core/widgets/responsive_grid.dart';
import 'package:frontend/estudiantes/estudiantes_service.dart';
import 'package:frontend/estudiantes/models.dart';
import 'package:frontend/requisitos/models.dart';
import 'package:frontend/requisitos/requisito_card.dart';
import 'package:frontend/requisitos/requisitos_service.dart';
import 'package:frontend/usuarios/models.dart';
import 'package:frontend/administracion/widgets/admin_common_widgets.dart';

class _DatosGestion {
  const _DatosGestion(this.estudiante, this.requisitos);

  final Estudiante estudiante;
  final List<Requisito> requisitos;
}

/// Permite buscar un estudiante y actualizar el estado de sus requisitos.
class GestionRequisitosScreen extends StatefulWidget {
  const GestionRequisitosScreen({
    super.key,
    required this.estudiantes,
    required this.requisitos,
    required this.administracion,
    this.usuario,
  });

  final EstudiantesService estudiantes;
  final RequisitosService requisitos;
  final AdminService administracion;
  final Usuario? usuario;

  @override
  State<GestionRequisitosScreen> createState() =>
      _GestionRequisitosScreenState();
}

class _GestionRequisitosScreenState extends State<GestionRequisitosScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codigo = TextEditingController();
  late Future<List<AdminStudent>> _estudiantes;
  String? _consulta;

  @override
  void initState() {
    super.initState();
    _estudiantes = _cargarEstudiantes(null);
  }

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  void _buscar() {
    final consulta = _codigo.text.trim();
    setState(() {
      _consulta = consulta;
      _estudiantes = _cargarEstudiantes(consulta.isEmpty ? null : consulta);
    });
  }

  Future<List<AdminStudent>> _cargarEstudiantes(String? consulta) =>
      widget.administracion.estudiantes(
        buscar: consulta,
        programa: widget.usuario?.programa,
      );

  void _reintentarBusqueda() {
    setState(() {
      _estudiantes = _cargarEstudiantes(
        _consulta == null || _consulta!.isEmpty ? null : _consulta,
      );
    });
  }

  Future<void> _registrarEstudiante() async {
    final messenger = ScaffoldMessenger.of(context);
    final creado = await StudentRegistrationDialog.show(
      context,
      widget.administracion,
      allowRequirementCompletion: true,
    );
    if (!mounted || creado != true) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Cuenta creada e inactiva. Administración debe verificarla, activarla y facilitar el acceso inicial.',
        ),
      ),
    );
  }

  Future<_DatosGestion> _cargar(String codigo) async {
    final resultados = await Future.wait<Object>([
      widget.estudiantes.obtener(codigo),
      widget.requisitos.obtenerRequisitos(codigo),
    ]);
    return _DatosGestion(
      resultados[0] as Estudiante,
      resultados[1] as List<Requisito>,
    );
  }

  Future<void> _abrirEstudiante(AdminStudent student) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (dialogContext) => BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760, maxHeight: 620),
            child: FutureBuilder<_DatosGestion>(
              future: _cargar(student.codigo),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(adminErrorMessage(snapshot.error)),
                  );
                }
                if (!snapshot.hasData) {
                  return const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return _ResultadoGestion(
                  datos: snapshot.data!,
                  service: widget.requisitos,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final search = Form(
                    key: _formKey,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _codigo,
                            maxLength: 20,
                            textInputAction: TextInputAction.search,
                            onChanged: (_) => _buscar(),
                            decoration: const InputDecoration(
                              labelText: 'Buscar estudiante',
                              prefixIcon: Icon(Icons.search),
                              counterText: '',
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  final create = OutlinedButton.icon(
                    onPressed: _registrarEstudiante,
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: const Text('Registrar estudiante'),
                  );
                  return constraints.maxWidth >= 760
                      ? Row(
                          children: [
                            Expanded(child: search),
                            const SizedBox(width: 16),
                            create,
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            search,
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: create,
                            ),
                          ],
                        );
                },
              ),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<AdminStudent>>(
            future: _estudiantes,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return AdminLoadError(
                  message: adminErrorMessage(snapshot.error),
                  retry: _reintentarBusqueda,
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final students = snapshot.data!;
              if (students.isEmpty) {
                return const Center(
                  child: Text('No se encontraron estudiantes.'),
                );
              }
              return PageList(
                children: [
                  for (final student in students)
                    Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(student.nombre.isEmpty
                              ? '?'
                              : student.nombre[0].toUpperCase()),
                        ),
                        title: Text(student.nombre),
                        subtitle: Text(
                          '${student.codigo} · ${student.programa} · Semestre ${student.semestre ?? '—'}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _abrirEstudiante(student),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ResultadoGestion extends StatefulWidget {
  const _ResultadoGestion({required this.datos, required this.service});

  final _DatosGestion datos;
  final RequisitosService service;

  @override
  State<_ResultadoGestion> createState() => _ResultadoGestionState();
}

class _ResultadoGestionState extends State<_ResultadoGestion> {
  late List<Requisito> _items = [...widget.datos.requisitos];
  final Set<int> _ocupados = {};

  @override
  void didUpdateWidget(covariant _ResultadoGestion anterior) {
    super.didUpdateWidget(anterior);
    if (!identical(anterior.datos, widget.datos)) {
      _items = [...widget.datos.requisitos];
    }
  }

  Future<void> _cambiar(Requisito requisito, EstadoRequisito nuevo) async {
    if (nuevo == requisito.estado) return;
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _ocupados.add(requisito.id));
    try {
      final actualizado = await widget.service.actualizarEstado(
        requisito.id,
        nuevo,
      );
      if (!mounted) return;
      setState(
        () => _items = [
          for (final r in _items) r.id == actualizado.id ? actualizado : r,
        ],
      );
      mensajero.showSnackBar(
        const SnackBar(content: Text('Estado actualizado.')),
      );
    } on ApiException catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _ocupados.remove(requisito.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final estudiante = widget.datos.estudiante;
    final tema = Theme.of(context).textTheme;
    return PageList(
      children: [
        Text(
          estudiante.nombre,
          style: tema.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          '${estudiante.programa} · ${estudiante.codigoEstudiantil}',
          style: tema.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 16),
        if (_items.isEmpty)
          const Text('Este estudiante no tiene requisitos registrados.')
        else
          ResponsiveGrid(
            minTileWidth: 320,
            children: [
              for (final r in _items)
                RequisitoCard(
                  requisito: r,
                  pie: DropdownButton<EstadoRequisito>(
                    isExpanded: true,
                    value: r.estado,
                    onChanged: _ocupados.contains(r.id)
                        ? null
                        : (v) => v == null ? null : _cambiar(r, v),
                    items: [
                      for (final e in EstadoRequisito.values)
                        DropdownMenuItem(value: e, child: Text(e.etiqueta)),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
