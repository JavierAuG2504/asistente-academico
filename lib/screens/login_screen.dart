import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/alumno.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _correoController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _ocultarPassword = true;
  bool _cargando = false;

  @override
  void dispose() {
    _correoController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

    Future<void> _manejarInicioSesion() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _cargando = true);

    try {
      await context.read<AuthProvider>().iniciarSesion(
            _correoController.text.trim(),
            _passwordController.text,
          );

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/inicio', (route) => false);
    } on AuthException catch (e) {
      _mostrarMensaje(e.mensaje);
    } catch (_) {
      _mostrarMensaje('No se pudo iniciar sesión. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  // Envía el enlace de recuperación al correo escrito en el formulario
  Future<void> _mostrarAvisoRecuperacion() async {
    final correo = _correoController.text.trim();
    if (!Alumno.esCorreoValido(correo)) {
      _mostrarMensaje('Escribe tu correo arriba para recuperar tu contraseña.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _cargando = true);

    try {
      await context.read<AuthProvider>().enviarRecuperacion(correo);
      // AJUSTE: Firebase no revela si el correo existe, así que el aviso es condicional
      _mostrarMensaje(
        'Si $correo está registrado, recibirás un enlace para restablecer tu contraseña.',
      );
    } on AuthException catch (e) {
      _mostrarMensaje(e.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _mostrarMensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Colores del tema de la app (semilla 0xFF1565C0 definida en app.dart)
    final colores = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 20.0,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40.0,
                ),
                child: Center(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Encabezado con identidad de la app
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: colores.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.school,
                              size: 56,
                              color: colores.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Asistente Académico',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colores.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Organiza tus materias, tareas y fechas de entrega',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colores.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // 2. Campo de correo
                        TextFormField(
                          controller: _correoController,
                          enabled: !_cargando,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            hintText: 'estudiante@universidad.edu.mx',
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

                        // 3. Campo de contraseña con botón para mostrarla u ocultarla
                        TextFormField(
                          controller: _passwordController,
                          enabled: !_cargando,
                          obscureText: _ocultarPassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _manejarInicioSesion(),
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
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

                        // 4. Enlace "¿Olvidaste tu contraseña?"
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed:
                                _cargando ? null : _mostrarAvisoRecuperacion,
                            child: const Text('¿Olvidaste tu contraseña?'),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 5. Botón principal "Ingresar"
                        FilledButton(
                          onPressed: _cargando ? null : _manejarInicioSesion,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: _cargando
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: colores.onPrimary,
                                  ),
                                )
                              : const Text(
                                  'Ingresar',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 20),

                        // 6. Enlace "Crear cuenta" hacia /registro
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '¿Aún no tienes cuenta?',
                              style: theme.textTheme.bodyMedium,
                            ),
                            TextButton(
                              onPressed: _cargando
                                  ? null
                                  : () => Navigator.pushNamed(
                                        context,
                                        '/registro',
                                      ),
                              child: const Text(
                                'Crear cuenta',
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