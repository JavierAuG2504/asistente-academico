import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/alumno.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import 'package:flutter/services.dart';

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _correoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmarPasswordController = TextEditingController();
  final _carreraController = TextEditingController();

  int? _semestreSeleccionado;
  bool _ocultarPassword = true;
  bool _ocultarConfirmacion = true;
  bool _cargando = false;

  @override
  void dispose() {
    _nombreController.dispose();
    _correoController.dispose();
    _passwordController.dispose();
    _confirmarPasswordController.dispose();
    _carreraController.dispose();
    super.dispose();
  }

  Future<void> _manejarRegistro() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _cargando = true);

    try {
      // El modelo valida los datos; el id temporal se cambia por el uid de Firebase
      final nuevoAlumno = Alumno(
        id: 'temporal',
        nombre: _nombreController.text,
        correo: _correoController.text,
        carrera: _carreraController.text,
        semestre: _semestreSeleccionado!,
        rol: RolUsuario.estudiante,
      );

      await context.read<AuthProvider>().registrar(
            nuevoAlumno,
            _passwordController.text,
          );

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/inicio', (route) => false);
    } catch (e) {
      if (!mounted) return;
      // AJUSTE: se conserva el mensaje en español del Prompt 15 y se agrega AuthException
      final mensaje = switch (e) {
        AuthException(:final mensaje) => mensaje,
        ArgumentError(:final message) => '$message',
        FormatException(:final message) => message,
        _ => 'No se pudo crear la cuenta. Intenta de nuevo.',
      };
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(mensaje), behavior: SnackBarBehavior.floating),
        );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear cuenta'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16.0,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32.0,
                    maxWidth: 460,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Encabezado breve
                        Icon(
                          Icons.person_add_alt_1_outlined,
                          size: 44,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Registro de Estudiante',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Completa tus datos académicos para comenzar',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 1. Nombre completo
                        TextFormField(
                          controller: _nombreController,
                          inputFormatters: [LengthLimitingTextInputFormatter(120)],
                          enabled: !_cargando,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo *',
                            hintText: 'Ej. Javier Audelo Gallo',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (valor) {
                            if (valor == null || valor.trim().isEmpty) {
                              return 'El nombre completo es obligatorio';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // 2. Correo electrónico
                        TextFormField(
                          controller: _correoController,
                          inputFormatters: [LengthLimitingTextInputFormatter(150)],
                          enabled: !_cargando,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico *',
                            hintText: 'alumno@universidad.edu.mx',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (valor) {
                            if (valor == null || valor.trim().isEmpty) {
                              return 'El correo electrónico es obligatorio';
                            }
                            if (!Alumno.esCorreoValido(valor)) {
                              return 'Ingresa un correo electrónico válido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // 3. Contraseña
                        TextFormField(
                          controller: _passwordController,
                          enabled: !_cargando,
                          obscureText: _ocultarPassword,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            labelText: 'Contraseña *',
                            hintText: 'Mínimo 8 caracteres',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: _ocultarPassword
                                  ? 'Mostrar contraseña'
                                  : 'Ocultar contraseña',
                              icon: Icon(
                                _ocultarPassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(
                                  () => _ocultarPassword = !_ocultarPassword,
                                );
                              },
                            ),
                          ),
                          validator: (valor) {
                            if (valor == null || valor.isEmpty) {
                              return 'La contraseña es obligatoria';
                            }
                            if (valor.length < 8) {
                              return 'La contraseña debe tener al menos 8 caracteres';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // 4. Confirmar contraseña
                        TextFormField(
                          controller: _confirmarPasswordController,
                          enabled: !_cargando,
                          obscureText: _ocultarConfirmacion,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Confirmar contraseña *',
                            prefixIcon: const Icon(Icons.lock_reset_outlined),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: _ocultarConfirmacion
                                  ? 'Mostrar contraseña'
                                  : 'Ocultar contraseña',
                              icon: Icon(
                                _ocultarConfirmacion
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(
                                  () => _ocultarConfirmacion =
                                      !_ocultarConfirmacion,
                                );
                              },
                            ),
                          ),
                          validator: (valor) {
                            if (valor == null || valor.isEmpty) {
                              return 'Confirma tu contraseña';
                            }
                            if (valor != _passwordController.text) {
                              return 'Las contraseñas no coinciden';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // 5. Carrera
                        TextFormField(
                          controller: _carreraController,
                           inputFormatters: [LengthLimitingTextInputFormatter(120)],
                          enabled: !_cargando,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Carrera *',
                            hintText: 'Ej. Ingeniería en Sistemas Computacionales',
                            prefixIcon: Icon(Icons.school_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (valor) {
                            if (valor == null || valor.trim().isEmpty) {
                              return 'La carrera es obligatoria';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // 6. Semestre (1 al 9)
                        DropdownButtonFormField<int>(
                          initialValue: _semestreSeleccionado,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Semestre *',
                            prefixIcon: Icon(Icons.layers_outlined),
                            border: OutlineInputBorder(),
                          ),
                          items: List.generate(9, (index) {
                            final semestre = index + 1;
                            return DropdownMenuItem<int>(
                              value: semestre,
                              child: Text('$semestre° Semestre'),
                            );
                          }),
                          onChanged: _cargando
                              ? null
                              : (valor) {
                                  setState(() => _semestreSeleccionado = valor);
                                },
                          validator: (valor) {
                            if (valor == null) {
                              return 'Selecciona tu semestre actual';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),

                        // 7. Botón "Registrarme"
                        FilledButton(
                          onPressed: _cargando ? null : _manejarRegistro,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: _cargando
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: colorScheme.onPrimary,
                                  ),
                                )
                              : const Text(
                                  'Registrarme',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 16),

                        // 8. Enlace inferior para volver al login
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '¿Ya tienes cuenta?',
                              style: theme.textTheme.bodyMedium,
                            ),
                            TextButton(
                              onPressed: _cargando
                                  ? null
                                  : () => Navigator.pop(context),
                              child: const Text(
                                'Inicia sesión',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}