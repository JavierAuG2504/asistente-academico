import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tarea.dart';
import '../providers/asignatura_provider.dart';
import '../providers/tarea_provider.dart';
import 'package:flutter/services.dart';

class NuevaTareaScreen extends StatefulWidget {
  const NuevaTareaScreen({super.key});

  @override
  State<NuevaTareaScreen> createState() => _NuevaTareaScreenState();
}

class _NuevaTareaScreenState extends State<NuevaTareaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _fechaController = TextEditingController();

  Tarea? _tareaEnEdicion;
  bool _inicializado = false;

  String? _asignaturaId;
  DateTime? _fechaEntrega;
  PrioridadTarea _prioridad = PrioridadTarea.media;

  // Valores iniciales para detectar cambios sin guardar
  String _nombreInicial = '';
  String _descripcionInicial = '';
  String? _asignaturaInicial;
  DateTime? _fechaInicial;
  PrioridadTarea _prioridadInicial = PrioridadTarea.media;

  bool get _esEdicion => _tareaEnEdicion != null;

  bool get _hayCambiosSinGuardar {
    return _nombreController.text.trim() != _nombreInicial ||
        _descripcionController.text.trim() != _descripcionInicial ||
        _asignaturaId != _asignaturaInicial ||
        _fechaEntrega != _fechaInicial ||
        _prioridad != _prioridadInicial;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inicializado) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Tarea) {
      _tareaEnEdicion = args;
      _nombreController.text = args.nombre;
      _descripcionController.text = args.descripcion;
      _asignaturaId = args.asignaturaId;
      _fechaEntrega = args.fechaEntrega;
      _prioridad = args.prioridad;
      _fechaController.text = _formatearFecha(args.fechaEntrega);
    }

    // Guardar instantánea inicial para comparar cambios en PopScope
    _nombreInicial = _nombreController.text.trim();
    _descripcionInicial = _descripcionController.text.trim();
    _asignaturaInicial = _asignaturaId;
    _fechaInicial = _fechaEntrega;
    _prioridadInicial = _prioridad;

    _inicializado = true;
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _fechaController.dispose();
    super.dispose();
  }

  String _formatearFecha(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  DateTime _soloFecha(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  Future<void> _seleccionarFecha() async {
    final hoy = _soloFecha(DateTime.now());
    // Si editamos una tarea vencida, initialDate debe ser >= firstDate (hoy)
    final fechaBase = (_fechaEntrega != null && !_fechaEntrega!.isBefore(hoy))
        ? _fechaEntrega!
        : hoy;

    final seleccionada = await showDatePicker(
      context: context,
      initialDate: fechaBase,
      firstDate: hoy,
      lastDate: DateTime(hoy.year + 5),
      helpText: 'Selecciona la fecha de entrega',
    );

    if (seleccionada != null) {
      setState(() {
        _fechaEntrega = seleccionada;
        _fechaController.text = _formatearFecha(seleccionada);
      });
    }
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<TareaProvider>();

    if (_esEdicion) {
      final actualizada = _tareaEnEdicion!.copyWith(
        nombre: _nombreController.text.trim(),
        descripcion: _descripcionController.text.trim(),
        asignaturaId: _asignaturaId!,
        fechaEntrega: _fechaEntrega!,
        prioridad: _prioridad,
      );
      provider.editarTarea(actualizada);
    } else {
      provider.agregarTarea(
        nombre: _nombreController.text,
        descripcion: _descripcionController.text,
        asignaturaId: _asignaturaId!,
        fechaEntrega: _fechaEntrega!,
        prioridad: _prioridad,
      );
    }

    Navigator.pop(context);
  }

  Future<void> _manejarIntentoSalida(bool didPop) async {
    if (didPop) return;

    final salir = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
        title: const Text('Cambios sin guardar'),
        content: const Text(
          'Tienes modificaciones sin guardar. ¿Seguro que deseas salir y descartar los cambios?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Seguir editando'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );

    if (salir == true && mounted) {
      Navigator.pop(context);
    }
  }

   @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asignaturaProvider = context.watch<AsignaturaProvider>();
    final asignaturas = asignaturaProvider.asignaturas;

    // Mientras llegan las asignaturas de Firestore
    if (asignaturaProvider.cargando) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_esEdicion ? 'Editar Tarea' : 'Nueva Tarea'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Sin asignaturas no se puede ligar la tarea a una materia
    if (asignaturas.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_esEdicion ? 'Editar Tarea' : 'Nueva Tarea'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.school_outlined,
                    size: 64, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  'Primero registra una asignatura',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Cada tarea se liga a una materia. Registra al menos una para continuar.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/materias'),
                  icon: const Icon(Icons.add),
                  label: const Text('Ir a Asignaturas'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Verifica que el ID preseleccionado siga existiendo en AsignaturaProvider
    final asignaturaValida = asignaturas.any((a) => a.id == _asignaturaId)
        ? _asignaturaId
        : null;

    return PopScope(
      canPop: !_hayCambiosSinGuardar,
      onPopInvokedWithResult: (didPop, _) => _manejarIntentoSalida(didPop),
      child: Scaffold(
        appBar: AppBar(
          title: Text(_esEdicion ? 'Editar Tarea' : 'Nueva Tarea'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Nombre de la tarea (Obligatorio)
                TextFormField(
                  controller: _nombreController,
                  inputFormatters: [LengthLimitingTextInputFormatter(150)],
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la tarea *',
                    hintText: 'Ej. Ensayo sobre patrones de diseño',
                    prefixIcon: Icon(Icons.assignment_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (valor) {
                    if (valor == null || valor.trim().isEmpty) {
                      return 'El nombre de la tarea es obligatorio';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // 2. Descripción (Opcional)
                TextFormField(
                  controller: _descripcionController,
                                    maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    hintText: 'Instrucciones, formato de entrega o enlaces...',
                    prefixIcon: Icon(Icons.notes_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Asignatura desde AsignaturaProvider (Obligatorio)
                DropdownButtonFormField<String>(
                  // AJUSTE: la key hace que el campo tome el valor aunque las
                  // asignaturas lleguen de Firestore después de abrir la pantalla
                  key: ValueKey('asignatura-$asignaturaValida'),
                  initialValue: asignaturaValida,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Asignatura *',
                    prefixIcon: Icon(Icons.book_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: asignaturas.map((asignatura) {
                    return DropdownMenuItem<String>(
                      value: asignatura.id,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 6,
                            backgroundColor: asignatura.colorFlutter,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              asignatura.nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (valor) => setState(() => _asignaturaId = valor),
                  validator: (valor) {
                    if (valor == null || valor.isEmpty) {
                      return 'Debes seleccionar una asignatura';
                    }
                    return null;
                  },
                ),
                // AJUSTE: faltaba el espacio entre asignatura y fecha
                const SizedBox(height: 16),

                // 4. Fecha de entrega con DatePicker (Obligatoria y no pasada)
                TextFormField(
                  controller: _fechaController,
                  readOnly: true,
                  onTap: _seleccionarFecha,
                  decoration: const InputDecoration(
                    labelText: 'Fecha de entrega *',
                    hintText: 'DD/MM/AAAA',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (_) {
                    if (_fechaEntrega == null) {
                      return 'La fecha de entrega es obligatoria';
                    }
                    // CORRECCIÓN 2: al editar, se acepta la fecha original aunque ya haya pasado
                    if (_esEdicion && _fechaEntrega == _fechaInicial) {
                      return null;
                    }
                    final hoy = _soloFecha(DateTime.now());
                    if (_soloFecha(_fechaEntrega!).isBefore(hoy)) {
                      return 'La fecha de entrega no puede ser anterior a hoy';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // 5. Prioridad (Alta, Media, Baja)
                DropdownButtonFormField<PrioridadTarea>(
                  initialValue: _prioridad,
                  decoration: const InputDecoration(
                    labelText: 'Prioridad',
                    prefixIcon: Icon(Icons.flag_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: PrioridadTarea.values.map((prioridad) {
                    return DropdownMenuItem<PrioridadTarea>(
                      value: prioridad,
                      child: Text(prioridad.etiqueta),
                    );
                  }).toList(),
                  onChanged: (valor) {
                    if (valor != null) {
                      setState(() => _prioridad = valor);
                    }
                  },
                ),
                const SizedBox(height: 24),

                // Botón de guardado
                FilledButton.icon(
                  onPressed: _guardar,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: Icon(_esEdicion ? Icons.save_outlined : Icons.check),
                  label: Text(
                    _esEdicion ? 'Guardar Cambios' : 'Registrar Tarea',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}