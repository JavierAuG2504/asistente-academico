import 'package:flutter/material.dart';
import '../models/mensaje.dart';

class BurbujaMensaje extends StatelessWidget {
  final Mensaje mensaje;

  const BurbujaMensaje({
    super.key,
    required this.mensaje,
  });

  String _formatearHora(DateTime fecha) {
    final hora = fecha.hour.toString().padLeft(2, '0');
    final minuto = fecha.minute.toString().padLeft(2, '0');
    return '$hora:$minuto';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final esUsuario = mensaje.esUsuario;

    final colorFondo =
        esUsuario ? colorScheme.primary : colorScheme.surfaceContainerHighest;
    final colorTexto =
        esUsuario ? colorScheme.onPrimary : colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment:
            esUsuario ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                esUsuario ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!esUsuario) ...[
                CircleAvatar(
                  radius: 14,
                  backgroundColor: colorScheme.primaryContainer,
                  child: Icon(
                    Icons.smart_toy_outlined,
                    size: 16,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.76,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(
                    color: colorFondo,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(esUsuario ? 16 : 4),
                      bottomRight: Radius.circular(esUsuario ? 4 : 16),
                    ),
                  ),
                  child: Text(
                    mensaje.texto,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorTexto,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Padding(
            padding: EdgeInsets.only(
              left: esUsuario ? 0 : 36,
              right: esUsuario ? 4 : 0,
            ),
            child: Text(
              _formatearHora(mensaje.fecha),
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}