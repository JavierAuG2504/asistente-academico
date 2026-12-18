import 'package:flutter/material.dart';

import '../providers/auth_provider.dart';
import '../screens/asistente_screen.dart';
import '../screens/calendario_screen.dart';
import '../screens/inicio_screen.dart';
import '../screens/login_screen.dart';
import '../screens/materias_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/nueva_tarea_screen.dart';
import '../screens/pantallas_base.dart';
import '../screens/registro_screen.dart';
import '../screens/tareas_screen.dart';

class AppRoutes {
  static const String raiz = '/';
  static const String login = '/login';
  static const String registro = '/registro';
  static const String inicio = '/inicio';
  static const String materias = '/materias';
  static const String tareas = '/tareas';
  static const String nuevaTarea = '/nueva-tarea';
  static const String calendario = '/calendario';
  static const String asistente = '/asistente';
  static const String perfil = '/perfil';

  static const Set<String> _privadas = {
    inicio, materias, tareas, nuevaTarea, calendario, asistente, perfil,
  };

  static Route<dynamic> generar(RouteSettings settings, AuthProvider auth) {
    String nombre = settings.name ?? raiz;

    // Pantalla inicial según la sesión
    if (nombre == raiz) {
      nombre = auth.sesionActiva ? inicio : login;
    }
    // Validación de sesión: una ruta privada sin sesión manda al login
    if (_privadas.contains(nombre) && !auth.sesionActiva) {
      nombre = login;
    }
    // Con sesión activa no se regresa al login ni al registro
    if ((nombre == login || nombre == registro) && auth.sesionActiva) {
      nombre = inicio;
    }

    final Widget? pantalla = _pantallaPara(nombre);
    if (pantalla == null) return noEncontrada(settings);

    return MaterialPageRoute(
      settings: RouteSettings(name: nombre, arguments: settings.arguments),
      builder: (_) => pantalla,
    );
  }

  static Widget? _pantallaPara(String nombre) {
    switch (nombre) {
      case login:
        return const LoginScreen();
      case registro:
        return const RegistroScreen();
      case inicio:
        return const InicioScreen();
      case materias:
        return const MateriasScreen();
      case tareas:
        return const TareasScreen();
      case nuevaTarea:
        return const NuevaTareaScreen();
      case calendario:
        return const CalendarioScreen();
      case asistente:
        return const AsistenteScreen();
      case perfil:
        return const PerfilScreen();
      default:
        return null;
    }
  }

  // Manejo de pantallas no disponibles
  static Route<dynamic> noEncontrada(RouteSettings settings) {
    return MaterialPageRoute(
      settings: settings,
      builder: (_) => NotFoundScreen(ruta: settings.name),
    );
  }
}