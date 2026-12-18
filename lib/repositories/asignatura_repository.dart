import '../models/asignatura.dart';
import '../services/database_service.dart';

/// Conoce la ruta usuarios/{uid}/asignaturas y convierte mapas ↔ Asignatura
class AsignaturaRepository {
  final DatabaseService _databaseService;

  AsignaturaRepository(this._databaseService);

  String _rutaColeccion(String uid) => 'usuarios/$uid/asignaturas';

  String _rutaDocumento(String uid, String asignaturaId) =>
      'usuarios/$uid/asignaturas/$asignaturaId';

  Stream<List<Asignatura>> observar(String uid) {
    return _databaseService
        .escucharColeccion(_rutaColeccion(uid), ordenarPor: 'nombre')
        .map(
          (mapas) => mapas
              .map((mapa) => Asignatura.fromMap(mapa, mapa['id'] as String?))
              .toList(),
        );
  }

  Future<void> crear(String uid, Asignatura asignatura) =>
      _databaseService.crearDocumento(_rutaColeccion(uid), asignatura.toMap());

  Future<void> actualizar(String uid, Asignatura asignatura) =>
      _databaseService.actualizarDocumento(
        _rutaDocumento(uid, asignatura.id),
        asignatura.toMap(),
      );

  Future<void> eliminar(String uid, String id) =>
      _databaseService.eliminarDocumento(_rutaDocumento(uid, id));
      /// Reserva un ID nuevo de Firestore para una asignatura del usuario.
  String generarId(String uid) {
    return _databaseService.generarId(_rutaColeccion(uid));
  }

  /// Crea múltiples asignaturas con sus IDs propios en un solo WriteBatch.
  Future<void> crearVarias(String uid, List<Asignatura> asignaturas) async {
    if (asignaturas.isEmpty) return;

    final documentos = <String, Map<String, dynamic>>{
      for (final asignatura in asignaturas) asignatura.id: asignatura.toMap(),
    };

    await _databaseService.crearDocumentosEnLote(
      _rutaColeccion(uid),
      documentos,
    );
  }
}