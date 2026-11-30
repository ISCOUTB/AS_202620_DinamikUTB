
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:frontend/administracion/admin_panel_screen.dart';
import 'package:frontend/administracion/service/admin_service.dart';
import 'package:frontend/ayuda/ayuda_service.dart';
import 'package:frontend/ayuda/ayuda_screen.dart';
import 'package:frontend/curriculo/malla_screen.dart';
import 'package:frontend/curriculo/malla_service.dart';
import 'package:frontend/estudiantes/dashboard_screen.dart';
import 'package:frontend/estudiantes/estudiantes_service.dart';
import 'package:frontend/requisitos/gestion_requisitos_screen.dart';
import 'package:frontend/requisitos/requisitos_screen.dart';
import 'package:frontend/requisitos/requisitos_service.dart';
import 'package:frontend/usuarios/auth_controller.dart';
import 'package:frontend/usuarios/login_screen.dart';
import 'package:frontend/usuarios/models.dart';
import 'package:frontend/usuarios/perfil_screen.dart';
import 'package:frontend/usuarios/welcome_screen.dart';

import 'widgets/app_shell.dart';

/// Muestra la pantalla según la sesión y el rol.
/// El backend aplica los permisos.
///
/// La bienvenida animada se ve una vez por apertura de la app.
/// Al cerrar sesión se va directamente al login.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _bienvenidaVista = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final usuario = auth.usuario;

    switch (auth.status) {
      case AuthStatus.desconocido:
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        );

      case AuthStatus.noAutenticado:
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 800),
          transitionBuilder: (child, animation) {
            final esBienvenida =
                child.key == const ValueKey('bienvenida');

            final curva = CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            );

            return FadeTransition(
              opacity: curva,
              child: ScaleTransition(
                scale: Tween<double>(
                  begin: esBienvenida ? 1.35 : 0.96,
                  end: 1,
                ).animate(curva),
                child: child,
              ),
            );
          },
          child: _bienvenidaVista
              ? const LoginScreen(
                  key: ValueKey('login'),
                )
              : WelcomeScreen(
                  key: const ValueKey('bienvenida'),
                  onIniciar: () {
                    setState(() {
                      _bienvenidaVista = true;
                    });
                  },
                ),
        );

      case AuthStatus.autenticado:
        if (usuario == null) {
          return const LoginScreen();
        }

        if (usuario.rol == Rol.administrador) {
          return AdminPanelScreen(
            key: ValueKey(usuario.id),
            email: usuario.email,
            onLogout: () =>
                context.read<AuthController>().cerrarSesion(),
            service: context.read<AdminService>(),
            mallaService: context.read<MallaService>(),
          );
        }

        return AppShell(
          key: ValueKey(usuario.id),
          destinations: _destinosPara(context, usuario),
        );
    }
  }

  List<ShellDestination> _destinosPara(
    BuildContext context,
    Usuario usuario,
  ) {
    final estudiantes = context.read<EstudiantesService>();
    final requisitos = context.read<RequisitosService>();
    final malla = context.read<MallaService>();

    final perfil = ShellDestination(
      label: 'Perfil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      builder: (_) => PerfilScreen(
        usuario: usuario,
      ),
    );

    if (usuario.rol.esGestion) {
      return [
        ShellDestination(
          label: 'Gestión',
          icon: Icons.fact_check_outlined,
          selectedIcon: Icons.fact_check,
          builder: (_) => GestionRequisitosScreen(
            estudiantes: estudiantes,
            requisitos: requisitos,
            administracion: context.read<AdminService>(),
            usuario: usuario,
          ),
        ),
        ShellDestination(
          label: 'Ayuda',
          icon: Icons.support_agent_outlined,
          selectedIcon: Icons.support_agent,
          builder: (_) => AyudaScreen(
            service: context.read<AyudaService>(),
            esGestion: true,
          ),
        ),
        ShellDestination(
          label: 'Perfil',
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
          showInNav: false,
          builder: (_) => PerfilScreen(usuario: usuario),
        ),
      ];
    }

    final codigo = usuario.codigoEstudiantil;
    final programa = usuario.programa;

    Widget sinCodigo(BuildContext _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Tu cuenta no tiene un código estudiantil asociado. '
              'Contacta a coordinación.',
              textAlign: TextAlign.center,
            ),
          ),
        );

    Widget sinPrograma(BuildContext _) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Tu cuenta no tiene un programa académico asociado '
              'para consultar la malla.',
              textAlign: TextAlign.center,
            ),
          ),
        );

    return [
      ShellDestination(
        label: 'Inicio',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
        builder: codigo == null
            ? sinCodigo
            : (_) => DashboardScreen(
                  estudiantes: estudiantes,
                  requisitos: requisitos,
                  codigoEstudiantil: codigo,
                ),
      ),

      ShellDestination(
        label: 'Malla',
        icon: Icons.account_tree_outlined,
        selectedIcon: Icons.account_tree,
        builder: programa == null
            ? sinPrograma
            : (_) => MallaScreen(
                  service: malla,
                  programa: programa,
                  semestreActual: usuario.semestre,
                ),
      ),

      ShellDestination(
        label: 'Requisitos',
        icon: Icons.checklist_outlined,
        selectedIcon: Icons.checklist,
        builder: codigo == null
            ? sinCodigo
            : (_) => RequisitosScreen(
                  service: requisitos,
                  estudianteId: codigo,
                ),
      ),
      ShellDestination(
        label: 'Ayuda',
        icon: Icons.support_agent_outlined,
        selectedIcon: Icons.support_agent,
        builder: (_) => AyudaScreen(
          service: context.read<AyudaService>(),
          esGestion: false,
        ),
      ),

      perfil,
    ];
  }
}
