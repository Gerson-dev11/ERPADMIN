import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/widgets/sandri_segmented_control.dart';

class ClientsToolbar extends StatelessWidget {
  final TextEditingController searchController;
  final String selectedTipo;
  final List<String> tiposCliente;

  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String?> onTipoChanged;
  final VoidCallback onNewClientTap;
  final VoidCallback onRefreshTap;

  const ClientsToolbar({
    super.key,
    required this.searchController,
    required this.selectedTipo,
    required this.tiposCliente,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onTipoChanged,
    required this.onNewClientTap,
    required this.onRefreshTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 720;
        final searchField = WorkSearchField(
          controller: searchController,
          hint: 'Buscar nombre, DUI, NIT o NRC...',
          onChanged: onSearchChanged,
          onClear: onClearSearch,
        );
        final segmented = SizedBox(
          width: isCompact ? double.infinity : 340,
          child: SandriSegmentedControl<String>(
            filledSelection: false,
            options: [
              for (final type in tiposCliente)
                SandriSegmentOption(
                  value: type,
                  label: switch (type) {
                    'TODOS' => 'Todos',
                    'NATURAL' => 'Consumidor final',
                    _ => 'Crédito fiscal',
                  },
                ),
            ],
            selected: selectedTipo,
            onChanged: (val) => onTipoChanged(val),
          ),
        );
        final refreshButton = Tooltip(
          message: 'Actualizar clientes',
          child: SizedBox(
            width: 38,
            height: 38,
            child: OutlinedButton(
              onPressed: onRefreshTap,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                side: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: 0.75),
                ),
              ),
              child: Icon(
                Icons.refresh_rounded,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: searchField),
                  const SizedBox(width: 8),
                  refreshButton,
                ],
              ),
              const SizedBox(height: 10),
              segmented,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: searchField),
            const SizedBox(width: 12),
            segmented,
            const SizedBox(width: 10),
            refreshButton,
          ],
        );
      },
    );
  }
}
