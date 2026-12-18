enum AutorMensaje {
  usuario,
  asistente,
}

class Mensaje {
  final String id;
  final String texto;
  final AutorMensaje autor;
  final DateTime fecha;

  const Mensaje({
    required this.id,
    required this.texto,
    required this.autor,
    required this.fecha,
  });

  bool get esUsuario => autor == AutorMensaje.usuario;

  factory Mensaje.fromMap(Map<String, dynamic> map, [String? documentId]) {
    final rawFecha = map['fecha'];
    // AJUSTE: el Timestamp de Firestore se manejará con su tipo real
    // al instalar cloud_firestore (igual que en Tarea)
    final DateTime fechaParsed = switch (rawFecha) {
      DateTime fecha => fecha,
      String texto => DateTime.parse(texto),
      _ => DateTime.now(),
    };

    return Mensaje(
      id: documentId ?? (map['id'] as String? ?? ''),
      texto: map['texto'] as String? ?? '',
      autor: AutorMensaje.values.firstWhere(
        (a) => a.name == map['autor'],
        orElse: () => AutorMensaje.asistente,
      ),
      fecha: fechaParsed,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'texto': texto,
      'autor': autor.name,
      'fecha': fecha.toIso8601String(),
    };
  }
}