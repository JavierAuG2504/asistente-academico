import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'package:flutter/foundation.dart';

import '../providers/asignatura_provider.dart';
import '../services/cargador_datos_prueba.dart';
import '../utils/generador_datos_prueba.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  bool _generandoDatos = false;

  Future<void> _cerrarSesion() async {
    // Con Firebase, cerrar sesión es asíncrono: se espera antes de navegar
    await context.read<AuthProvider>().cerrarSesion();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  void _mostrarMensaje(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _confirmarYGenerarDatosPrueba() async {
    if (_generandoDatos) return;

    final uid = context.read<AuthProvider>().uid;
    if (uid == null || uid.isEmpty) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.science_outlined),
        title: const Text('Generar datos de prueba'),
        content: const Text(
          'Se agregarán hasta 5 asignaturas y 14 tareas de ejemplo a tu cuenta. '
          'Las asignaturas que ya existan con el mismo nombre se omitirán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Generar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    // Se leen antes de esperar, mientras el context es válido
    final cargador = context.read<CargadorDatosPrueba>();
    final existentes = List.of(context.read<AsignaturaProvider>().asignaturas);

    setState(() => _generandoDatos = true);
    try {
      final datos = GeneradorDatosPrueba(ahora: DateTime.now()).generar();
      final resultado = await cargador.cargar(uid, datos, existentes);
      if (!mounted) return;
      _mostrarMensaje(
        'Se crearon ${resultado.asignaturasCreadas} asignaturas y '
        '${resultado.tareasCreadas} tareas; se omitieron '
        '${resultado.asignaturasOmitidas} ya existentes.',
      );
    } catch (e) {
      if (!mounted) return;
      _mostrarMensaje(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _generandoDatos = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              onPressed: _generandoDatos ? null : _cerrarSesion,
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
            // Solo existe en modo depuración; no se compila en el APK release
            if (kDebugMode) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _generandoDatos ? null : _confirmarYGenerarDatosPrueba,
                icon: _generandoDatos
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bug_report_outlined),
                label: Text(
                  _generandoDatos
                      ? 'Generando datos de prueba...'
                      : 'Generar datos de prueba',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}