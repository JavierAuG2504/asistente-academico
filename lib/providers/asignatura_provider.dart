import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/asignatura.dart';
import '../repositories/asignatura_repository.dart';

class AsignaturaProvider extends ChangeNotifier {
  final AsignaturaRepository _repository;

  AsignaturaProvider(this._repository);

  StreamSubscription<List<Asignatura>>? _subscription;
  String? _uidActual;
  bool _desechado = false;

  List<Asignatura> _asignaturas = [];
  bool _cargando = false;
  String? _error;

  UnmodifiableListView<Asignatura> get asignaturas =>
      UnmodifiableListView(_asignaturas);
  int get totalAsignaturas => _asignaturas.length;
  bool get cargando => _cargando;
  String? get error => _error;

  /// Cambia al usuario de la sesión y escucha usuarios/{uid}/asignaturas
  void actualizarUsuario(String? uid) {
    if (_uidActual == uid) return;

    _uidActual = uid;
    _subscription?.cancel();
    _subscription = null;
    _asignaturas = [];
    _error = null;
    _cargando = uid != null && uid.isNotEmpty;

    // AJUSTE: este método se llama mientras Flutter dibuja (ProxyProvider);
    // avisar en ese momento provoca "markNeedsBuild() called during build"
    _notificarDespues();

    if (uid == null || uid.isEmpty) return;

    _subscription = _repository.observar(uid).listen(
      (lista) {
        _asignaturas = lista;
        _cargando = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object err) {
        // AJUSTE: mensaje en español; el detalle técnico solo en consola
        debugPrint('Error al leer asignaturas: $err');
        _cargando = false;
        _error = 'No se pudieron cargar tus asignaturas. Revisa tu conexión.';
        notifyListeners();
      },
    );
  }

    /// Minúsculas, sin acentos y con un solo espacio entre palabras
  String _normalizar(String texto) {
    const conAcento = 'áéíóúüñ';
    const sinAcento = 'aeiouun';
    var resultado =
        texto.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    for (var i = 0; i < conAcento.length; i++) {
      resultado = resultado.replaceAll(conAcento[i], sinAcento[i]);
    }
    return resultado;
  }

  bool _existeDuplicada({
    required String nombre,
    required int semestre,
    String? excluirId,
  }) {
    // AJUSTE: también detecta duplicados con acentos o espacios dobles
    final normalizado = _normalizar(nombre);
    return _asignaturas.any(
      (a) =>
          a.id != excluirId &&
          _normalizar(a.nombre) == normalizado &&
          a.semestre == semestre,
    );
  }

  /// Devuelve false si ya existe otra con el mismo nombre y semestre
  Future<bool> agregarAsignatura({
    required String nombre,
    required String docente,
    required int semestre,
    required int color,
  }) async {
    final uid = _uidActual;
    if (uid == null || uid.isEmpty) return false;
    if (_existeDuplicada(nombre: nombre, semestre: semestre)) return false;

    final nueva = Asignatura(
      id: '', // Firestore asigna el id real del documento
      nombre: nombre.trim(),
      docente: docente.trim().isEmpty ? 'Por asignar' : docente.trim(),
      semestre: semestre,
      color: color,
    );

    _enSegundoPlano(
      _repository.crear(uid, nueva),
      'No se pudo guardar la asignatura en la nube.',
    );
    return true;
  }

  /// Devuelve false si el nuevo nombre y semestre chocan con otra asignatura
  Future<bool> editarAsignatura(Asignatura asignatura) async {
    final uid = _uidActual;
    if (uid == null || uid.isEmpty) return false;
    if (_existeDuplicada(
      nombre: asignatura.nombre,
      semestre: asignatura.semestre,
      excluirId: asignatura.id,
    )) {
      return false;
    }

    final limpia = asignatura.copyWith(
      nombre: asignatura.nombre.trim(),
      docente: asignatura.docente.trim().isEmpty
          ? 'Por asignar'
          : asignatura.docente.trim(),
    );

    _enSegundoPlano(
      _repository.actualizar(uid, limpia),
      'No se pudo actualizar la asignatura en la nube.',
    );
    return true;
  }

   Future<void> eliminarAsignatura(String id) async {
    final uid = _uidActual;
    if (uid == null || uid.isEmpty) return;

    // AJUSTE: se quita de la lista al instante; Dismissible exige que el
    // elemento desaparezca en el mismo momento en que se desliza
    _asignaturas = _asignaturas.where((a) => a.id != id).toList();
    notifyListeners();

    _enSegundoPlano(
      _repository.eliminar(uid, id),
      'No se pudo eliminar la asignatura en la nube.',
    );
  }

  /// Sin conexión, Firestore aplica el cambio en caché y el Stream lo muestra,
  /// pero el Future no termina hasta sincronizar; por eso no se espera.
  void _enSegundoPlano(Future<void> escritura, String mensaje) {
    unawaited(
      escritura.catchError((Object err) {
        debugPrint('$mensaje $err');
        _error = mensaje;
        if (!_desechado) notifyListeners();
      }),
    );
  }

  void _notificarDespues() {
    scheduleMicrotask(() {
      if (!_desechado) notifyListeners();
    });
  }

  @override
  void dispose() {
    _desechado = true;
    _subscription?.cancel();
    super.dispose();
  }
}