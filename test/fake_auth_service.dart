import 'dart:async';

import 'package:asistente_academico/models/alumno.dart';
import 'package:asistente_academico/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Servicio falso para las pruebas: no usa Firebase y empieza sin sesión
class FakeAuthService implements AuthService {
  final _controller = StreamController<User?>.broadcast();

  @override
  Stream<User?> get cambiosDeSesion => _controller.stream;

  @override
  User? get usuarioActual => null;

  @override
  Future<UserCredential> iniciarSesion(String correo, String password) async {
    throw const AuthException('Correo o contraseña incorrectos.');
  }

  @override
  Future<Alumno> registrar(Alumno alumno, String password) async =>
      alumno.copyWith(id: 'uid_de_prueba');

  @override
  Future<Alumno?> obtenerPerfil(String uid) async => null;

  @override
  Future<void> enviarRecuperacion(String correo) async {}

  @override
  Future<void> cerrarSesion() async => _controller.add(null);
}