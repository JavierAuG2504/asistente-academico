import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'utils/app_routes.dart';

class AsistenteAcademicoApp extends StatelessWidget {
  const AsistenteAcademicoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Asistente Académico',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1565C0),
      ),
      // Sin home ni initialRoute: la ruta '/' decide la pantalla inicial.
      onGenerateRoute: (settings) =>
          AppRoutes.generar(settings, context.read<AuthProvider>()),
      onUnknownRoute: AppRoutes.noEncontrada,
    );
  }
}