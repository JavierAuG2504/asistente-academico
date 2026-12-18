import 'package:flutter/foundation.dart';

import '../models/asignatura.dart';
import '../models/tarea.dart';
import '../repositories/asignatura_repository.dart';
import '../repositories/tarea_repository.dart';
import '../utils/generador_datos_prueba.dart';

/// Resumen de la carga de datos de prueba.
class ResultadoCarga {
  final int asignaturasCreadas;
  final int tareasCreadas;
  final int asignaturasOmitidas;
  final int tareasOmitidas;

  const ResultadoCarga({
    required this.asignaturasCreadas,
    required this.tareasCreadas,
    required this.asignaturasOmitidas,
    required this.tareasOmitidas,
  });
}

/// Guarda [DatosPrueba] en Firestore: omite duplicadas y escribe
/// primero asignaturas y después tareas (exists() de las reglas).
class CargadorDatosPrueba {
  final AsignaturaRepository _asignaturaRepository;
  final TareaRepository _tareaRepository;

  // AJUSTE: sin internet el commit no termina nunca; se corta a los 20 s
  static const Duration _limiteEspera = Duration(seconds: 20);

   CargadorDatosPrueba(this._asignaturaRepository, this._tareaRepository);

  Future<ResultadoCarga> cargar(
    String uid,
    DatosPrueba datos,
    List<Asignatura> existentes,
  ) async {
    if (uid.trim().isEmpty) {
      throw Exception('Debes tener una sesión activa para generar datos.');
    }

    try {
      final nombresExistentes = existentes
          .map((a) => GeneradorDatosPrueba.normalizarTexto(a.nombre))
          .toSet();

      final asignaturasParaCrear = <Asignatura>[];
      final idsTemporalesAReales = <String, String>{};
      var asignaturasOmitidas = 0;

      for (final asignaturaTmp in datos.asignaturas) {
        final nombre = GeneradorDatosPrueba.normalizarTexto(asignaturaTmp.nombre);
        if (nombresExistentes.contains(nombre)) {
          asignaturasOmitidas++;
          continue;
        }
        nombresExistentes.add(nombre);

        final idReal = _asignaturaRepository.generarId(uid);
        idsTemporalesAReales[asignaturaTmp.id] = idReal;
        asignaturasParaCrear.add(asignaturaTmp.copyWith(id: idReal));
      }

      final tareasParaCrear = <Tarea>[];
      var tareasOmitidas = 0;

      for (final tareaTmp in datos.tareas) {
        final idReal = idsTemporalesAReales[tareaTmp.asignaturaId];
        if (idReal == null) {
          tareasOmitidas++;
          continue;
        }
        tareasParaCrear.add(tareaTmp.copyWith(asignaturaId: idReal));
      }

      // 1) Asignaturas: se espera la confirmación del servidor
      if (asignaturasParaCrear.isNotEmpty) {
        await _asignaturaRepository
            .crearVarias(uid, asignaturasParaCrear)
            .timeout(_limiteEspera);
      }

      // 2) Tareas: sus asignaturas ya existen en el servidor
      if (tareasParaCrear.isNotEmpty) {
        await _tareaRepository
            .crearVarias(uid, tareasParaCrear)
            .timeout(_limiteEspera);
      }

      return ResultadoCarga(
        asignaturasCreadas: asignaturasParaCrear.length,
        tareasCreadas: tareasParaCrear.length,
        asignaturasOmitidas: asignaturasOmitidas,
        tareasOmitidas: tareasOmitidas,
      );
    } catch (e, stackTrace) {
      debugPrint('Error al cargar datos de prueba: $e');
      debugPrintStack(stackTrace: stackTrace);
      throw Exception(
        'No se pudieron guardar los datos de prueba. '
        'Verifica tu conexión a internet e intenta de nuevo.',
      );
    }
  }
}