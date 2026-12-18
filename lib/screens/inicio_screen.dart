import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/asignatura.dart';
import '../providers/asignatura_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/tarea_provider.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  final int _indiceSeleccionado = 0;

  static const List<String> _diasSemana = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  void _abrirModulo(String ruta) {
    Navigator.pushNamed(context, ruta);
  }

  String _textoEntregasSemana(int total) {
    if (total == 0) return 'No tienes entregas esta semana';
    if (total == 1) return 'Tienes 1 entrega esta semana';
    return 'Tienes $total entregas esta semana';
  }

  /// "Hoy", "Mañana", el día de la semana (hasta 6 días) o dd/MM
  String _fechaCorta(DateTime fecha) {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final objetivo = DateTime(fecha.year, fecha.month, fecha.day);
    final dias = objetivo.difference(hoy).inDays;

    if (dias == 0) return 'Hoy';
    if (dias == 1) return 'Mañana';
    if (dias > 1 && dias < 7) return _diasSemana[objetivo.weekday - 1];

    final dia = objetivo.day.toString().padLeft(2, '0');
    final mes = objetivo.month.toString().padLeft(2, '0');
    return '$dia/$mes';
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;

    // Primer nombre del perfil guardado en Firestore (usuarios/{uid})
    final perfil = context.watch<AuthProvider>().perfil;
    final nombre = perfil?.nombre.split(' ').first;

    // Resumen calculado con las tareas reales del alumno
    final tareaProvider = context.watch<TareaProvider>();
    final asignaturas = context.watch<AsignaturaProvider>().asignaturas;
    final Map<String, Asignatura> asignaturaPorId = {
      for (final a in asignaturas) a.id: a,
    };
    final proximas = tareaProvider.proximasPendientes(3);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistente Académico'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => _abrirModulo('/perfil'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(nombre == null ? 'Hola' : 'Hola, $nombre',
              style: textos.headlineSmall),
          const SizedBox(height: 4),
          Text(
            tareaProvider.cargando
                ? 'Revisando tus entregas…'
                : _textoEntregasSemana(tareaProvider.entregasEstaSemana),
            style: textos.bodyMedium,
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              _TarjetaModulo(
                icono: Icons.menu_book,
                titulo: 'Asignaturas',
                alTocar: () => _abrirModulo('/materias'),
              ),
              _TarjetaModulo(
                icono: Icons.checklist,
                titulo: 'Tareas',
                alTocar: () => _abrirModulo('/tareas'),
              ),
              _TarjetaModulo(
                icono: Icons.calendar_month,
                titulo: 'Calendario',
                alTocar: () => _abrirModulo('/calendario'),
              ),
              _TarjetaModulo(
                icono: Icons.auto_awesome,
                titulo: 'Asistente IA',
                alTocar: () => _abrirModulo('/asistente'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Próximas entregas', style: textos.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: tareaProvider.cargando
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : proximas.isEmpty
                    ? ListTile(
                        leading: Icon(
                          Icons.check_circle_outline,
                          color: colores.primary,
                        ),
                        title: const Text('No tienes entregas pendientes'),
                        subtitle: const Text('Toca + para registrar una tarea'),
                      )
                    : Column(
                        children: proximas.map((tarea) {
                          final asignatura = asignaturaPorId[tarea.asignaturaId];
                          return ListTile(
                            // Al tocar una entrega se abre para editarla
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/nueva-tarea',
                              arguments: tarea,
                            ),
                            leading: Icon(
                              Icons.assignment,
                              color: asignatura?.colorFlutter ?? colores.primary,
                            ),
                            title: Text(
                              tarea.nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(asignatura?.nombre ?? 'Sin asignatura'),
                            trailing: Text(_fechaCorta(tarea.fechaEntrega)),
                          );
                        }).toList(),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _abrirModulo('/nueva-tarea'),
        tooltip: 'Agregar tarea',
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceSeleccionado,
        onDestinationSelected: (indice) {
          const rutas = ['/inicio', '/materias', '/calendario', '/asistente'];
          if (indice != 0) _abrirModulo(rutas[indice]);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Materias'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Calendario'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), label: 'Asistente'),
        ],
      ),
    );
  }
}

class _TarjetaModulo extends StatelessWidget {
  const _TarjetaModulo({
    required this.icono,
    required this.titulo,
    required this.alTocar,
  });

  final IconData icono;
  final String titulo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: alTocar,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, size: 36, color: colores.primary),
            const SizedBox(height: 8),
            Text(titulo, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}