import 'package:flutter_test/flutter_test.dart';
import 'package:asistente_academico/models/tarea.dart';
import 'package:asistente_academico/utils/generador_datos_prueba.dart';

void main() {
  // Fecha fija: miércoles 2 de diciembre de 2026, 10:00 AM
  final fechaFija = DateTime(2026, 12, 2, 10, 0);

  group('GeneradorDatosPrueba', () {
    test('la misma semilla produce exactamente los mismos datos y otra semilla varía', () {
      final datosA1 = GeneradorDatosPrueba(semilla: 42, ahora: fechaFija).generar();
      final datosA2 = GeneradorDatosPrueba(semilla: 42, ahora: fechaFija).generar();
      final datosB = GeneradorDatosPrueba(semilla: 99, ahora: fechaFija).generar();

      expect(datosA1.asignaturas.length, datosA2.asignaturas.length);
      for (var i = 0; i < datosA1.asignaturas.length; i++) {
        expect(datosA1.asignaturas[i].nombre, datosA2.asignaturas[i].nombre);
        expect(datosA1.asignaturas[i].docente, datosA2.asignaturas[i].docente);
        expect(datosA1.asignaturas[i].semestre, datosA2.asignaturas[i].semestre);
        expect(datosA1.asignaturas[i].color, datosA2.asignaturas[i].color);
      }

      expect(datosA1.tareas.length, datosA2.tareas.length);
      for (var i = 0; i < datosA1.tareas.length; i++) {
        expect(datosA1.tareas[i].nombre, datosA2.tareas[i].nombre);
        expect(datosA1.tareas[i].asignaturaId, datosA2.tareas[i].asignaturaId);
        expect(datosA1.tareas[i].fechaEntrega, datosA2.tareas[i].fechaEntrega);
        expect(datosA1.tareas[i].prioridad, datosA2.tareas[i].prioridad);
      }

      final nombresA = datosA1.asignaturas.map((a) => a.nombre).toList();
      final nombresB = datosB.asignaturas.map((a) => a.nombre).toList();
      expect(nombresA, isNot(equals(nombresB)));
    });

    test('las 5 asignaturas cumplen límites de Firestore y no repiten nombre', () {
      final datos = GeneradorDatosPrueba(semilla: 42, ahora: fechaFija).generar();

      expect(datos.asignaturas.length, 5);
      final nombresNormalizados = <String>{};

      for (var i = 0; i < datos.asignaturas.length; i++) {
        final a = datos.asignaturas[i];
        expect(a.id, 'tmp-$i');
        expect(a.nombre.length, inInclusiveRange(3, 100));
        expect(a.docente.length, inInclusiveRange(1, 100));
        expect(a.semestre, inInclusiveRange(1, 9));

        final normalizado = GeneradorDatosPrueba.normalizarTexto(a.nombre);
        expect(
          nombresNormalizados.add(normalizado),
          isTrue,
          reason: 'Nombre duplicado detectado: ${a.nombre}',
        );
      }
    });

    test('las tareas cumplen límites, integridad referencial y cobertura temporal', () {
      final datos = GeneradorDatosPrueba(semilla: 42, ahora: fechaFija).generar();

      expect(datos.tareas.length, inInclusiveRange(12, 15));

      final idsAsignaturas = datos.asignaturas.map((a) => a.id).toSet();
      final prioridadesPresentes = <PrioridadTarea>{};
      var completadas = 0;
      var pendientes = 0;
      var vencidas = 0;
      var paraHoy = 0;
      var semanaActual = 0;
      var semanaSiguiente = 0;
      var conDescripcionVacia = 0;
      var conDescripcionLlena = 0;

      final hoyInicio = DateTime(fechaFija.year, fechaFija.month, fechaFija.day);
      final hoyFin = hoyInicio.add(const Duration(days: 1));

      // Lunes 30 de nov de 2026 al domingo 6 de dic de 2026
      final lunesActual =
          hoyInicio.subtract(Duration(days: hoyInicio.weekday - DateTime.monday));
      final domingoActualFin = lunesActual.add(const Duration(days: 7));

      // Lunes 7 de dic de 2026 al domingo 13 de dic de 2026
      final lunesSiguiente = domingoActualFin;
      final domingoSiguienteFin = lunesSiguiente.add(const Duration(days: 7));

      for (final t in datos.tareas) {
        expect(t.nombre.length, inInclusiveRange(1, 150));
        expect(t.descripcion.length, lessThanOrEqualTo(1000));
        expect(PrioridadTarea.values.contains(t.prioridad), isTrue);
        expect(idsAsignaturas.contains(t.asignaturaId), isTrue);

        prioridadesPresentes.add(t.prioridad);

        if (t.completada) {
          completadas++;
        } else {
          pendientes++;
        }

        if (t.descripcion.isEmpty) {
          conDescripcionVacia++;
        } else {
          conDescripcionLlena++;
        }

        if (t.fechaEntrega.isBefore(fechaFija)) {
          vencidas++;
        }

        if (!t.fechaEntrega.isBefore(hoyInicio) &&
            t.fechaEntrega.isBefore(hoyFin)) {
          paraHoy++;
        }

        if (!t.fechaEntrega.isBefore(lunesActual) &&
            t.fechaEntrega.isBefore(domingoActualFin)) {
          semanaActual++;
        }

        if (!t.fechaEntrega.isBefore(lunesSiguiente) &&
            t.fechaEntrega.isBefore(domingoSiguienteFin)) {
          semanaSiguiente++;
        }
      }

      expect(prioridadesPresentes, containsAll(PrioridadTarea.values));
      expect(completadas, greaterThanOrEqualTo(2));
      expect(pendientes, greaterThanOrEqualTo(1));
      expect(vencidas, greaterThanOrEqualTo(1));
      expect(paraHoy, greaterThanOrEqualTo(1));
      expect(semanaActual, greaterThanOrEqualTo(2));
      expect(semanaSiguiente, greaterThanOrEqualTo(2));
      expect(conDescripcionVacia, greaterThanOrEqualTo(1));
      expect(conDescripcionLlena, greaterThanOrEqualTo(1));
    });
  });
}