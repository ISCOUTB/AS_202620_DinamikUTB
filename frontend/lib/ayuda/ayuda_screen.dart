import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ayuda_service.dart';

/// Centro de ayuda con auroras animadas, sin imágenes: toda la identidad
/// visual se construye con Gradient, CustomPainter e iconos de Flutter.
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

class _AyudaScreenState extends State<AyudaScreen>
    with TickerProviderStateMixin {
  static const _naranja = Color(0xFFFF8A3D);
  static const _morado = Color(0xFFA855F7);
  static const _verde = Color(0xFF34D399);
  static const _azul = Color(0xFF38BDF8);

  static const _etiquetasTipo = <String, String>{
    'materia_sin_marca': 'Materia sin marca',
    'error_fecha_o_nota': 'Fecha o nota incorrecta',
    'homologacion': 'Homologación',
    'ingles_saber_pro': 'Inglés / Saber Pro',
    'prerrequisito_bloqueado': 'Prerrequisito bloqueado',
    'otro': 'Otro',
  };

  late final AnimationController _aurora = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat(reverse: true);

  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  bool cargando = true;
  String? error;
  List<SolicitudAyuda> solicitudes = [];
  CoordinadorAyuda? coordinador;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _aurora.dispose();
    _entrada.dispose();
    super.dispose();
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
    } catch (_) {
      if (!mounted) return;
      setState(() {
        error = 'No pudimos cargar el tablero de ayuda. Vuelve a intentarlo.';
        cargando = false;
      });
    }
  }

  int get _pendientes =>
      solicitudes.where((s) => s.estado == 'pendiente').length;

  int get _resueltas => solicitudes.where((s) => s.estado == 'resuelta').length;

  String _tipoVisible(String tipo) => _etiquetasTipo[tipo] ?? tipo;

  Color _colorEstado(String estado) => switch (estado) {
    'pendiente' => _naranja,
    'en_revision' => _azul,
    'resuelta' => _verde,
    _ => _morado,
  };

  String _estadoVisible(String estado) => switch (estado) {
    'pendiente' => 'Pendiente',
    'en_revision' => 'En revisión',
    'resuelta' => 'Resuelta',
    _ => estado,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050509),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _aurora,
              builder: (context, child) => CustomPaint(
                painter: _AuroraPainter(_aurora.value),
                child: child,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          SafeArea(
            child: AnimatedBuilder(
              animation: _entrada,
              builder: (context, child) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Cabecera(
                    avance: _entrada.value,
                    fase: _aurora.value,
                    esGestion: widget.esGestion,
                    onNueva: _crearSolicitud,
                    onActualizar: _cargar,
                  ),
                  Expanded(
                    child: cargando
                        ? _Cargando(fase: _aurora.value)
                        : error != null
                        ? _ErrorTablero(mensaje: error!, onReintentar: _cargar)
                        : _Tablero(
                            solicitudes: solicitudes,
                            coordinador: coordinador,
                            esGestion: widget.esGestion,
                            pendientes: _pendientes,
                            resueltas: _resueltas,
                            fase: _aurora.value,
                            avance: _entrada.value,
                            tipoVisible: _tipoVisible,
                            colorEstado: _colorEstado,
                            estadoVisible: _estadoVisible,
                            onGestionar: _gestionar,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _crearSolicitud() async {
    final formKey = GlobalKey<FormState>();
    String tipo = _etiquetasTipo.keys.first;
    String elemento = '';
    String descripcion = '';

    final creada = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _DialogoAurora(
        titulo: 'Nueva solicitud',
        subtitulo: 'Cuéntanos qué necesitamos revisar de tu malla.',
        icono: Icons.note_add_rounded,
        contenido: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: tipo,
                decoration: const InputDecoration(
                  labelText: 'Tipo de discrepancia',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [
                  for (final entry in _etiquetasTipo.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: (value) => tipo = value ?? tipo,
              ),
              const SizedBox(height: 14),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Materia o elemento afectado',
                  prefixIcon: Icon(Icons.book_outlined),
                ),
                onSaved: (value) => elemento = value!.trim(),
                validator: (value) => value == null || value.trim().length < 3
                    ? 'Escribe al menos 3 caracteres.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  prefixIcon: Icon(Icons.notes_rounded),
                  alignLabelWithHint: true,
                ),
                onSaved: (value) => descripcion = value!.trim(),
                validator: (value) => value == null || value.trim().length < 10
                    ? 'Necesitamos al menos 10 caracteres.'
                    : null,
              ),
            ],
          ),
        ),
        acciones: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              try {
                await widget.service.crear(
                  tipo: tipo,
                  elemento: elemento,
                  descripcion: descripcion,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (_) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('No se pudo enviar la solicitud.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.send_rounded, size: 17),
            label: const Text('Enviar'),
          ),
        ],
      ),
    );
    if (creada == true) await _cargar();
  }

  Future<void> _gestionar(SolicitudAyuda solicitud) async {
    final formKey = GlobalKey<FormState>();
    String estado = solicitud.estado;
    String respuesta = solicitud.respuesta;

    final guardada = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _DialogoAurora(
        titulo: solicitud.radicado,
        subtitulo: 'Actualiza el estado y deja una respuesta clara.',
        icono: Icons.admin_panel_settings_outlined,
        contenido: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: estado,
                decoration: const InputDecoration(
                  labelText: 'Estado',
                  prefixIcon: Icon(Icons.sync_rounded),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'pendiente',
                    child: Text('Pendiente'),
                  ),
                  DropdownMenuItem(
                    value: 'en_revision',
                    child: Text('En revisión'),
                  ),
                  DropdownMenuItem(value: 'resuelta', child: Text('Resuelta')),
                ],
                onChanged: (value) => estado = value ?? estado,
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: respuesta,
                minLines: 3,
                maxLines: 5,
                maxLength: 1500,
                decoration: const InputDecoration(
                  labelText: 'Respuesta para el estudiante',
                  prefixIcon: Icon(Icons.forum_outlined),
                  alignLabelWithHint: true,
                ),
                onSaved: (value) => respuesta = (value ?? '').trim(),
                validator: (value) =>
                    estado == 'resuelta' &&
                        (value == null || value.trim().isEmpty)
                    ? 'Una solicitud resuelta necesita respuesta.'
                    : null,
              ),
            ],
          ),
        ),
        acciones: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              try {
                await widget.service.actualizarEstado(
                  id: solicitud.id,
                  estado: estado,
                  respuesta: respuesta,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (_) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('No se pudo guardar el estado.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.save_rounded, size: 17),
            label: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (guardada == true) await _cargar();
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.avance,
    required this.fase,
    required this.esGestion,
    required this.onNueva,
    required this.onActualizar,
  });

  final double avance;
  final double fase;
  final bool esGestion;
  final VoidCallback onNueva;
  final VoidCallback onActualizar;

  @override
  Widget build(BuildContext context) {
    final aparece = CurvedAnimation(
      parent: AlwaysStoppedAnimation(avance.clamp(0.0, 1.0).toDouble()),
      curve: Curves.easeOutCubic,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      child: Opacity(
        opacity: aparece.value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - aparece.value)),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final estrecho = constraints.maxWidth < 720;
              final titulo = ShaderMask(
                shaderCallback: (rect) => LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    const Color(0xFFFFB27A),
                    const Color(0xFFFF7A2F),
                    const Color(0xFFC084FC),
                    const Color(0xFFF0ABFC),
                  ],
                  transform: GradientRotation(fase * math.pi),
                ).createShader(rect),
                blendMode: BlendMode.srcIn,
                child: Text(
                  'Ayuda en movimiento',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontFamily: 'Syne',
                    fontWeight: FontWeight.w800,
                    fontSize: estrecho ? 30 : 42,
                    height: 1.05,
                  ),
                ),
              );

              final texto = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.rotate(
                        angle: fase * math.pi * 2,
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFFFFB27A),
                          size: 15,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        'CENTRO DE AYUDA · UTB',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          color: Color(0xFFFFD7B5),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  titulo,
                  const SizedBox(height: 6),
                  Text(
                    'Radicados, respuestas y tu coordinador en un solo tablero.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                      fontFamily: 'Outfit',
                      fontSize: estrecho ? 12 : 14,
                    ),
                  ),
                ],
              );

              final acciones = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BotonCristal(
                    icono: Icons.refresh_rounded,
                    etiqueta: 'Actualizar',
                    onPressed: onActualizar,
                  ),
                  if (!esGestion) ...[
                    const SizedBox(width: 8),
                    _BotonCristal(
                      icono: Icons.add_rounded,
                      etiqueta: 'Nueva solicitud',
                      destacado: true,
                      onPressed: onNueva,
                    ),
                  ],
                ],
              );

              if (estrecho) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [texto, const SizedBox(height: 14), acciones],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: texto),
                  acciones,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BotonCristal extends StatelessWidget {
  const _BotonCristal({
    required this.icono,
    required this.etiqueta,
    required this.onPressed,
    this.destacado = false,
  });

  final IconData icono;
  final String etiqueta;
  final VoidCallback onPressed;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final fondo = destacado
        ? const LinearGradient(colors: [Color(0xFFFF8A3D), Color(0xFFC026D3)])
        : const LinearGradient(colors: [Color(0x22FFFFFF), Color(0x0AFFFFFF)]);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: fondo,
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icono, size: 17, color: Colors.white),
        label: Text(
          etiqueta,
          style: const TextStyle(
            fontFamily: 'Outfit',
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        ),
      ),
    );
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando({required this.fase});

  final double fase;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: fase * math.pi * 4,
          child: const Icon(
            Icons.track_changes_rounded,
            color: Color(0xFFFF8A3D),
            size: 52,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Alineando los planetas del ayuda...',
          style: TextStyle(color: Colors.white70, fontFamily: 'Outfit'),
        ),
      ],
    ),
  );
}

class _ErrorTablero extends StatelessWidget {
  const _ErrorTablero({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) => Center(
    child: _Cristal(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: Color(0xFFFB7185),
            size: 42,
          ),
          const SizedBox(height: 12),
          Text(
            mensaje,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontFamily: 'Outfit'),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    ),
  );
}

class _Tablero extends StatelessWidget {
  const _Tablero({
    required this.solicitudes,
    required this.coordinador,
    required this.esGestion,
    required this.pendientes,
    required this.resueltas,
    required this.fase,
    required this.avance,
    required this.tipoVisible,
    required this.colorEstado,
    required this.estadoVisible,
    required this.onGestionar,
  });

  final List<SolicitudAyuda> solicitudes;
  final CoordinadorAyuda? coordinador;
  final bool esGestion;
  final int pendientes;
  final int resueltas;
  final double fase;
  final double avance;
  final String Function(String) tipoVisible;
  final Color Function(String) colorEstado;
  final String Function(String) estadoVisible;
  final Future<void> Function(SolicitudAyuda) onGestionar;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Resumen(
                total: solicitudes.length,
                pendientes: pendientes,
                resueltas: resueltas,
                avance: avance,
              ),
              const SizedBox(height: 16),
              if (coordinador != null)
                _TarjetaCoordinador(
                  coordinador: coordinador!,
                  fase: fase,
                  avance: avance,
                ),
              if (coordinador != null) const SizedBox(height: 16),
              _TarjetaSolicitudes(
                solicitudes: solicitudes,
                esGestion: esGestion,
                avance: avance,
                tipoVisible: tipoVisible,
                colorEstado: colorEstado,
                estadoVisible: estadoVisible,
                onGestionar: onGestionar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({
    required this.total,
    required this.pendientes,
    required this.resueltas,
    required this.avance,
  });

  final int total;
  final int pendientes;
  final int resueltas;
  final double avance;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ancho = constraints.maxWidth;
        final anchoTarjeta = ancho >= 720 ? (ancho - 24) / 3 : ancho;
        final tarjetas = <Widget>[
          _Metrica(
            ancho: anchoTarjeta,
            valor: total,
            etiqueta: 'Radicados',
            icono: Icons.inventory_2_outlined,
            color: const Color(0xFFF97316),
            avance: avance,
          ),
          _Metrica(
            ancho: anchoTarjeta,
            valor: pendientes,
            etiqueta: 'Pendientes',
            icono: Icons.hourglass_top_rounded,
            color: const Color(0xFFC084FC),
            avance: avance,
          ),
          _Metrica(
            ancho: anchoTarjeta,
            valor: resueltas,
            etiqueta: 'Resueltas',
            icono: Icons.verified_rounded,
            color: const Color(0xFF34D399),
            avance: avance,
          ),
        ];
        return Wrap(spacing: 12, runSpacing: 12, children: tarjetas);
      },
    );
  }
}

class _Metrica extends StatelessWidget {
  const _Metrica({
    required this.ancho,
    required this.valor,
    required this.etiqueta,
    required this.icono,
    required this.color,
    required this.avance,
  });

  final double ancho;
  final int valor;
  final String etiqueta;
  final IconData icono;
  final Color color;
  final double avance;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ancho,
      child: Opacity(
        opacity: avance.clamp(0.0, 1.0).toDouble(),
        child: _Cristal(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.16),
                  border: Border.all(color: color.withValues(alpha: 0.4)),
                ),
                child: Icon(icono, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TweenAnimationBuilder<int>(
                      key: ValueKey(valor),
                      tween: IntTween(begin: 0, end: valor),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, numero, child) => Text(
                        '$numero',
                        style: const TextStyle(
                          fontFamily: 'Syne',
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      etiqueta,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        color: Colors.white60,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TarjetaCoordinador extends StatelessWidget {
  const _TarjetaCoordinador({
    required this.coordinador,
    required this.fase,
    required this.avance,
  });

  final CoordinadorAyuda coordinador;
  final double fase;
  final double avance;

  @override
  Widget build(BuildContext context) {
    final datos = <(IconData, String, String)>[
      (Icons.badge_outlined, 'Coordinador', coordinador.nombre),
      (Icons.alternate_email_rounded, 'Correo', coordinador.correo),
      (
        Icons.meeting_room_outlined,
        'Oficina',
        '${coordinador.oficina} · ${coordinador.campus}',
      ),
      (Icons.schedule_outlined, 'Atención', coordinador.horario),
    ];

    return Opacity(
      opacity: avance.clamp(0.0, 1.0).toDouble(),
      child: _Cristal(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Transform.rotate(
                  angle: math.sin(fase * math.pi * 2) * 0.12,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF8A3D), Color(0xFFA855F7)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFA855F7,
                          ).withValues(alpha: 0.35),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.support_agent_rounded, size: 22),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tu coordinador de programa',
                        style: TextStyle(
                          fontFamily: 'Syne',
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Siempre cerca cuando necesitas una respuesta.',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final columnas = constraints.maxWidth >= 720 ? 4 : 2;
                final ancho =
                    (constraints.maxWidth - 10 * (columnas - 1)) / columnas;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final dato in datos)
                      SizedBox(
                        width: ancho,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                dato.$1,
                                size: 17,
                                color: const Color(0xFFFDBA74),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dato.$2.toUpperCase(),
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        color: Colors.white.withValues(
                                          alpha: 0.45,
                                        ),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      dato.$3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Outfit',
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaSolicitudes extends StatelessWidget {
  const _TarjetaSolicitudes({
    required this.solicitudes,
    required this.esGestion,
    required this.avance,
    required this.tipoVisible,
    required this.colorEstado,
    required this.estadoVisible,
    required this.onGestionar,
  });

  final List<SolicitudAyuda> solicitudes;
  final bool esGestion;
  final double avance;
  final String Function(String) tipoVisible;
  final Color Function(String) colorEstado;
  final String Function(String) estadoVisible;
  final Future<void> Function(SolicitudAyuda) onGestionar;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: avance.clamp(0.0, 1.0).toDouble(),
      child: _Cristal(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.radar_rounded,
                  color: Color(0xFFFDBA74),
                  size: 20,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Radicados en órbita',
                    style: TextStyle(
                      fontFamily: 'Syne',
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${solicitudes.length}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (solicitudes.isEmpty)
              const _Vacio()
            else
              Column(
                children: [
                  for (var i = 0; i < solicitudes.length; i++)
                    _TarjetaSolicitud(
                      solicitud: solicitudes[i],
                      indice: i,
                      esGestion: esGestion,
                      tipoVisible: tipoVisible,
                      colorEstado: colorEstado,
                      estadoVisible: estadoVisible,
                      onGestionar: onGestionar,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Vacio extends StatelessWidget {
  const _Vacio();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 34),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      gradient: const LinearGradient(
        colors: [Color(0x14F97316), Color(0x148B5CF6)],
      ),
    ),
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.rocket_launch_rounded, color: Color(0xFFFFB27A), size: 38),
        SizedBox(height: 10),
        Text(
          'Aún no hay solicitudes en órbita',
          style: TextStyle(
            fontFamily: 'Syne',
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Cuando radiques una, aparecerá aquí con su estado.',
          style: TextStyle(
            fontFamily: 'Outfit',
            color: Colors.white60,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}

class _TarjetaSolicitud extends StatelessWidget {
  const _TarjetaSolicitud({
    required this.solicitud,
    required this.indice,
    required this.esGestion,
    required this.tipoVisible,
    required this.colorEstado,
    required this.estadoVisible,
    required this.onGestionar,
  });

  final SolicitudAyuda solicitud;
  final int indice;
  final bool esGestion;
  final String Function(String) tipoVisible;
  final Color Function(String) colorEstado;
  final String Function(String) estadoVisible;
  final Future<void> Function(SolicitudAyuda) onGestionar;

  @override
  Widget build(BuildContext context) {
    final color = colorEstado(solicitud.estado);
    return TweenAnimationBuilder<double>(
      key: ValueKey(solicitud.id),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + (indice % 6) * 60),
      curve: Curves.easeOutCubic,
      builder: (context, valor, child) => Opacity(
        opacity: valor,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - valor)),
          child: child,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withValues(alpha: 0.055),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.confirmation_number_outlined,
                  size: 16,
                  color: color,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    solicitud.radicado,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: color.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    estadoVisible(solicitud.estado),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (esGestion) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Gestionar solicitud',
                    onPressed: () => onGestionar(solicitud),
                    icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                    color: Colors.white70,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _EtiquetaTipo(texto: tipoVisible(solicitud.tipo)),
                _EtiquetaTipo(
                  texto: solicitud.elemento,
                  icono: Icons.bookmark_border_rounded,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              solicitud.descripcion,
              style: const TextStyle(
                fontFamily: 'Outfit',
                color: Colors.white70,
                fontSize: 12,
                height: 1.45,
              ),
            ),
            if (solicitud.respuesta.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF34D399).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF34D399).withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.forum_outlined,
                      size: 16,
                      color: Color(0xFF6EE7B7),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        solicitud.respuesta,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EtiquetaTipo extends StatelessWidget {
  const _EtiquetaTipo({required this.texto, this.icono = Icons.label_outline});

  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 13, color: const Color(0xFFFDBA74)),
        const SizedBox(width: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Text(
            texto,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Outfit',
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _Cristal extends StatelessWidget {
  const _Cristal({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x24FFFFFF), Color(0x08FFFFFF)],
      ),
      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.38),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: child,
  );
}

class _DialogoAurora extends StatelessWidget {
  const _DialogoAurora({
    required this.titulo,
    required this.subtitulo,
    required this.icono,
    required this.contenido,
    required this.acciones,
  });

  final String titulo;
  final String subtitulo;
  final IconData icono;
  final Widget contenido;
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFFFF8A3D),
          secondary: const Color(0xFFA855F7),
          surface: const Color(0xFF15111E),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFFF8A3D)),
          ),
        ),
      ),
      child: Dialog(
        backgroundColor: const Color(0xFF15111E),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF8A3D), Color(0xFFA855F7)],
                        ),
                      ),
                      child: Icon(icono, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: const TextStyle(
                              fontFamily: 'Syne',
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitulo,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                contenido,
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: acciones,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final fase = t * math.pi * 2;
    final calor = 0.5 + 0.5 * math.sin(fase - math.pi / 2);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(
              const Color(0xFF040407),
              const Color(0xFF1B0B06),
              calor,
            )!,
            Color.lerp(
              const Color(0xFF090710),
              const Color(0xFF7A2D12),
              calor * 0.55,
            )!,
            Color.lerp(
              const Color(0xFF06050B),
              const Color(0xFF40105F),
              0.35 + 0.4 * (1 - calor),
            )!,
          ],
          stops: const [0, 0.56, 1],
        ).createShader(rect),
    );

    void mancha(
      Alignment base,
      Color color,
      double radioRelativo,
      double desfase,
    ) {
      final centroBase = Offset(
        size.width * (base.x + 1) / 2,
        size.height * (base.y + 1) / 2,
      );
      final centro =
          centroBase +
          Offset(
            math.sin(fase + desfase) * size.width * 0.12,
            math.cos(fase * 0.8 + desfase) * size.height * 0.10,
          );
      final radio = size.shortestSide * radioRelativo + size.longestSide * 0.12;
      canvas.drawCircle(
        centro,
        radio,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.22),
              color.withValues(alpha: 0.08),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.42, 1],
          ).createShader(Rect.fromCircle(center: centro, radius: radio)),
      );
    }

    mancha(const Alignment(-0.75, -0.7), const Color(0xFFFF8A3D), 0.70, 0);
    mancha(const Alignment(0.85, -0.35), const Color(0xFF8B5CF6), 0.78, 2.1);
    mancha(const Alignment(-0.25, 0.85), const Color(0xFFF472B6), 0.66, 4.2);
    mancha(const Alignment(0.55, 0.65), const Color(0xFF2563EB), 0.52, 5.4);

    const coloresCinta = [
      Color(0xFFFF8A3D),
      Color(0xFFA855F7),
      Color(0xFF38BDF8),
    ];
    for (var i = 0; i < coloresCinta.length; i++) {
      final color = coloresCinta[i];
      final y = size.height * (0.26 + i * 0.22) + math.sin(fase + i * 1.7) * 26;
      final curva = Path()
        ..moveTo(-40, y)
        ..cubicTo(
          size.width * 0.25,
          y - 90 + math.sin(fase + i) * 40,
          size.width * 0.68,
          y + 80 + math.cos(fase + i) * 40,
          size.width + 40,
          y - 20,
        );
      canvas.drawPath(
        curva,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 26 - i * 5
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              color.withValues(alpha: 0),
              color.withValues(alpha: 0.16),
              color.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }

    for (var i = 0; i < 42; i++) {
      final x = ((i * 97) % 100) / 100 * size.width;
      final y = ((i * 53) % 100) / 100 * size.height;
      final brillo = 0.12 + 0.32 * (0.5 + 0.5 * math.sin(fase + i));
      canvas.drawCircle(
        Offset(x, y),
        i % 7 == 0 ? 1.7 : 1.1,
        Paint()..color = Colors.white.withValues(alpha: brillo),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => old.t != t;
}
