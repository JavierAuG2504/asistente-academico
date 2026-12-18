import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/tarea.dart';
import '../repositories/tarea_repository.dart';

class TareaProvider extends ChangeNotifier {
  final TareaRepository _repository;

  TareaProvider(this._repository);

  StreamSubscription<List<Tarea>>? _subscription;
  String? _uidActual;
  bool _desechado = false;

  List<Tarea> _tareas = [];
  bool _cargando = false;
  String? _error;

  bool get cargando => _cargando;
  String? get error => _error;

  /// Tareas ordenadas por fecha de entrega
  UnmodifiableListView<Tarea> get tareasOrdenadas {
    final copia = List<Tarea>.from(_tareas)
      ..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));
    return UnmodifiableListView(copia);
  }

  int get totalPendientes => _tareas.where((t) => !t.completada).length;

  int contarPorAsignatura(String asignaturaId) =>
      _tareas.where((t) => t.asignaturaId == asignaturaId).length;

  DateTime _soloFecha(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  /// Hasta [cantidad] tareas no completadas con fecha de hoy en adelante
  List<Tarea> proximasPendientes(int cantidad) {
    final hoy = _soloFecha(DateTime.now());
    return tareasOrdenadas
        .where((t) => !t.completada && !_soloFecha(t.fechaEntrega).isBefore(hoy))
        .take(cantidad)
        .toList();
  }

  /// Pendientes con entrega desde hoy hasta el domingo de esta semana
  int get entregasEstaSemana {
    final hoy = _soloFecha(DateTime.now());
    // weekday: 1 = lunes ... 7 = domingo
    final domingo = hoy.add(Duration(days: DateTime.sunday - hoy.weekday));
    return _tareas.where((t) {
      if (t.completada) return false;
      final fecha = _soloFecha(t.fechaEntrega);
      return !fecha.isBefore(hoy) && !fecha.isAfter(domingo);
    }).length;
  }

  /// Cambia al usuario de la sesión y escucha usuarios/{uid}/tareas
  void actualizarUsuario(String? uid) {
    if (_uidActual == uid) return;

    _uidActual = uid;
    _subscription?.cancel();
    _subscription = null;
    _tareas = [];
    _error = null;
    _cargando = uid != null && uid.isNotEmpty;

    // Se llama mientras Flutter dibuja (ProxyProvider): se avisa después
    _notificarDespues();

    if (uid == null || uid.isEmpty) return;

    _subscription = _repository.observar(uid).listen(
      (lista) {
        _tareas = lista;
        _cargando = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object err) {
        debugPrint('Error al leer tareas: $err');
        _cargando = false;
        _error = 'No se pudieron cargar tus tareas. Revisa tu conexión.';
        notifyListeners();
      },
    );
  }

  Future<void> agregarTarea({
    required String nombre,
    required String descripcion,
    required String asignaturaId,
    required DateTime fechaEntrega,
    required PrioridadTarea prioridad,
  }) async {
    final uid = _uidActual;
    if (uid == null || uid.isEmpty) return;

    final nueva = Tarea(
      id: '', // Firestore asigna el id real del documento
      nombre: nombre.trim(),
      descripcion: descripcion.trim(),
      asignaturaId: asignaturaId,
      fechaEntrega: fechaEntrega,
      prioridad: prioridad,
      completada: false,
    );

    _enSegundoPlano(
      _repository.crear(uid, nueva),
      'No se pudo guardar la tarea en la nube.',
    );
  }

  Future<void> editarTarea(Tarea tareaActualizada) async {
    final uid = _uidActual;
    if (uid == null || uid.isEmpty) return;

    final limpia = tareaActualizada.copyWith(
      nombre: tareaActualizada.nombre.trim(),
      descripcion: tareaActualizada.descripcion.trim(),
    );

    _enSegundoPlano(
      _repository.actualizar(uid, limpia),
      'No se pudieron guardar los cambios de la tarea.',
    );
  }

  Future<void> alternarCompletada(String id) async {
    final uid = _uidActual;
    if (uid == null || uid.isEmpty) return;

    final index = _tareas.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final actualizada =
        _tareas[index].copyWith(completada: !_tareas[index].completada);

    // La casilla cambia al instante; Firestore confirma después
    _tareas = List.of(_tareas)..[index] = actualizada;
    notifyListeners();

    _enSegundoPlano(
      _repository.actualizar(uid, actualizada),
      'No se pudo actualizar el estado de la tarea.',
    );
  }

  Future<void> eliminarTarea(String id) async {
    final uid = _uidActual;
    if (uid == null || uid.isEmpty) return;

    // Se quita al instante: Dismissible lo exige en el mismo momento
    _tareas = _tareas.where((t) => t.id != id).toList();
    notifyListeners();

    _enSegundoPlano(
      _repository.eliminar(uid, id),
      'No se pudo eliminar la tarea en la nube.',
    );
  }

  /// CP12: borra las tareas ligadas a una asignatura que se va a eliminar
  Future<void> eliminarPorAsignatura(String asignaturaId) async {
    final uid = _uidActual;
    if (uid == null || uid.isEmpty) return;

    _tareas = _tareas.where((t) => t.asignaturaId != asignaturaId).toList();
    notifyListeners();

    _enSegundoPlano(
      _repository.eliminarPorAsignatura(uid, asignaturaId),
      'No se pudieron eliminar las tareas de la asignatura.',
    );
  }

  /// Sin conexión el Future no termina hasta sincronizar; por eso no se espera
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