import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';

class DeleteClientModal extends StatelessWidget {
  const DeleteClientModal({super.key, required this.cliente});

  final ClienteModel cliente;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fiscal = cliente.esCreditoFiscal;
    final accent = fiscal ? const Color(0xFF087A55) : colors.primary;

    return WorkDialog(
      width: 480,
      title: 'Eliminar cliente',
      subtitle: 'Esta acción no se puede deshacer',
      icon: Icons.delete_outline_rounded,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    fiscal
                        ? Icons.apartment_rounded
                        : Icons.person_outline_rounded,
                    color: accent,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cliente.nombre,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        fiscal
                            ? (cliente.nrc?.isNotEmpty == true
                                  ? 'NRC · ${cliente.nrc}'
                                  : 'NIT · ${cliente.nit}')
                            : (cliente.dui?.isNotEmpty == true
                                  ? 'DUI · ${cliente.dui}'
                                  : 'Sin documento'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                AppStatusBadge(
                  label: fiscal ? 'Fiscal' : 'Natural',
                  color: accent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.errorContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.error.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: colors.error,
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Se eliminará el registro tributario de ${cliente.nombre}. Si tiene ventas asociadas, el sistema impedirá su eliminación.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Eliminar cliente'),
        ),
      ],
    );
  }
}
