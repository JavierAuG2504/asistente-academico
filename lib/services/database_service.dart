import 'package:cloud_firestore/cloud_firestore.dart';

/// Única capa que lee y escribe en Cloud Firestore.
/// No conoce los modelos: trabaja con rutas y mapas.
class DatabaseService {
  final FirebaseFirestore _firestore;

  DatabaseService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Escucha una colección en tiempo real; cada mapa incluye el id del documento
  Stream<List<Map<String, dynamic>>> escucharColeccion(
    String rutaColeccion, {
    String? ordenarPor,
    bool descendente = false,
  }) {
    Query<Map<String, dynamic>> query = _firestore.collection(rutaColeccion);

    if (ordenarPor != null && ordenarPor.isNotEmpty) {
      query = query.orderBy(ordenarPor, descending: descendente);
    }

    return query.snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => {...doc.data(), 'id': doc.id})
              .toList(),
        );
  }

  /// Crea un documento con id generado por Firestore (sin guardar el campo id)
  Future<String> crearDocumento(
    String rutaColeccion,
    Map<String, dynamic> datos,
  ) async {
    final datosLimpios = Map<String, dynamic>.from(datos)..remove('id');
    final docRef = await _firestore.collection(rutaColeccion).add(datosLimpios);
    return docRef.id;
  }

  /// Actualiza un documento existente (sin guardar el campo id)
  Future<void> actualizarDocumento(
    String rutaDocumento,
    Map<String, dynamic> datos,
  ) async {
    final datosLimpios = Map<String, dynamic>.from(datos)..remove('id');
    await _firestore.doc(rutaDocumento).update(datosLimpios);
  }

  Future<void> eliminarDocumento(String rutaDocumento) async {
    await _firestore.doc(rutaDocumento).delete();
  }

  /// Elimina en una sola escritura por lotes (WriteBatch) todos los documentos
  /// de una colección cuyo [campo] sea igual a [valor]
  Future<void> eliminarPorCampo(
    String rutaColeccion, {
    required String campo,
    required Object valor,
  }) async {
    final snapshot = await _firestore
        .collection(rutaColeccion)
        .where(campo, isEqualTo: valor)
        .get();

    if (snapshot.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
  /// Genera un ID único nuevo de Firestore para la colección indicada sin escribir aún.
  String generarId(String rutaColeccion) {
    return _firestore.collection(rutaColeccion).doc().id;
  }

  /// Escribe una lista de documentos con IDs preasignados en un solo WriteBatch
  /// y espera su confirmación (commit), omitiendo el campo 'id' en el cuerpo.
  Future<void> crearDocumentosEnLote(
    String rutaColeccion,
    Map<String, Map<String, dynamic>> documentosPorId,
  ) async {
    if (documentosPorId.isEmpty) return;

    final batch = _firestore.batch();
    final coleccion = _firestore.collection(rutaColeccion);

    documentosPorId.forEach((docId, datos) {
      final datosLimpios = Map<String, dynamic>.from(datos)..remove('id');
      batch.set(coleccion.doc(docId), datosLimpios);
    });

    await batch.commit();
  }
}