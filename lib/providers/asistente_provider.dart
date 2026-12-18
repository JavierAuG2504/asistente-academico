import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/asignatura.dart';
import '../models/mensaje.dart';
import '../models/tarea.dart';
import '../services/gemini_service.dart';
import '../utils/contexto_academico.dart';

class AsistenteProvider extends ChangeNotifier {
  static const int limiteConsultasDiarias = 20;
  static const String _idBienvenida = 'bienvenida';
  static const String _prefijoSistema = 'sistema_';
  static const String _sufijoRespuesta = '_ia';

  final ServicioIA _servicioIA;

  AsistenteProvider(this._servicioIA) {
    _mensajes.add(_crearMensajeBienvenida());
  }

  final List<Mensaje> _mensajes = [];
  bool _cargando = false;
  int _consultasHoy = 0;
  DateTime _fechaContador = _soloFecha(DateTime.now());

  String? _uidActual;
  List<Asignatura> _asignaturas = const [];
  List<Tarea> _tareas = const [];
  bool _desechado = false;

  UnmodifiableListView<Mensaje> get mensajes => UnmodifiableListView(_mensajes);
  bool get cargando => _cargando;

  int get consultasHoy {
    _verificarReinicioDiario();
    return _consultasHoy;
  }

  int get consultasRestantes =>
      (limiteConsultasDiarias - consultasHoy).clamp(0, limiteConsultasDiarias);

  static DateTime _soloFecha(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static Mensaje _crearMensajeBienvenida() {
    return Mensaje(
      id: _idBienvenida,
      texto:
          '¡Hola! Soy tu Asistente Académico. Puedo ayudarte a armar un plan de estudio, dividir un proyecto en pasos o revisar tus entregas pendientes. ¿En qué trabajamos hoy?',
      autor: AutorMensaje.asistente,
      fecha: DateTime.now(),
    );
  }

  void _notificarSeguro() {
    if (!_desechado) {
      notifyListeners();
    }
  }

  void _verificarReinicioDiario() {
    final hoy = _soloFecha(DateTime.now());
    if (hoy != _fechaContador) {
      _fechaContador = hoy;
      _consultasHoy = 0;
    }
  }

  /// Recibe los datos del ProxyProvider3. Si cambia el usuario
  /// (inicio o cierre de sesión), reinicia la conversación y el contador.
  void actualizarContexto({
    required String? uid,
    required List<Asignatura> asignaturas,
    required List<Tarea> tareas,
  }) {
    _asignaturas = List<Asignatura>.unmodifiable(asignaturas);
    _tareas = List<Tarea>.unmodifiable(tareas);

    if (_uidActual != uid) {
      _uidActual = uid;
      _cargando = false;
      _consultasHoy = 0;
      _fechaContador = _soloFecha(DateTime.now());
      _mensajes
        ..clear()
        ..add(_crearMensajeBienvenida());

      // Se llama durante el build del ProxyProvider: se avisa después
      scheduleMicrotask(_notificarSeguro);
    }
  }

  /// AJUSTE: solo pares completos (pregunta del usuario seguida de una
  /// respuesta exitosa de la IA). Excluye la bienvenida, los avisos de límite,
  /// los errores y las preguntas que no obtuvieron respuesta.
  List<Mensaje> _construirHistorialConversacion() {
    final pares = <Mensaje>[];
    for (var i = 0; i < _mensajes.length - 1; i++) {
      final actual = _mensajes[i];
      final siguiente = _mensajes[i + 1];
      if (actual.esUsuario &&
          !siguiente.esUsuario &&
          siguiente.id.endsWith(_sufijoRespuesta)) {
        pares
          ..add(actual)
          ..add(siguiente);
      }
    }
    if (pares.length <= 10) return pares;
    return pares.sublist(pares.length - 10);
  }

  Future<void> enviarMensaje(String texto) async {
    final limpio = texto.trim();
    if (limpio.isEmpty || _cargando) return;

    _verificarReinicioDiario();

    // El historial se toma antes de agregar la pregunta nueva
    final historialPrevio = _construirHistorialConversacion();

    _mensajes.add(
      Mensaje(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        texto: limpio,
        autor: AutorMensaje.usuario,
        fecha: DateTime.now(),
      ),
    );
    _notificarSeguro();

    if (_consultasHoy >= limiteConsultasDiarias) {
      _mensajes.add(
        Mensaje(
          id: '$_prefijoSistema${DateTime.now().microsecondsSinceEpoch}_limite',
          texto:
              'Has alcanzado el límite de $limiteConsultasDiarias consultas por hoy. El contador se reiniciará automáticamente mañana.',
          autor: AutorMensaje.asistente,
          fecha: DateTime.now(),
        ),
      );
      _notificarSeguro();
      return;
    }

    _cargando = true;
    _notificarSeguro();

    try {
      final respuesta = await _obtenerRespuesta(limpio, historialPrevio);

      // Solo se cuenta la consulta si Gemini respondió
      _consultasHoy++;
      _mensajes.add(
        Mensaje(
          id: '${DateTime.now().microsecondsSinceEpoch}$_sufijoRespuesta',
          texto: respuesta,
          autor: AutorMensaje.asistente,
          fecha: DateTime.now(),
        ),
      );
    } on ErrorAsistente catch (e) {
      _mensajes.add(
        Mensaje(
          id: '$_prefijoSistema${DateTime.now().microsecondsSinceEpoch}_err',
          texto: e.mensaje,
          autor: AutorMensaje.asistente,
          fecha: DateTime.now(),
        ),
      );
    } catch (_) {
      _mensajes.add(
        Mensaje(
          id: '$_prefijoSistema${DateTime.now().microsecondsSinceEpoch}_err',
          texto:
              'Ocurrió un problema al procesar tu consulta. Intenta nuevamente en un momento.',
          autor: AutorMensaje.asistente,
          fecha: DateTime.now(),
        ),
      );
    } finally {
      _cargando = false;
      _notificarSeguro();
    }
  }

  Future<String> _obtenerRespuesta(
    String texto,
    List<Mensaje> historial,
  ) async {
    final contexto = construirContextoAcademico(
      asignaturas: _asignaturas,
      tareas: _tareas,
      ahora: DateTime.now(),
    );

    return _servicioIA.responder(
      pregunta: texto,
      contexto: contexto,
      historial: historial,
    );
  }

  @override
  void dispose() {
    _desechado = true;
    super.dispose();
  }
}