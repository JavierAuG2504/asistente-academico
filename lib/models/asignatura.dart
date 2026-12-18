import 'package:flutter/material.dart';

class Asignatura {
  final String id;
  final String nombre;
  final String docente;
  final int semestre;
  final int color; // Valor ARGB entero (ej. 0xFF1565C0)

  const Asignatura({
    required this.id,
    required this.nombre,
    required this.docente,
    required this.semestre,
    required this.color,
  });

  Color get colorFlutter => Color(color);

  factory Asignatura.fromMap(Map<String, dynamic> map, [String? documentId]) {
    return Asignatura(
      id: documentId ?? (map['id'] as String? ?? ''),
      nombre: map['nombre'] as String? ?? '',
      docente: map['docente'] as String? ?? '',
      semestre: (map['semestre'] as num?)?.toInt() ?? 1,
      color: (map['color'] as num?)?.toInt() ?? 0xFF1565C0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'docente': docente,
      'semestre': semestre,
      'color': color,
    };
  }

  Asignatura copyWith({
    String? id,
    String? nombre,
    String? docente,
    int? semestre,
    int? color,
  }) {
    return Asignatura(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      docente: docente ?? this.docente,
      semestre: semestre ?? this.semestre,
      color: color ?? this.color,
    );
  }
}