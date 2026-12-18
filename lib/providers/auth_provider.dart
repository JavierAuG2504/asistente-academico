import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/alumno.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  StreamSubscription<User?>? _sesionSubscription;

  User? _usuario;
  Alumno? _perfil;

  AuthProvider(this._authService) {
    // Si Firebase conservó una sesión, las rutas la ven desde el primer frame
    _usuario = _authService.usuarioActual;
    if (_usuario != null) {
      _cargarPerfil(_usuario!.uid);
    }

    _sesionSubscription = _authService.cambiosDeSesion.listen((user) {
      _usuario = user;
      if (user == null) {
        _perfil = null;
        notifyListeners();
      } else {
        notifyListeners();
        _cargarPerfil(user.uid);
      }
    });
  }

  bool get sesionActiva => _usuario != null;
  String? get uid => _usuario?.uid;
  String? get correo => _usuario?.email ?? _perfil?.correo;
  Alumno? get perfil => _perfil;

  Future<void> _cargarPerfil(String uid) async {
    final cargado = await _authService.obtenerPerfil(uid);
    // AJUSTE: al registrarse, el listener puede buscar el perfil antes de que
    // exista en Firestore; solo se reemplaza si sí se encontró
    if (cargado != null && _usuario?.uid == uid) {
      _perfil = cargado;
      notifyListeners();
    }
  }

  Future<void> iniciarSesion(String correo, String password) async {
    final credencial = await _authService.iniciarSesion(correo, password);
    _usuario = credencial.user;
    if (_usuario != null) {
      await _cargarPerfil(_usuario!.uid);
    }
    notifyListeners();
  }

  Future<void> registrar(Alumno alumno, String password) async {
    final registrado = await _authService.registrar(alumno, password);
    _usuario = _authService.usuarioActual;
    _perfil = registrado;
    notifyListeners();
  }

  Future<void> enviarRecuperacion(String correo) =>
      _authService.enviarRecuperacion(correo);

  Future<void> cerrarSesion() async {
    await _authService.cerrarSesion();
    _usuario = null;
    _perfil = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sesionSubscription?.cancel();
    super.dispose();
  }
}