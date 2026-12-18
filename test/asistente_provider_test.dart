import 'package:flutter_test/flutter_test.dart';
import 'package:asistente_academico/models/asignatura.dart';
import 'package:asistente_academico/models/mensaje.dart';
import 'package:asistente_academico/models/tarea.dart';
import 'package:asistente_academico/providers/asistente_provider.dart';
import 'package:asistente_academico/services/gemini_service.dart';

class FakeServicioIA implements ServicioIA {
  bool debeFallar = false;
  String respuestaSimulada = 'Respuesta simulada del asistente.';
  List<Mensaje> ultimoHistorialRecibido = [];
  String ultimoContextoRecibido = '';
  String ultimaPreguntaRecibida = '';

  @override
  Future<String> responder({
    required String pregunta,
    required String contexto,
    required List<Mensaje> historial,
  }) async {
    ultimaPreguntaRecibida = pregunta;
    ultimoContextoRecibido = contexto;
    ultimoHistorialRecibido = List<Mensaje>.from(historial);

    if (debeFallar) {
      throw const ErrorAsistente(
        'Sin conexión a internet. Verifica tu red e intenta de nuevo.',
      );
    }

    return respuestaSimulada;
  }
}

void main() {
  group('AsistenteProvider', () {
    test('agrega respuesta exitosa y descuenta una consulta diaria', () async {
      final fakeIA = FakeServicioIA()
        ..respuestaSimulada = 'Prioriza tu entrega de hoy.';
      final provider = AsistenteProvider(fakeIA);

      expect(provider.consultasRestantes, 20);
      expect(provider.mensajes.length, 1); // Solo bienvenida

      await provider.enviarMensaje('¿Qué entrego hoy?');

      expect(provider.consultasRestantes, 19);
      expect(provider.mensajes.length, 3);
      expect(provider.mensajes[1].texto, '¿Qué entrego hoy?');
      expect(provider.mensajes[1].esUsuario, isTrue);
      expect(provider.mensajes[2].texto, 'Prioriza tu entrega de hoy.');
      expect(provider.mensajes[2].esUsuario, isFalse);
    });

    test('si ocurre un error muestra el mensaje en español y no descuenta cuota',
        () async {
      final fakeIA = FakeServicioIA()..debeFallar = true;
      final provider = AsistenteProvider(fakeIA);

      await provider.enviarMensaje('Ayúdame con mi horario');

      expect(provider.consultasRestantes, 20);
      expect(provider.mensajes.length, 3);
      expect(
        provider.mensajes.last.texto,
        'Sin conexión a internet. Verifica tu red e intenta de nuevo.',
      );
    });

    test('el historial enviado a ServicioIA excluye la bienvenida y errores',
        () async {
      final fakeIA = FakeServicioIA();
      final provider = AsistenteProvider(fakeIA);

      // Primera pregunta exitosa
      fakeIA.respuestaSimulada = 'Primera respuesta.';
      await provider.enviarMensaje('Primera pregunta');
      expect(fakeIA.ultimoHistorialRecibido, isEmpty);

      // Segunda pregunta fallida (no debe contaminar el historial)
      fakeIA.debeFallar = true;
      await provider.enviarMensaje('Pregunta fallida');

      // Tercera pregunta exitosa
      fakeIA.debeFallar = false;
      fakeIA.respuestaSimulada = 'Segunda respuesta.';
      await provider.enviarMensaje('Segunda pregunta');

      final textosHistorial =
          fakeIA.ultimoHistorialRecibido.map((m) => m.texto).toList();
      expect(textosHistorial, contains('Primera pregunta'));
      expect(textosHistorial, contains('Primera respuesta.'));
      expect(
        textosHistorial.any((t) => t.contains('¡Hola! Soy tu Asistente Académico')),
        isFalse,
      );
      expect(
        textosHistorial.any((t) => t.contains('Sin conexión a internet')),
        isFalse,
      );
      // AJUSTE: la pregunta sin respuesta tampoco entra al historial
      expect(textosHistorial, isNot(contains('Pregunta fallida')));
    });

    test('al cambiar el uid se reinicia la conversación y el contador',
        () async {
      final fakeIA = FakeServicioIA();
      final provider = AsistenteProvider(fakeIA);

      provider.actualizarContexto(
        uid: 'usuario-1',
        asignaturas: const <Asignatura>[],
        tareas: const <Tarea>[],
      );

      await provider.enviarMensaje('Consulta del usuario 1');
      expect(provider.consultasRestantes, 19);
      expect(provider.mensajes.length, 3);

      // Cambio de usuario
      provider.actualizarContexto(
        uid: 'usuario-2',
        asignaturas: const <Asignatura>[],
        tareas: const <Tarea>[],
      );

      expect(provider.consultasRestantes, 20);
      expect(provider.mensajes.length, 1);
      expect(provider.mensajes.first.id, 'bienvenida');
    });
  });
}