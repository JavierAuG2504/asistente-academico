import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'providers/asignatura_provider.dart';
import 'providers/asistente_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/tarea_provider.dart';
import 'repositories/asignatura_repository.dart';
import 'repositories/tarea_repository.dart';
import 'services/auth_service.dart';
import 'services/cargador_datos_prueba.dart';
import 'services/database_service.dart';
import 'services/gemini_service.dart';

Future<void> main() async {
  // Firebase necesita que Flutter esté listo antes de inicializarse
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Una sola instancia de cada servicio y repositorio para toda la app
  final databaseService = DatabaseService();
  final asignaturaRepository = AsignaturaRepository(databaseService);
  final tareaRepository = TareaRepository(databaseService);
  final geminiService = GeminiService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),
        // Solo lo usa el botón de depuración de Perfil
        Provider<CargadorDatosPrueba>.value(
          value: CargadorDatosPrueba(asignaturaRepository, tareaRepository),
        ),
        // Asignaturas y tareas dependen del usuario que inició sesión.
        // lazy: false → cargan desde que hay sesión (CP12 necesita las tareas
        // ya cargadas para contar las ligadas a una asignatura)
        ChangeNotifierProxyProvider<AuthProvider, AsignaturaProvider>(
          lazy: false,
          create: (_) => AsignaturaProvider(asignaturaRepository),
          update: (_, auth, provider) {
            final actual = provider ?? AsignaturaProvider(asignaturaRepository);
            actual.actualizarUsuario(auth.uid);
            return actual;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, TareaProvider>(
          lazy: false,
          create: (_) => TareaProvider(tareaRepository),
          update: (_, auth, provider) {
            final actual = provider ?? TareaProvider(tareaRepository);
            actual.actualizarUsuario(auth.uid);
            return actual;
          },
        ),
        // El asistente recibe el usuario, sus asignaturas y sus tareas
        // para armar el contexto que se envía a Gemini
        ChangeNotifierProxyProvider3<AuthProvider, AsignaturaProvider,
            TareaProvider, AsistenteProvider>(
          create: (_) => AsistenteProvider(geminiService),
          update: (_, auth, asignaturas, tareas, provider) {
            final actual = provider ?? AsistenteProvider(geminiService);
            actual.actualizarContexto(
              uid: auth.uid,
              asignaturas: asignaturas.asignaturas,
              tareas: tareas.tareasOrdenadas,
            );
            return actual;
          },
        ),
      ],
      child: const AsistenteAcademicoApp(),
    ),
  );
}