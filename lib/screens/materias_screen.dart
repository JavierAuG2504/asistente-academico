import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/asignatura.dart';
import '../providers/asignatura_provider.dart';
import '../providers/tarea_provider.dart';
import 'package:flutter/services.dart';

class MateriasScreen extends StatefulWidget {
  const MateriasScreen({super.key});

  @override
  State<MateriasScreen> createState() => _MateriasScreenState();
}

class _MateriasScreenState extends State<MateriasScreen> {
  static const int _colorPorDefecto = 0xFF1565C0;

  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _docenteController = TextEditingController();
  final _scrollController = ScrollController();

  int? _semestreSeleccionado;
  int _colorSeleccionado = _colorPorDefecto;

  // Asignatura que se está editando (null = modo registro)
  Asignatura? _asignaturaEnEdicion;
  bool get _esEdicion => _asignaturaEnEdicion != null;

  // Al cambiar, el selector de semestre se reconstruye con su nuevo valor
  int _versionFormulario = 0;

  static const List<int> _paletaColores = [
    0xFF1565C0, // Azul semilla
    0xFF00897B, // Verde azulado
    0xFF6A1B9A, // Púrpura
    0xFFEF6C00, // Naranja
    0xFFC62828, // Rojo
    0xFF2E7D32, // Verde bosque
  ];

  @override
  void dispose() {
    _nombreController.dispose();
    _docenteController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _mostrarMensaje(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating),
      );
  }

  /// Carga la asignatura en el formulario (HU05: editar asignatura)
  void _iniciarEdicion(Asignatura asignatura) {
    _formKey.currentState?.reset(); // quita errores de validación anteriores
    _nombreController.text = asignatura.nombre;
    _docenteController.text =
        asignatura.docente == 'Por asignar' ? '' : asignatura.docente;
    setState(() {
      _asignaturaEnEdicion = asignatura;
      _semestreSeleccionado = asignatura.semestre;
      _colorSeleccionado = asignatura.color;
      _versionFormulario++;
    });
    // El formulario está arriba de la lista: se sube para que se vea
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  void _limpiarFormulario() {
    _nombreController.clear();
    _docenteController.clear();
    setState(() {
      _asignaturaEnEdicion = null;
      _semestreSeleccionado = null;
      _colorSeleccionado = _colorPorDefecto;
      _versionFormulario++;
    });
    // El reset va después del redibujo para que el semestre quede vacío
    // (corrección de la Actividad 12)
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _formKey.currentState?.reset(),
    );
    FocusScope.of(context).unfocus();
  }

  Future<void> _guardarAsignatura() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<AsignaturaProvider>();
    final editando = _esEdicion;
    final bool exito;

    if (editando) {
      exito = await provider.editarAsignatura(
        _asignaturaEnEdicion!.copyWith(
          nombre: _nombreController.text,
          docente: _docenteController.text,
          semestre: _semestreSeleccionado,
          color: _colorSeleccionado,
        ),
      );
    } else {
      exito = await provider.agregarAsignatura(
        nombre: _nombreController.text,
        docente: _docenteController.text,
        semestre: _semestreSeleccionado!,
        color: _colorSeleccionado,
      );
    }

    if (!mounted) return;

    if (!exito) {
      _mostrarMensaje('Ya existe esa asignatura registrada en el mismo semestre.');
      return;
    }

    _limpiarFormulario();
    _mostrarMensaje(
      editando
          ? 'Asignatura actualizada correctamente.'
          : 'Asignatura agregada correctamente.',
    );
  }

    Future<bool> _confirmarEliminacion(Asignatura asignatura) async {
    final colores = Theme.of(context).colorScheme;
    // CP12: avisar si la asignatura tiene tareas ligadas
    final totalTareas =
        context.read<TareaProvider>().contarPorAsignatura(asignatura.id);

    var mensaje =
        '¿Estás seguro de que deseas eliminar "${asignatura.nombre}" (${asignatura.semestre}° semestre)?';
    if (totalTareas > 0) {
      mensaje += totalTareas == 1
          ? '\n\nTiene 1 tarea registrada que también se eliminará.'
          : '\n\nTiene $totalTareas tareas registradas que también se eliminarán.';
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.delete_outline, color: colores.error),
        title: const Text('Eliminar asignatura'),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colores.error,
              foregroundColor: colores.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    return confirmar ?? false;
  }


    void _eliminar(Asignatura asignatura) {
    final tareas = context.read<TareaProvider>();
    final totalTareas = tareas.contarPorAsignatura(asignatura.id);

    // CP12: primero sus tareas y luego la asignatura. Sin await: Dismissible
    // necesita que la tarjeta desaparezca en el mismo momento
    tareas.eliminarPorAsignatura(asignatura.id);
    context.read<AsignaturaProvider>().eliminarAsignatura(asignatura.id);

    if (_asignaturaEnEdicion?.id == asignatura.id) _limpiarFormulario();
    _mostrarMensaje(
      totalTareas == 0
          ? 'Asignatura "${asignatura.nombre}" eliminada.'
          : 'Asignatura "${asignatura.nombre}" eliminada junto con $totalTareas ${totalTareas == 1 ? 'tarea' : 'tareas'}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<AsignaturaProvider>();
    final asignaturas = provider.asignaturas;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asignaturas'),
        centerTitle: false,
      ),
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // 1. FORMULARIO DE REGISTRO / EDICIÓN
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _esEdicion
                              ? 'Editar asignatura'
                              : 'Registrar nueva asignatura',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Nombre de la asignatura (obligatorio)
                        TextFormField(
                          controller: _nombreController,
                          inputFormatters: [LengthLimitingTextInputFormatter(100)],
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de la asignatura *',
                            hintText: 'Ej. Ingeniería de Software',
                            prefixIcon: Icon(Icons.book_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (valor) {
                            if (valor == null || valor.trim().isEmpty) {
                              return 'El nombre de la asignatura es obligatorio';
                            }
                            if (valor.trim().length < 3) {
                              return 'Debe contener al menos 3 caracteres';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Docente (opcional)
                        TextFormField(
                          controller: _docenteController,
                          inputFormatters: [LengthLimitingTextInputFormatter(100)],
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Docente (opcional)',
                            hintText: 'Ej. Dr. Carlos Ruiz',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Semestre del 1 al 9 (obligatorio)
                        DropdownButtonFormField<int>(
                          key: ValueKey(_versionFormulario),
                          initialValue: _semestreSeleccionado,
                          decoration: const InputDecoration(
                            labelText: 'Semestre *',
                            prefixIcon: Icon(Icons.layers_outlined),
                            border: OutlineInputBorder(),
                          ),
                          items: List.generate(9, (index) {
                            final numeroSemestre = index + 1;
                            return DropdownMenuItem<int>(
                              value: numeroSemestre,
                              child: Text('$numeroSemestre° Semestre'),
                            );
                          }),
                          onChanged: (valor) {
                            setState(() => _semestreSeleccionado = valor);
                          },
                          validator: (valor) {
                            if (valor == null) {
                              return 'Selecciona un semestre del 1 al 9';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // Color identificador
                        Row(
                          children: [
                            Text('Color:', style: theme.textTheme.labelLarge),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                children: _paletaColores.map((hex) {
                                  final seleccionado = _colorSeleccionado == hex;
                                  return GestureDetector(
                                    onTap: () => setState(
                                      () => _colorSeleccionado = hex,
                                    ),
                                    child: CircleAvatar(
                                      radius: 15,
                                      backgroundColor: Color(hex),
                                      child: seleccionado
                                          ? const Icon(
                                              Icons.check,
                                              size: 16,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Botones: Cancelar solo aparece al editar
                        Row(
                          children: [
                            if (_esEdicion) ...[
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _limpiarFormulario,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                  icon: const Icon(Icons.close),
                                  label: const Text('Cancelar'),
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              flex: 2,
                              child: FilledButton.icon(
                                onPressed: _guardarAsignatura,
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                                icon: Icon(
                                  _esEdicion ? Icons.save_outlined : Icons.add,
                                ),
                                label: Text(
                                  _esEdicion
                                      ? 'Guardar cambios'
                                      : 'Agregar Asignatura',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 2. ENCABEZADO DEL LISTADO
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Materias registradas',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Badge(
                    label: Text('${asignaturas.length}'),
                    backgroundColor: theme.colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),

          // 3. LISTADO: cargando, vacío o con datos
          if (provider.cargando)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(),
                ),
              ),
            )
          else if (asignaturas.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        provider.error != null
                            ? Icons.cloud_off_outlined
                            : Icons.school_outlined,
                        size: 56,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        provider.error ??
                            'Aún no has registrado asignaturas.\nUsa el formulario superior para comenzar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: provider.error != null
                              ? theme.colorScheme.error
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            // Aviso si falló la sincronización de algún cambio
            if (provider.error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    provider.error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: asignaturas.length,
                itemBuilder: (context, index) {
                  final asignatura = asignaturas[index];
                  final enEdicion = _asignaturaEnEdicion?.id == asignatura.id;

                  return Dismissible(
                    key: ValueKey(asignatura.id),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (_) => _confirmarEliminacion(asignatura),
                    onDismissed: (_) => _eliminar(asignatura),
                    background: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.only(right: 20),
                      alignment: Alignment.centerRight,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.delete_forever,
                        color: theme.colorScheme.onError,
                      ),
                    ),
                    child: Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      // La tarjeta en edición se resalta
                      color: enEdicion
                          ? theme.colorScheme.primaryContainer
                          : null,
                      child: ListTile(
                        onTap: () => _iniciarEdicion(asignatura),
                        leading: CircleAvatar(
                          backgroundColor:
                              asignatura.colorFlutter.withValues(alpha: 0.15),
                          child: Icon(
                            Icons.menu_book,
                            color: asignatura.colorFlutter,
                          ),
                        ),
                        title: Text(
                          asignatura.nombre,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${asignatura.docente} • ${asignatura.semestre}° Semestre',
                        ),
                        trailing: IconButton(
                          tooltip: 'Eliminar asignatura',
                          icon: Icon(
                            Icons.delete_outline,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () async {
                            final confirmar =
                                await _confirmarEliminacion(asignatura);
                            if (confirmar && mounted) _eliminar(asignatura);
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}