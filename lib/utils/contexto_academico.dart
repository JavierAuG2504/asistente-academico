import '../models/asignatura.dart';
import '../models/tarea.dart';

const List<String> _diasSemanaEspanol = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

String _formatearFechaConDia(DateTime fecha) {
  final diaSemana = _diasSemanaEspanol[fecha.weekday - 1];
  final dia = fecha.day.toString().padLeft(2, '0');
  final mes = fecha.month.toString().padLeft(2, '0');
  return '$diaSemana $dia/$mes/${fecha.year}';
}

String _etiquetaEstadoTemporal(DateTime fechaEntrega, DateTime ahora) {
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);
  final entrega = DateTime(
    fechaEntrega.year,
    fechaEntrega.month,
    fechaEntrega.day,
  );
  final diferenciaDias = entrega.difference(hoy).inDays;

  if (diferenciaDias < 0) return 'vencida';
  if (diferenciaDias == 0) return 'hoy';
  if (diferenciaDias == 1) return 'mañana';
  return 'en $diferenciaDias días';
}

String _recortarDescripcion(String descripcion) {
  final limpia = descripcion.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (limpia.isEmpty) return '';
  if (limpia.length <= 150) return limpia;
  return '${limpia.substring(0, 147)}...';
}

/// Construye un resumen estructurado de solo lectura con la fecha actual,
/// las asignaturas y las tareas del estudiante, omitiendo datos personales.
String construirContextoAcademico({
  required List<Asignatura> asignaturas,
  required List<Tarea> tareas,
  required DateTime ahora,
}) {
  final buffer = StringBuffer();
  buffer.writeln('FECHA DE HOY: ${_formatearFechaConDia(ahora)}');

  if (asignaturas.isEmpty && tareas.isEmpty) {
    buffer.writeln(
      'ESTADO: El alumno aún no tiene asignaturas ni tareas registradas en la aplicación.',
    );
    return buffer.toString().trim();
  }

  // 1. Asignaturas registradas
  buffer.writeln('\nASIGNATURAS (${asignaturas.length}):');
  if (asignaturas.isEmpty) {
    buffer.writeln('- Ninguna asignatura registrada.');
  } else {
    for (final a in asignaturas) {
      buffer.writeln(
        '- ${a.nombre} | Docente: ${a.docente} | Semestre: ${a.semestre}',
      );
    }
  }

  final mapaAsignaturas = <String, String>{
    for (final a in asignaturas) a.id: a.nombre,
  };

  // 2. Separar tareas pendientes (ordenadas por fechaEntrega) y completadas
  final pendientes = tareas.where((t) => !t.completada).toList()
    ..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));
  final totalCompletadas = tareas.where((t) => t.completada).length;

  buffer.writeln('\nTAREAS COMPLETADAS: $totalCompletadas');
  buffer.writeln('TAREAS PENDIENTES (${pendientes.length}):');

  if (pendientes.isEmpty) {
    buffer.writeln('- No hay tareas pendientes.');
  } else {
    final mostradas = pendientes.take(25);
    for (final t in mostradas) {
      final nombreAsignatura =
          mapaAsignaturas[t.asignaturaId] ?? 'Sin asignatura';
      final fechaTexto = _formatearFechaConDia(t.fechaEntrega);
      final estado = _etiquetaEstadoTemporal(t.fechaEntrega, ahora);
      final descRecortada = _recortarDescripcion(t.descripcion);

      buffer.write(
        '- "${t.nombre}" | Asignatura: $nombreAsignatura | '
        'Entrega: $fechaTexto ($estado) | Prioridad: ${t.prioridad.etiqueta}',
      );
      if (descRecortada.isNotEmpty) {
        buffer.write(' | Descripción: $descRecortada');
      }
      buffer.writeln();
    }
  }

  return buffer.toString().trim();
}