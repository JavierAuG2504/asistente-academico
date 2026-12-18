import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/asistente_provider.dart';
import '../widgets/burbuja_mensaje.dart';

class AsistenteScreen extends StatefulWidget {
  const AsistenteScreen({super.key});

  @override
  State<AsistenteScreen> createState() => _AsistenteScreenState();
}

class _AsistenteScreenState extends State<AsistenteScreen> {
  final _mensajeController = TextEditingController();
  final _scrollController = ScrollController();

  int _ultimoTotalMensajes = 0;
  bool _ultimoEstadoCargando = false;

  static const List<String> _sugerenciasRapidas = [
    'Plan de estudio',
    'Divide mi proyecto',
    '¿Qué entrego esta semana?',
  ];

  @override
  void dispose() {
    _mensajeController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _desplazarAlFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  void _enviarTexto([String? textoDirecto]) {
    final textoAEnviar = (textoDirecto ?? _mensajeController.text).trim();
    final cargando = context.read<AsistenteProvider>().cargando;

    if (textoAEnviar.isEmpty || cargando) return;

    if (textoDirecto == null) {
      _mensajeController.clear();
    }
    setState(() {});
    context.read<AsistenteProvider>().enviarMensaje(textoAEnviar);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.watch<AsistenteProvider>();
    final mensajes = provider.mensajes;
    final cargando = provider.cargando;

    // Baja automáticamente al último mensaje cuando llega uno nuevo o aparece "escribiendo..."
    if (mensajes.length != _ultimoTotalMensajes ||
        cargando != _ultimoEstadoCargando) {
      _ultimoTotalMensajes = mensajes.length;
      _ultimoEstadoCargando = cargando;
      _desplazarAlFinal();
    }

    final puedeEnviar =
        !cargando && _mensajeController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistente IA'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14.0),
            child: Center(
              child: Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  Icons.bolt,
                  size: 16,
                  color: colorScheme.primary,
                ),
                label: Text(
                  '${provider.consultasRestantes}/${AsistenteProvider.limiteConsultasDiarias}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Lista de mensajes
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                itemCount: mensajes.length,
                itemBuilder: (context, index) {
                  return BurbujaMensaje(mensaje: mensajes[index]);
                },
              ),
            ),

            // 2. Indicador "escribiendo..." mientras el asistente genera respuesta
            if (cargando)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 16, 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'escribiendo…',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

            // 3. Chips de sugerencias rápidas arriba del campo de entrada
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _sugerenciasRapidas.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final sugerencia = _sugerenciasRapidas[index];
                  return ActionChip(
                    label: Text(sugerencia),
                    onPressed:
                        cargando ? null : () => _enviarTexto(sugerencia),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),

            // 4. Barra de entrada de texto y botón enviar
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(
                  top: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _mensajeController,
                      enabled: !cargando,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _enviarTexto(),
                      decoration: InputDecoration(
                        hintText: 'Escribe tu consulta académica...',
                        filled: true,
                        fillColor: colorScheme.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Enviar mensaje',
                    onPressed: puedeEnviar ? () => _enviarTexto() : null,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}