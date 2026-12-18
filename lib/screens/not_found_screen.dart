import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, this.ruta});

  final String? ruta;

  @override
  Widget build(BuildContext context) {
    final sesionActiva = context.read<AuthProvider>().sesionActiva;

    return Scaffold(
      appBar: AppBar(title: const Text('Pantalla no disponible')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64),
              const SizedBox(height: 16),
              Text(
                'La ruta "${ruta ?? 'desconocida'}" no existe.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  sesionActiva ? '/inicio' : '/login',
                  (route) => false,
                ),
                child: const Text('Volver a una pantalla segura'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
