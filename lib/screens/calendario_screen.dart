import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/asignatura.dart';
import '../models/tarea.dart';
import '../providers/asignatura_provider.dart';
import '../providers/tarea_provider.dart';

class CalendarioScreen extends StatefulWidget {
  const CalendarioScreen({super.key});

  @override
  State<CalendarioScreen> createState() => _CalendarioScreenState();
}

class _CalendarioScreenState extends State<CalendarioScreen> {
  static const List<String> _mesesEspanol = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const List<String> _diasSemanaCortos = [
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];

  late DateTime _mesVisible;
  late DateTime _diaSeleccionado;

  @override
  void initState() {
    super.initState();
    final hoy = _normalizarFecha(DateTime.now());
    _mesVisible = DateTime(hoy.year, hoy.month, 1);
    _diaSeleccionado = hoy;
  }

  DateTime _normalizarFecha(DateTime fecha) =>
      DateTime(fecha.year, fecha.month, fecha.day);

  bool _esMismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _cambiarMes(int deltaMeses) {
    setState(() {
      _mesVisible = DateTime(_mesVisible.year, _mesVisible.month + deltaMeses, 1);
    });
  }

  void _irAHoy() {
    final hoy = _normalizarFecha(DateTime.now());
    setState(() {
      _mesVisible = DateTime(hoy.year, hoy.month, 1);
      _diaSeleccionado = hoy;
    });
  }

  String _tituloMesAnio(DateTime fecha) =>
      '${_mesesEspanol[fecha.month - 1]} ${fecha.year}';

  String _formatearFechaSeleccionada(DateTime fecha) =>
      '${fecha.day} de ${_mesesEspanol[fecha.month - 1].toLowerCase()} de ${fecha.year}';

  /// Genera la lista de celdas de la cuadrícula mensual (7 columnas: lunes a domingo).
  /// Incluye `null` para los espacios vacíos antes del día 1 y después del último día.
  List<DateTime?> _generarCeldasDelMes(DateTime primerDiaMes) {
    final diasEnMes = DateUtils.getDaysInMonth(
      primerDiaMes.year,
      primerDiaMes.month,
    );
    // DateTime.weekday: 1 = Lunes ... 7 = Domingo
    final espaciosIniciales = primerDiaMes.weekday - 1;
    final totalCeldasBase = espaciosIniciales + diasEnMes;
    final celdasTotales = ((totalCeldasBase + 6) ~/ 7) * 7;

    return List<DateTime?>.generate(celdasTotales, (index) {
      final numeroDia = index - espaciosIniciales + 1;
      if (numeroDia < 1 || numeroDia > diasEnMes) {
        return null;
      }
      return DateTime(primerDiaMes.year, primerDiaMes.month, numeroDia);
    });
  }

  // AJUSTE: mismos colores de prioridad que TareasScreen y la guía visual
  // (alta rojo, media ámbar, baja verde)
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hoy = _normalizarFecha(DateTime.now());

    final tareas = context.watch<TareaProvider>().tareasOrdenadas;
    final asignaturas = context.watch<AsignaturaProvider>().asignaturas;

    // Mapa auxiliar para resolver nombre y color de asignatura por ID
    final Map<String, Asignatura> mapaAsignaturas = {
      for (final a in asignaturas) a.id: a,
    };

    // Agrupar tareas por fecha normalizada para consulta rápida en cada celda
    final Map<DateTime, List<Tarea>> tareasPorDia = {};
    for (final tarea in tareas) {
      final claveDia = _normalizarFecha(tarea.fechaEntrega);
      tareasPorDia.putIfAbsent(claveDia, () => []).add(tarea);
    }

    final celdasMes = _generarCeldasDelMes(_mesVisible);
    final tareasDelDiaSeleccionado =
        tareasPorDia[_normalizarFecha(_diaSeleccionado)] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendario Académico'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: TextButton.icon(
              onPressed: _irAHoy,
              icon: const Icon(Icons.today, size: 18),
              label: const Text('Hoy'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. TARJETA DEL CALENDARIO MENSUAL
              Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      // Encabezado con navegación entre meses
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'Mes anterior',
                            onPressed: () => _cambiarMes(-1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text(
                            _tituloMesAnio(_mesVisible),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Mes siguiente',
                            onPressed: () => _cambiarMes(1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Fila de días de la semana (Lunes a Domingo)
                      Row(
                        children: _diasSemanaCortos.map((dia) {
                          return Expanded(
                            child: Center(
                              child: Text(
                                dia,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),

                      // Cuadrícula de días del mes
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: celdasMes.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 4,
                          crossAxisSpacing: 4,
                          childAspectRatio: 0.92,
                        ),
                        itemBuilder: (context, index) {
                          final fechaCelda = celdasMes[index];
                          if (fechaCelda == null) {
                            return const SizedBox.shrink();
                          }

                          final esHoy = _esMismoDia(fechaCelda, hoy);
                          final esSeleccionado =
                              _esMismoDia(fechaCelda, _diaSeleccionado);
                          final entregasDia = tareasPorDia[fechaCelda] ?? [];

                          // Estilos distintivos para hoy y día seleccionado usando colorScheme
                          Color? fondoCelda;
                          Color colorTexto = colorScheme.onSurface;
                          BoxBorder? bordeCelda;

                          if (esSeleccionado) {
                            fondoCelda = colorScheme.primary;
                            colorTexto = colorScheme.onPrimary;
                          } else if (esHoy) {
                            fondoCelda = colorScheme.primaryContainer;
                            colorTexto = colorScheme.onPrimaryContainer;
                            bordeCelda = Border.all(
                              color: colorScheme.primary,
                              width: 1.5,
                            );
                          }

                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              setState(() => _diaSeleccionado = fechaCelda);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: fondoCelda,
                                borderRadius: BorderRadius.circular(10),
                                border: bordeCelda,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '${fechaCelda.day}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: (esHoy || esSeleccionado)
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: colorTexto,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  // Puntos de color por tarea (máximo 3)
                                  SizedBox(
                                    height: 6,
                                    child: entregasDia.isEmpty
                                        ? null
                                        : Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: entregasDia
                                                .take(3)
                                                .map((tarea) {
                                              final asignatura =
                                                  mapaAsignaturas[
                                                      tarea.asignaturaId];
                                              final colorPunto = esSeleccionado
                                                  ? colorScheme.onPrimary
                                                  : (asignatura?.colorFlutter ??
                                                      colorScheme.primary);

                                              return Container(
                                                width: 5,
                                                height: 5,
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 1,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: colorPunto,
                                                  shape: BoxShape.circle,
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 2. ENCABEZADO DEL DÍA SELECCIONADO
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Entregas del ${_formatearFechaSeleccionada(_diaSeleccionado)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (tareasDelDiaSeleccionado.isNotEmpty)
                    Badge(
                      label: Text('${tareasDelDiaSeleccionado.length}'),
                      backgroundColor: colorScheme.primary,
                      textColor: colorScheme.onPrimary,
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // 3. LISTA DE TAREAS DEL DÍA SELECCIONADO
              if (tareasDelDiaSeleccionado.isEmpty)
                Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 28.0,
                      horizontal: 16.0,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_available_outlined,
                          size: 40,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No hay entregas programadas para este día.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: tareasDelDiaSeleccionado.length,
                  itemBuilder: (context, index) {
                    final tarea = tareasDelDiaSeleccionado[index];
                    final asignatura = mapaAsignaturas[tarea.asignaturaId];
                    final colorMateria =
                        asignatura?.colorFlutter ?? colorScheme.primary;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      child: ListTile(
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/nueva-tarea',
                            arguments: tarea,
                          );
                        },
                        leading: CircleAvatar(
                          backgroundColor:
                              colorMateria.withValues(alpha: 0.15),
                          child: Icon(
                            tarea.completada
                                ? Icons.check_circle
                                : Icons.assignment_outlined,
                            color: colorMateria,
                          ),
                        ),
                        title: Text(
                          tarea.nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration: tarea.completada
                                ? TextDecoration.lineThrough
                                : null,
                            color: tarea.completada
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                asignatura?.nombre ?? 'Sin asignatura',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                '• Prioridad ${tarea.prioridad.etiqueta}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: _colorPrioridad(
                                    tarea.prioridad,
                                    colorScheme,
                                  ),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}