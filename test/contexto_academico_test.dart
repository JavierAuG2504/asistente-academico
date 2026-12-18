import 'package:flutter_test/flutter_test.dart';
import 'package:asistente_academico/models/asignatura.dart';
import 'package:asistente_academico/models/tarea.dart';
import 'package:asistente_academico/utils/contexto_academico.dart';

void main() {
  // Fecha fija: viernes 4 de diciembre de 2026 a las 12:00
  final fechaFija = DateTime(2026, 12, 4, 12, 0);

  group('construirContextoAcademico', () {
    test('indica explícitamente cuando no hay asignaturas ni tareas', () {
      final contexto = construirContextoAcademico(
        asignaturas: const [],
        tareas: const [],
        ahora: fechaFija,
      );

      expect(contexto, contains('viernes 04/12/2026'));
      expect(
        contexto,
        contains('aún no tiene asignaturas ni tareas registradas'),
      );
    });

    test(
      'incluye fecha con día, estados vencida/hoy, omite completadas en pendientes y protege privacidad',
      () {
        const asignaturas = [
          Asignatura(
            id: 'asig-1',
            nombre: 'Arquitectura de Software',
            docente: 'Dr. Roberto Mendoza',
            semestre: 6,
            color: 0xFF1565C0,
          ),
        ];

        final tareas = [
          Tarea(
            id: 't-vencida',
            nombre: 'Diagrama C4',
            descripcion: 'Entregar vistas lógicas',
            asignaturaId: 'asig-1',
            fechaEntrega: DateTime(2026, 12, 2, 23, 59),
            prioridad: PrioridadTarea.alta,
            completada: false,
          ),
          Tarea(
            id: 't-hoy',
            nombre: 'Práctica de API',
            descripcion: 'Conectar endpoints REST',
            asignaturaId: 'asig-1',
            fechaEntrega: DateTime(2026, 12, 4, 20, 0),
            prioridad: PrioridadTarea.media,
            completada: false,
          ),
          Tarea(
            id: 't-huerfana',
            nombre: 'Ensayo libre',
            descripcion: '',
            asignaturaId: 'id-inexistente',
            fechaEntrega: DateTime(2026, 12, 6, 18, 0),
            prioridad: PrioridadTarea.baja,
            completada: false,
          ),
          Tarea(
            id: 't-completada',
            nombre: 'Tarea ya entregada',
            descripcion: 'Esta no debe salir en pendientes',
            asignaturaId: 'asig-1',
            fechaEntrega: DateTime(2026, 12, 1, 10, 0),
            prioridad: PrioridadTarea.alta,
            completada: true,
          ),
        ];

        final contexto = construirContextoAcademico(
          asignaturas: asignaturas,
          tareas: tareas,
          ahora: fechaFija,
        );

        expect(contexto, contains('viernes 04/12/2026'));
        expect(contexto, contains('"Diagrama C4"'));
        expect(contexto, contains('(vencida)'));
        expect(contexto, contains('"Práctica de API"'));
        expect(contexto, contains('(hoy)'));
        expect(contexto, contains('"Ensayo libre" | Asignatura: Sin asignatura'));
        expect(contexto, contains('TAREAS COMPLETADAS: 1'));
        expect(contexto, isNot(contains('"Tarea ya entregada"')));
        expect(contexto, isNot(contains('@')));
        expect(contexto, isNot(contains('uid')));
      },
    );
  });
}