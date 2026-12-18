import 'dart:math';

import '../models/asignatura.dart';
import '../models/tarea.dart';

/// Asignaturas (ids temporales tmp-0..tmp-4) y tareas ligadas a esos ids.
class DatosPrueba {
  final List<Asignatura> asignaturas;
  final List<Tarea> tareas;

  const DatosPrueba({required this.asignaturas, required this.tareas});
}

/// Genera datos académicos realistas y deterministas a partir de [semilla] y [ahora].
class GeneradorDatosPrueba {
  final int semilla;
  final DateTime ahora;

  GeneradorDatosPrueba({this.semilla = 42, required this.ahora});

  /// AJUSTE: misma paleta que la pantalla de Materias, para que el selector
  /// de color marque el color correcto al editar.
  static const List<int> _paletaColores = [
    0xFF1565C0, // Azul semilla
    0xFF00897B, // Verde azulado
    0xFF6A1B9A, // Púrpura
    0xFFEF6C00, // Naranja
    0xFFC62828, // Rojo
    0xFF2E7D32, // Verde bosque
  ];

  static const List<Map<String, String>> _catalogoAsignaturas = [
    {'nombre': 'Arquitectura de Software', 'docente': 'Dr. Roberto Mendoza Salas'},
    {'nombre': 'Sistemas Distribuidos', 'docente': 'Dra. Laura Patricia Vega'},
    {'nombre': 'Seguridad en Redes y Criptografía', 'docente': 'Mtro. Carlos Alberto Ruiz'},
    {'nombre': 'Bases de Datos Avanzadas', 'docente': 'Ing. Mariana Torres Ortiz'},
    {'nombre': 'Ingeniería de Requisitos', 'docente': 'Mtra. Sofía Navarro Gil'},
    {'nombre': 'Desarrollo de Aplicaciones Móviles', 'docente': 'Ing. Héctor Domínguez Peña'},
    {'nombre': 'Sistemas Operativos', 'docente': 'Dr. Fernando Castillo Luna'},
    {'nombre': 'Inteligencia Artificial', 'docente': 'Dra. Gabriela Morales Cruz'},
  ];

  static const List<Map<String, String>> _catalogoTareas = [
    {
      'nombre': 'Diagrama de componentes C4 y vistas 4+1',
      'descripcion': 'Entregar el documento técnico con el modelo lógico, de desarrollo y despliegue.',
    },
    {
      'nombre': 'Práctica de consenso Raft y replicación',
      'descripcion': 'Implementar tolerancia a fallos con tres nodos locales y registrar métricas de latencia.',
    },
    {'nombre': 'Auditoría de reglas de firewall y TLS', 'descripcion': ''},
    {
      'nombre': 'Optimización de índices y planes de ejecución',
      'descripcion': 'Analizar consultas lentas con EXPLAIN ANALYZE y reducir el tiempo de respuesta.',
    },
    {
      'nombre': 'Especificación SRS bajo estándar IEEE 830',
      'descripcion': 'Redactar requisitos funcionales, no funcionales y matriz de trazabilidad.',
    },
    {'nombre': 'Prototipo de navegación y gestión de estado', 'descripcion': ''},
    {
      'nombre': 'Simulación de planificación de procesos',
      'descripcion': 'Comparar Round Robin, SJF y colas multinivel con tiempos de espera promedio.',
    },
    {'nombre': 'Entrenamiento de clasificador supervisado', 'descripcion': ''},
    {
      'nombre': 'Revisión de código y pruebas unitarias',
      'descripcion': 'Alcanzar al menos 80% de cobertura en los casos críticos del repositorio.',
    },
    {
      'nombre': 'Configuración de autenticación multifactor',
      'descripcion': 'Documentar el flujo de tokens y políticas de expiración de sesión.',
    },
    {'nombre': 'Normalización de esquema hasta 3FN', 'descripcion': ''},
    {
      'nombre': 'Historias de usuario y criterios de aceptación',
      'descripcion': 'Priorizar el backlog del primer sprint con estimación en puntos de historia.',
    },
    {
      'nombre': 'Despliegue de contenedor y monitoreo',
      'descripcion': 'Configurar variables de entorno, healthchecks y recolección de logs.',
    },
    {'nombre': 'Cuestionario de repaso del parcial', 'descripcion': ''},
  ];

  /// Quita mayúsculas, espacios repetidos y acentos para comparar nombres.
  static String normalizarTexto(String texto) {
    const conAcentos = 'áàäâãéèëêíìïîóòöôõúùüûñç';
    const sinAcentos = 'aaaaaeeeeiiiiooooouuuunc';

    var resultado = texto.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    for (var i = 0; i < conAcentos.length; i++) {
      resultado = resultado.replaceAll(conAcentos[i], sinAcentos[i]);
    }
    return resultado;
  }

  /// Lunes a las 00:00 de la semana de [fecha].
  DateTime _inicioSemanaLunes(DateTime fecha) {
    final soloDia = DateTime(fecha.year, fecha.month, fecha.day);
    return soloDia.subtract(Duration(days: soloDia.weekday - DateTime.monday));
  }

  /// 5 asignaturas (tmp-0..tmp-4) y 14 tareas repartidas en el tiempo.
  DatosPrueba generar() {
    final random = Random(semilla);

    final indicesMaterias =
        List<int>.generate(_catalogoAsignaturas.length, (i) => i)..shuffle(random);
    final indicesColores =
        List<int>.generate(_paletaColores.length, (i) => i)..shuffle(random);

    final semestreBase = 4 + random.nextInt(4); // entre 4 y 7
    final asignaturas = <Asignatura>[];

    for (var i = 0; i < 5; i++) {
      final datosMateria = _catalogoAsignaturas[indicesMaterias[i]];
      final semestre = ((semestreBase + (i % 3) - 1) % 9) + 1; // siempre 1..9
      asignaturas.add(
        Asignatura(
          id: 'tmp-$i',
          nombre: datosMateria['nombre']!,
          docente: datosMateria['docente']!,
          semestre: semestre,
          color: _paletaColores[indicesColores[i]],
        ),
      );
    }

    final hoyBase = DateTime(ahora.year, ahora.month, ahora.day);
    final lunesActual = _inicioSemanaLunes(ahora);
    final lunesSiguiente = lunesActual.add(const Duration(days: 7));

    final fechasProgramadas = <DateTime>[
      // 2 vencidas
      hoyBase.subtract(const Duration(days: 4)).add(const Duration(hours: 23)),
      hoyBase.subtract(const Duration(days: 1)).add(const Duration(hours: 18)),
      // 2 con entrega hoy
      hoyBase.add(const Duration(hours: 9, minutes: 30)),
      hoyBase.add(const Duration(hours: 23, minutes: 59)),
      // 5 en la semana actual
      lunesActual.add(const Duration(days: 0, hours: 14)),
      lunesActual.add(const Duration(days: 2, hours: 17)),
      lunesActual.add(const Duration(days: 4, hours: 20)),
      lunesActual.add(const Duration(days: 5, hours: 12)),
      lunesActual.add(const Duration(days: 6, hours: 22)),
      // 5 en la semana siguiente
      lunesSiguiente.add(const Duration(days: 0, hours: 11)),
      lunesSiguiente.add(const Duration(days: 1, hours: 16)),
      lunesSiguiente.add(const Duration(days: 3, hours: 19)),
      lunesSiguiente.add(const Duration(days: 4, hours: 23)),
      lunesSiguiente.add(const Duration(days: 6, hours: 18)),
    ];

    final indicesTareas =
        List<int>.generate(_catalogoTareas.length, (i) => i)..shuffle(random);

    const prioridadesCiclo = [
      PrioridadTarea.alta,
      PrioridadTarea.media,
      PrioridadTarea.baja,
    ];

    final tareas = <Tarea>[];
    for (var i = 0; i < fechasProgramadas.length; i++) {
      final plantilla = _catalogoTareas[indicesTareas[i]];
      final asignaturaDestino = asignaturas[(i + random.nextInt(5)) % 5];

      // Las 3 primeras garantizan las tres prioridades; el resto varía
      final prioridad = i < 3
          ? prioridadesCiclo[i]
          : prioridadesCiclo[random.nextInt(prioridadesCiclo.length)];

      // 3 completadas (índices 0, 4 y 9) y el resto pendientes
      final completada = i == 0 || i == 4 || i == 9;

      tareas.add(
        Tarea(
          id: 'tmp-tarea-$i',
          nombre: plantilla['nombre']!,
          descripcion: plantilla['descripcion']!,
          asignaturaId: asignaturaDestino.id,
          fechaEntrega: fechasProgramadas[i],
          prioridad: prioridad,
          completada: completada,
        ),
      );
    }

    return DatosPrueba(
      asignaturas: List.unmodifiable(asignaturas),
      tareas: List.unmodifiable(tareas),
    );
  }
}