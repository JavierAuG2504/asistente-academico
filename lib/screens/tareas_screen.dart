import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/asignatura.dart';
import '../models/tarea.dart';
import '../providers/asignatura_provider.dart';
import '../providers/tarea_provider.dart';

class TareasScreen extends StatelessWidget {
  const TareasScreen({super.key});

  String _formatearFecha(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  Color _colorPrioridad(PrioridadTarea prioridad, ColorScheme scheme) {
    switch (prioridad) {
      case PrioridadTarea.alta:
        return scheme.error;
      case PrioridadTarea.media:
        return Colors.orange.shade800;
      case PrioridadTarea.baja:
        return Colors.green.shade700;
    }
  }

  Future<void> _confirmarEliminar(BuildContext context, Tarea tarea) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: Colors.red),
        title: const Text('Eliminar tarea'),
        content: Text('¿Deseas eliminar "${tarea.nombre}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true && context.mounted) {
      context.read<TareaProvider>().eliminarTarea(tarea.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tarea eliminada.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tareas = context.watch<TareaProvider>().tareasOrdenadas;
    final asignaturas = context.watch<AsignaturaProvider>().asignaturas;

    // Mapa auxiliar para buscar datos de la asignatura en O(1)
    final Map<String, Asignatura> mapaAsignaturas = {
      for (final a in asignaturas) a.id: a,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Actividades Académicas'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Badge(
                label: Text('${context.watch<TareaProvider>().totalPendientes}'),
                child: const Icon(Icons.pending_actions_outlined),
              ),
            ),
          ),
        ],
      ),
      body: tareas.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.task_alt, size: 60, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      'No tienes tareas registradas.\nPresiona "Nueva Tarea" para agregar una.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: tareas.length,
              itemBuilder: (context, index) {
                final tarea = tareas[index];
                final asignatura = mapaAsignaturas[tarea.asignaturaId];
                final vencida = tarea.estaVencida;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  color: vencida
                      ? theme.colorScheme.errorContainer.withValues(alpha: 0.45)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: vencida
                        ? BorderSide(color: theme.colorScheme.error, width: 1.2)
                        : BorderSide.none,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    onTap: () {
                      // Navega a /nueva-tarea enviando la Tarea como argumento para editarla
                      Navigator.pushNamed(
                        context,
                        '/nueva-tarea',
                        arguments: tarea,
                      );
                    },
                    leading: Checkbox(
                      value: tarea.completada,
                      onChanged: (_) => context
                          .read<TareaProvider>()
                          .alternarCompletada(tarea.id),
                    ),
                    title: Text(
                      tarea.nombre,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: tarea.completada
                            ? TextDecoration.lineThrough
                            : null,
                        color: vencida ? theme.colorScheme.error : null,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (tarea.descripcion.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            tarea.descripcion,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Etiqueta de Asignatura
                            Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: CircleAvatar(
                                backgroundColor: asignatura?.colorFlutter ??
                                    theme.colorScheme.primary,
                              ),
                              label: Text(
                                asignatura?.nombre ?? 'Sin asignatura',
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                            // Fecha de entrega (en rojo si está vencida)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.event,
                                  size: 14,
                                  color: vencida
                                      ? theme.colorScheme.error
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  vencida
                                      ? 'Vencida (${_formatearFecha(tarea.fechaEntrega)})'
                                      : _formatearFecha(tarea.fechaEntrega),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: vencida
                                        ? theme.colorScheme.error
                                        : theme.colorScheme.onSurfaceVariant,
                                    fontWeight: vencida
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                            // Indicador de prioridad
                            Text(
                              '• ${tarea.prioridad.etiqueta}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: _colorPrioridad(
                                  tarea.prioridad,
                                  theme.colorScheme,
                                ),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Editar',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => Navigator.pushNamed(
                            context,
                            '/nueva-tarea',
                            arguments: tarea,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Eliminar',
                          icon: Icon(
                            Icons.delete_outline,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () => _confirmarEliminar(context, tarea),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/nueva-tarea'),
        icon: const Icon(Icons.add),
        label: const Text('Nueva Tarea'),
      ),
    );
  }
}