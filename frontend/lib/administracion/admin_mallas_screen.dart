import 'package:flutter/material.dart';

import 'package:frontend/administracion/service/admin_service.dart';
import 'package:frontend/administracion/widgets/admin_common_widgets.dart';
import 'package:frontend/core/theme/app_colors.dart';
import 'package:frontend/curriculo/malla_service.dart';

class AdminMallasScreen extends StatefulWidget {
  const AdminMallasScreen({
    super.key,
    required this.service,
    required this.mallaService,
  });

  final AdminService service;
  final MallaService mallaService;

  @override
  State<AdminMallasScreen> createState() => _AdminMallasScreenState();
}

class _AdminMallasScreenState extends State<AdminMallasScreen> {
  @override
  Widget build(BuildContext context) => AdminPageFrame(
    title: 'Mallas curriculares',
    subtitle: 'Registra la malla única asociada a cada programa académico.',
    trailing: FilledButton.icon(
      onPressed: _registrar,
      icon: const Icon(Icons.add, size: 16),
      label: const Text('Registrar malla'),
    ),
    children: const [
      AdminEmptyState(
        icon: Icons.account_tree_outlined,
        title: 'Mallas por programa',
        detail:
            'Usa “Registrar malla” para relacionar un plan curricular con un programa. Cada programa puede tener una sola malla.',
      ),
    ],
  );

  Future<void> _registrar() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => _MallaFormDialog(
        service: widget.service,
        mallaService: widget.mallaService,
      ),
    );
    if (result == true && mounted) setState(() {});
  }
}

class _MallaFormDialog extends StatefulWidget {
  const _MallaFormDialog({required this.service, required this.mallaService});

  final AdminService service;
  final MallaService mallaService;

  @override
  State<_MallaFormDialog> createState() => _MallaFormDialogState();
}

class _MallaFormDialogState extends State<_MallaFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _plan = TextEditingController();
  final _creditos = TextEditingController(text: '160');
  late Future<List<AdminProgram>> _programs;
  AdminProgram? _programa;
  final List<_CursoForm> _cursos = [_CursoForm()];
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _programs = widget.service.programas(administrar: true);
  }

  @override
  void dispose() {
    _plan.dispose();
    _creditos.dispose();
    for (final curso in _cursos) {
      curso.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false) || _programa == null) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.mallaService.crear({
        'programa_id': _programa!.id,
        'plan': _plan.text.trim(),
        'creditos_totales': int.parse(_creditos.text),
        'cursos': [
          for (final curso in _cursos)
            {
              'codigo': curso.codigo.text.trim(),
              'nombre': curso.nombre.text.trim(),
              'nivel': int.parse(curso.nivel.text),
              'creditos': int.parse(curso.creditos.text),
              'prerequisitos': curso.prerequisitos.text
                  .split(',')
                  .map((value) => value.trim())
                  .where((value) => value.isNotEmpty)
                  .toList(),
            },
        ],
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'No se pudo registrar la malla: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _reloadPrograms() {
    setState(() {
      _programs = widget.service.programas(administrar: true);
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    title: const Text('Registrar malla'),
    content: SizedBox(
      width: 620,
      child: FutureBuilder<List<AdminProgram>>(
        future: _programs,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  adminErrorMessage(snapshot.error),
                  style: const TextStyle(color: AppColors.danger),
                ),
                TextButton.icon(
                  onPressed: _reloadPrograms,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final programs = snapshot.data!;
          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null)
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  DropdownButtonFormField<AdminProgram>(
                    initialValue: _programa,
                    decoration: const InputDecoration(
                      labelText: 'Programa académico',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final program in programs)
                        DropdownMenuItem(
                          value: program,
                          child: Text(program.nombre),
                        ),
                    ],
                    onChanged: (value) => setState(() => _programa = value),
                    validator: (value) =>
                        value == null ? 'Selecciona un programa.' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _plan,
                          decoration: const InputDecoration(
                            labelText: 'Código del plan',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Requerido'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _creditos,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Créditos totales',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              _validateInteger(value, min: 1, max: 500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Cursos',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  for (var i = 0; i < _cursos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _CursoFields(
                        index: i,
                        curso: _cursos[i],
                        onRemove: _cursos.length == 1
                            ? null
                            : () => setState(() => _cursos.removeAt(i)),
                      ),
                    ),
                  TextButton.icon(
                    onPressed: () => setState(() => _cursos.add(_CursoForm())),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar curso'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Guardar malla'),
      ),
    ],
  );
}

String? _validateInteger(String? value, {required int min, required int max}) {
  final number = int.tryParse(value ?? '');
  if (number == null || number < min || number > max) {
    return 'Ingresa un número entre $min y $max.';
  }
  return null;
}

class _CursoForm {
  final codigo = TextEditingController();
  final nombre = TextEditingController();
  final nivel = TextEditingController(text: '1');
  final creditos = TextEditingController(text: '3');
  final prerequisitos = TextEditingController();

  void dispose() {
    codigo.dispose();
    nombre.dispose();
    nivel.dispose();
    creditos.dispose();
    prerequisitos.dispose();
  }
}

class _CursoFields extends StatelessWidget {
  const _CursoFields({
    required this.index,
    required this.curso,
    required this.onRemove,
  });

  final int index;
  final _CursoForm curso;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Curso ${index + 1}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Eliminar curso',
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          TextFormField(
            controller: curso.codigo,
            decoration: const InputDecoration(labelText: 'Código'),
            validator: (value) => value == null || value.trim().length < 4
                ? 'Ingresa un código de al menos 4 caracteres.'
                : null,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: curso.nombre,
            decoration: const InputDecoration(labelText: 'Nombre'),
            validator: (value) => value == null || value.trim().length < 3
                ? 'Ingresa un nombre de al menos 3 caracteres.'
                : null,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: curso.nivel,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nivel'),
                  validator: (value) =>
                      _validateInteger(value, min: 1, max: 20),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: curso.creditos,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Créditos'),
                  validator: (value) =>
                      _validateInteger(value, min: 0, max: 30),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: curso.prerequisitos,
            decoration: const InputDecoration(
              labelText: 'Prerrequisitos (códigos separados por coma)',
            ),
          ),
        ],
      ),
    ),
  );
}
