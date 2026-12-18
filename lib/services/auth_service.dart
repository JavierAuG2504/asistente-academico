import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/alumno.dart';

/// Error de autenticación con un mensaje listo para mostrar al usuario
class AuthException implements Exception {
  final String mensaje;
  const AuthException(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Único punto de la app que habla con Firebase Authentication
/// y con el perfil del alumno en Firestore (usuarios/{uid})
class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<User?> get cambiosDeSesion => _auth.authStateChanges();

  User? get usuarioActual => _auth.currentUser;

  Future<UserCredential> iniciarSesion(String correo, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: correo.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapearErrorFirebase(e));
    } catch (_) {
      throw const AuthException('Ocurrió un error inesperado al iniciar sesión.');
    }
  }

  Future<Alumno> registrar(Alumno alumno, String password) async {
    try {
      final credencial = await _auth.createUserWithEmailAndPassword(
        email: alumno.correo.trim(),
        password: password,
      );

      final user = credencial.user;
      if (user == null) {
        throw const AuthException('No se pudo crear la cuenta. Intenta de nuevo.');
      }

      final alumnoConUid = alumno.copyWith(id: user.uid);

      try {
        await _firestore
            .collection('usuarios')
            .doc(user.uid)
            .set(alumnoConUid.toMap());
      } on FirebaseException {
        // AJUSTE: si el perfil no se guardó, se borra la cuenta recién creada
        // para no dejarla a medias (sin perfil y con el correo ocupado)
        await user.delete();
        throw const AuthException(
          'No se pudo guardar tu perfil. Intenta registrarte de nuevo.',
        );
      }

      // AJUSTE: se quitó updateDisplayName; el nombre ya vive en Firestore
      return alumnoConUid;
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapearErrorFirebase(e));
    } catch (_) {
      throw const AuthException('Ocurrió un error inesperado al crear la cuenta.');
    }
  }

  Future<Alumno?> obtenerPerfil(String uid) async {
    try {
      final doc = await _firestore.collection('usuarios').doc(uid).get();
      final datos = doc.data();
      if (!doc.exists || datos == null) return null;
      return Alumno.fromMap(datos, doc.id);
    } catch (_) {
      return null;
    }
  }

  Future<void> enviarRecuperacion(String correo) async {
    try {
      await _auth.sendPasswordResetEmail(email: correo.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapearErrorFirebase(e));
    } catch (_) {
      throw const AuthException(
        'No se pudo enviar el correo de recuperación. Intenta más tarde.',
      );
    }
  }

  Future<void> cerrarSesion() => _auth.signOut();

  String _mapearErrorFirebase(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Correo o contraseña incorrectos.';
      case 'email-already-in-use':
        return 'Este correo ya está registrado. Intenta iniciar sesión.';
      case 'weak-password':
        return 'La contraseña es muy débil. Usa al menos 8 caracteres.';
      case 'invalid-email':
        return 'El formato del correo electrónico no es válido.';
      case 'network-request-failed':
        return 'Sin conexión a internet. Revisa tu red e intenta de nuevo.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos e intenta de nuevo.';
      case 'user-disabled':
        return 'Esta cuenta está deshabilitada.';
      default:
        // AJUSTE: sin el código técnico de Firebase en el mensaje
        return 'No se pudo completar la operación. Intenta de nuevo.';
    }
  }
}