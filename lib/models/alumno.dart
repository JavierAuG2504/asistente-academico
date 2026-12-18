enum RolUsuario {
  estudiante('Estudiante'),
  docente('Docente');

  final String etiqueta;
  const RolUsuario(this.etiqueta);
}

class Alumno {
  final String _id; // UID proveniente de Firebase Auth
  final String _nombre;
  final String _correo;
  final String _carrera;
  final int _semestre;
  final RolUsuario _rol;

  Alumno({
    required String id,
    required String nombre,
    required String correo,
    required String carrera,
        required this._semestre,
    this._rol = RolUsuario.estudiante,
  })  : _id = id.trim(),
        _nombre = nombre.trim(),
        _correo = correo.trim().toLowerCase(),
        _carrera = carrera.trim() {
    _validar();
  }

  // Getters públicos de solo lectura
  String get id => _id;
  String get nombre => _nombre;
  String get correo => _correo;
  String get carrera => _carrera;
  int get semestre => _semestre;
  RolUsuario get rol => _rol;

  bool get esDocente => _rol == RolUsuario.docente;

  /// Validaciones de integridad de datos
  void _validar() {
    if (_id.isEmpty) {
      throw ArgumentError('El UID del alumno no puede estar vacío.');
    }
    if (_nombre.isEmpty) {
      throw ArgumentError('El nombre del alumno es obligatorio.');
    }
    if (!esCorreoValido(_correo)) {
      throw FormatException('El correo electrónico no tiene un formato válido: $_correo');
    }
    if (_carrera.isEmpty) {
      throw ArgumentError('La carrera es obligatoria.');
    }
    if (_semestre < 1 || _semestre > 9) {
      throw RangeError.range(_semestre, 1, 9, 'semestre', 'El semestre debe ser un entero del 1 al 9.');
    }
  }

  /// Helper estático reutilizable en los TextFormField de /registro y /perfil
  static bool esCorreoValido(String correo) {
    final regex = RegExp(r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,}$');
    return regex.hasMatch(correo.trim());
  }

  /// Convierte el objeto a un mapa primitivo compatible con Cloud Firestore
  Map<String, dynamic> toMap() {
    return {
      'nombre': _nombre,
      'correo': _correo,
      'carrera': _carrera,
      'semestre': _semestre,
      'rol': _rol.name, // Serializa como 'estudiante' o 'docente'
    };
  }

  /// Reconstruye una instancia desde un mapa de Firestore o almacenamiento local
  factory Alumno.fromMap(Map<String, dynamic> map, [String? documentId]) {
    final semestreLeido = (map['semestre'] as num?)?.toInt() ?? 1;

    return Alumno(
      id: documentId ?? (map['id'] as String? ?? ''),
      nombre: map['nombre'] as String? ?? 'Sin nombre',
      correo: map['correo'] as String? ?? 'sin_correo@dominio.com',
      carrera: map['carrera'] as String? ?? 'Sin carrera',
      semestre: semestreLeido.clamp(1, 9),
      rol: RolUsuario.values.firstWhere(
        (r) => r.name == map['rol'],
        orElse: () => RolUsuario.estudiante,
      ),
    );
  }

  Alumno copyWith({
    String? id,
    String? nombre,
    String? correo,
    String? carrera,
    int? semestre,
    RolUsuario? rol,
  }) {
    return Alumno(
      id: id ?? _id,
      nombre: nombre ?? _nombre,
      correo: correo ?? _correo,
      carrera: carrera ?? _carrera,
      semestre: semestre ?? _semestre,
      rol: rol ?? _rol,
    );
  }

  @override
  String toString() =>
      'Alumno(id: $_id, nombre: $_nombre, correo: $_correo, carrera: $_carrera, semestre: $_semestre, rol: ${_rol.name})';
}