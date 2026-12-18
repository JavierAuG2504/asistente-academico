enum PrioridadTarea {
  alta('Alta'),
  media('Media'),
  baja('Baja');

  final String etiqueta;
  const PrioridadTarea(this.etiqueta);
}

class Tarea {
  final String id;
  final String nombre;
  final String descripcion;
  final String asignaturaId;
  final DateTime fechaEntrega;
  final PrioridadTarea prioridad;
  final bool completada;

  const Tarea({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.asignaturaId,
    required this.fechaEntrega,
    this.prioridad = PrioridadTarea.media,
    this.completada = false,
  });

  /// Indica si la tarea no está terminada y su fecha límite ya pasó respecto al día actual.
  bool get estaVencida {
    if (completada) return false;
    final hoy = DateTime.now();
    final inicioHoy = DateTime(hoy.year, hoy.month, hoy.day);
    final soloFechaEntrega = DateTime(
      fechaEntrega.year,
      fechaEntrega.month,
      fechaEntrega.day,
    );
    return soloFechaEntrega.isBefore(inicioHoy);
  }

  factory Tarea.fromMap(Map<String, dynamic> map, [String? documentId]) {
    return Tarea(
      id: documentId ?? (map['id'] as String? ?? ''),
      nombre: map['nombre'] as String? ?? '',
      descripcion: map['descripcion'] as String? ?? '',
      asignaturaId: map['asignaturaId'] as String? ?? '',
      fechaEntrega: map['fechaEntrega'] is DateTime
          ? map['fechaEntrega'] as DateTime
          : DateTime.parse(map['fechaEntrega'] as String),
      prioridad: PrioridadTarea.values.firstWhere(
        (p) => p.name == map['prioridad'],
        orElse: () => PrioridadTarea.media,
      ),
      completada: map['completada'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'asignaturaId': asignaturaId,
      'fechaEntrega': fechaEntrega.toIso8601String(),
      'prioridad': prioridad.name,
      'completada': completada,
    };
  }

  Tarea copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    String? asignaturaId,
    DateTime? fechaEntrega,
    PrioridadTarea? prioridad,
    bool? completada,
  }) {
    return Tarea(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      asignaturaId: asignaturaId ?? this.asignaturaId,
      fechaEntrega: fechaEntrega ?? this.fechaEntrega,
      prioridad: prioridad ?? this.prioridad,
      completada: completada ?? this.completada,
    );
  }
}