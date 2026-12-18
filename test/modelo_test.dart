import 'package:flutter_test/flutter_test.dart';
import 'package:asistente_academico/models/alumno.dart';
import 'package:asistente_academico/models/asignatura.dart';
import 'package:asistente_academico/models/tarea.dart';

void main() {
  group('Alumno', () {
    test('crea un alumno válido y normaliza nombre y correo', () {
      final alumno = Alumno(
        id: 'uid_001',
        nombre: '  Javier Audelo  ',
        correo: 'Javier.Audelo@UVM.edu.mx',
        carrera: 'Ingeniería en Sistemas Computacionales',
        semestre: 7,
      );
      expect(alumno.nombre, 'Javier Audelo');
      expect(alumno.correo, 'javier.audelo@uvm.edu.mx');
      expect(alumno.rol, RolUsuario.estudiante);
    });

    test('rechaza un correo con formato inválido', () {
      expect(
        () => Alumno(
          id: 'uid_001',
          nombre: 'Javier',
          correo: 'javier.uvm.edu.mx',
          carrera: 'ISC',
          semestre: 7,
        ),
        throwsFormatException,
      );
    });

    test('rechaza un semestre fuera del rango 1 a 9', () {
      expect(
        () => Alumno(
          id: 'uid_001',
          nombre: 'Javier',
          correo: 'javier@uvm.edu.mx',
          carrera: 'ISC',
          semestre: 10,
        ),
        throwsRangeError,
      );
    });

    test('toMap y fromMap conservan todos los datos', () {
      final original = Alumno(
        id: 'uid_002',
        nombre: 'Ernesto González',
        correo: 'ernesto@uvm.edu.mx',
        carrera: 'ISC',
        semestre: 9,
        rol: RolUsuario.docente,
      );
      final copia = Alumno.fromMap(original.toMap(), original.id);
      expect(copia.toString(), original.toString());
      expect(copia.esDocente, isTrue);
    });
  });

  group('Asignatura', () {
    test('toMap y fromMap conservan todos los datos', () {
      const original = Asignatura(
        id: 'a1',
        nombre: 'Soluciones de Programación Móvil',
        docente: 'Ernesto González Cárdenas',
        semestre: 8,
        color: 0xFF1565C0,
      );
      final copia = Asignatura.fromMap(original.toMap(), 'a1');
      expect(copia.id, 'a1');
      expect(copia.nombre, original.nombre);
      expect(copia.docente, original.docente);
      expect(copia.semestre, 8);
      expect(copia.color, 0xFF1565C0);
    });
  });

  group('Tarea', () {
    test('toMap y fromMap conservan fecha, prioridad y estado', () {
      final fecha = DateTime(2026, 12, 5, 23, 59);
      final original = Tarea(
        id: 't1',
        nombre: 'Reporte de práctica',
        descripcion: 'Entregar en PDF',
        asignaturaId: 'a1',
        fechaEntrega: fecha,
        prioridad: PrioridadTarea.alta,
      );
      final copia = Tarea.fromMap(original.toMap(), 't1');
      expect(copia.nombre, original.nombre);
      expect(copia.fechaEntrega, fecha);
      expect(copia.prioridad, PrioridadTarea.alta);
      expect(copia.completada, isFalse);
    });

    test('una tarea de ayer sin completar está vencida', () {
      final tarea = Tarea(
        id: 't2',
        nombre: 'Tarea atrasada',
        descripcion: '',
        asignaturaId: 'a1',
        fechaEntrega: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(tarea.estaVencida, isTrue);
      // Al completarla deja de contar como vencida
      expect(tarea.copyWith(completada: true).estaVencida, isFalse);
    });

    test('una tarea con entrega hoy no está vencida', () {
      final tarea = Tarea(
        id: 't3',
        nombre: 'Entrega de hoy',
        descripcion: '',
        asignaturaId: 'a1',
        fechaEntrega: DateTime.now(),
      );
      expect(tarea.estaVencida, isFalse);
    });
  });
}