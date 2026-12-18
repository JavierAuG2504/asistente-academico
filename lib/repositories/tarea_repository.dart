import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/tarea.dart';
import '../services/database_service.dart';

/// Conoce la ruta usuarios/{uid}/tareas y convierte mapas ↔ Tarea.
/// La fecha se guarda como Timestamp de Firestore; el modelo no depende de Firebase.
class TareaRepository {
  final DatabaseService _databaseService;

  TareaRepository(this._databaseService);

  String _rutaColeccion(String uid) => 'usuarios/$uid/tareas';

  String _rutaDocumento(String uid, String tareaId) =>
      'usuarios/$uid/tareas/$tareaId';

  Map<String, dynamic> _aMapaFirestore(Tarea tarea) {
    final mapa = tarea.toMap();
    // El modelo guarda la fecha como texto ISO; Firestore la recibe como Timestamp
    mapa['fechaEntrega'] = Timestamp.fromDate(tarea.fechaEntrega);
    return mapa;
  }

  Tarea _desdeMapaFirestore(Map<String, dynamic> mapa) {
    final copia = Map<String, dynamic>.from(mapa);
    final rawFecha = copia['fechaEntrega'];
    if (rawFecha is Timestamp) {
      copia['fechaEntrega'] = rawFecha.toDate();
    }
    return Tarea.fromMap(copia, copia['id'] as String?);
  }

  Stream<List<Tarea>> observar(String uid) {
    return _databaseService
        .escucharColeccion(_rutaColeccion(uid), ordenarPor: 'fechaEntrega')
        .map((mapas) => mapas.map(_desdeMapaFirestore).toList());
  }

  Future<void> crear(String uid, Tarea tarea) =>
      _databaseService.crearDocumento(_rutaColeccion(uid), _aMapaFirestore(tarea));

  Future<void> actualizar(String uid, Tarea tarea) =>
      _databaseService.actualizarDocumento(
        _rutaDocumento(uid, tarea.id),
        _aMapaFirestore(tarea),
      );

  Future<void> eliminar(String uid, String id) =>
      _databaseService.eliminarDocumento(_rutaDocumento(uid, id));

  Future<void> eliminarPorAsignatura(String uid, String asignaturaId) =>
      _databaseService.eliminarPorCampo(
        _rutaColeccion(uid),
        campo: 'asignaturaId',
        valor: asignaturaId,
      );
  /// Crea múltiples tareas en un solo WriteBatch convirtiendo fechaEntrega a Timestamp.
  Future<void> crearVarias(String uid, List<Tarea> tareas) async {
    if (tareas.isEmpty) return;

    final documentos = <String, Map<String, dynamic>>{
      for (final tarea in tareas)
        _databaseService.generarId(_rutaColeccion(uid)): _aMapaFirestore(tarea),
    };

    await _databaseService.crearDocumentosEnLote(
      _rutaColeccion(uid),
      documentos,
    );
  } 
}