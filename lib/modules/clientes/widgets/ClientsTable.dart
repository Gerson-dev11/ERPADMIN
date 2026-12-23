import 'package:flutter/material.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';

class ClientsTable extends StatelessWidget {
  final List<ClienteModel> clientes;
  final int? totalCount;
  final bool isLoading;

  final Function(ClienteModel) onEdit;
  final Function(ClienteModel)? onDelete;
  final VoidCallback onRefresh;

  final ScrollController verticalScroll;
  final ScrollController horizontalScroll;

  const ClientsTable({
    super.key,
    required this.clientes,
    this.totalCount,
    required this.isLoading,
    required this.verticalScroll,
    required this.horizontalScroll,
    required this.onEdit,
    required this.onDelete,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
        border: Border(
          left: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.75)),
          right: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.75),
          ),
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.75),
          ),
        ),
      ),
      child: _buildContent(context, theme, colors),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    if (isLoading) {
      return StaggeredSkeletonList(
        itemCount: 6,
        spacing: 0,
        separator: Divider(
          height: 1,
          color: colors.outlineVariant.withValues(alpha: 0.4),
        ),
        header: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
          ),
          child: const Row(
            children: [
              Expanded(
                flex: 4,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 148, height: 10, borderRadius: 4),
                ),
              ),
              SizedBox(width: 12),
              SizedBox(
                width: 170,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 96, height: 10, borderRadius: 4),
                ),
              ),
              SizedBox(width: 12),
              SizedBox(
                width: 84,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 38, height: 10, borderRadius: 4),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 72, height: 10, borderRadius: 4),
                ),
              ),
              SizedBox(width: 12),
              SizedBox(
                width: 82,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SkeletonBone(width: 58, height: 10, borderRadius: 4),
                ),
              ),
            ],
          ),
        ),
        itemBuilder: (_, index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Row(
                  children: [
                    const SkeletonBone(width: 34, height: 34, borderRadius: 10),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBone(
                            width: index.isEven ? 200 : 165,
                            height: 13,
                            borderRadius: 4,
                          ),
                          const SizedBox(height: 5),
                          const SkeletonBone(
                            width: 140,
                            height: 10,
                            borderRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 170,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: 112, height: 12, borderRadius: 4),
                    SizedBox(height: 5),
                    SkeletonBone(width: 64, height: 10, borderRadius: 4),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 84,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 68, height: 22, borderRadius: 999),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: 90, height: 11, borderRadius: 4),
                    SizedBox(height: 5),
                    SkeletonBone(width: 150, height: 10, borderRadius: 4),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 82,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SkeletonBone(width: 28, height: 28, borderRadius: 8),
                    SizedBox(width: 6),
                    SkeletonBone(width: 28, height: 28, borderRadius: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (clientes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.people_outline_rounded,
                  size: 28,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'No se encontraron clientes',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Intenta ajustar la búsqueda o los filtros activos.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Actualizar'),
              ),
            ],
          ),
        ),
      );
    }

    final headerStyle = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
      fontSize: 11,
    );

    final total = totalCount ?? clientes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text('CLIENTE / RAZÓN SOCIAL', style: headerStyle),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 170,
                child: Text('IDENTIFICACIÓN', style: headerStyle),
              ),
              const SizedBox(width: 12),
              SizedBox(width: 84, child: Text('TIPO', style: headerStyle)),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: Text('CONTACTO', style: headerStyle)),
              const SizedBox(width: 12),
              SizedBox(
                width: 82,
                child: Text(
                  'ACCIONES',
                  style: headerStyle,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: verticalScroll,
            itemCount: clientes.length,
            separatorBuilder: (_, _) => Divider(
              height: 1,
              color: colors.outlineVariant.withValues(alpha: 0.45),
            ),
            itemBuilder: (context, index) => _ClientDirectoryRow(
              cliente: clientes[index],
              onEdit: () => onEdit(clientes[index]),
              onDelete: onDelete == null ? null : () => onDelete!(clientes[index]),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
          ),
          child: Row(
            children: [
              Text(
                'Mostrando ${clientes.length} de $total ${total == 1 ? 'cliente' : 'clientes'}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClientDirectoryRow extends StatefulWidget {
  const _ClientDirectoryRow({
    required this.cliente,
    required this.onEdit,
    this.onDelete,
  });

  final ClienteModel cliente;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  State<_ClientDirectoryRow> createState() => _ClientDirectoryRowState();
}

class _ClientDirectoryRowState extends State<_ClientDirectoryRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final c = widget.cliente;
    final fiscal = c.esCreditoFiscal;
    final accent = fiscal ? const Color(0xFF087A55) : colors.primary;
    final initial = c.nombre.trim().isNotEmpty
        ? c.nombre.trim().substring(0, 1).toUpperCase()
        : 'C';

    final primaryDoc = fiscal
        ? (c.nit.isNotEmpty ? c.nit : (c.dui ?? '—'))
        : (c.dui?.isNotEmpty == true ? c.dui! : (c.nit.isNotEmpty ? c.nit : '—'));
    final secondaryDoc = fiscal
        ? (c.nrc?.isNotEmpty == true ? 'NRC: ${c.nrc}' : 'Contribuyente')
        : 'DUI';

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        color: _hovered
            ? colors.surfaceContainerLow.withValues(alpha: 0.7)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: fiscal
                        ? Icon(
                            Icons.apartment_rounded,
                            color: accent,
                            size: 18,
                          )
                        : Text(
                            initial,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.nombre,
                          softWrap: true,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                        if (c.nombreComercial?.trim().isNotEmpty == true) ...[
                          const SizedBox(height: 2),
                          Text(
                            c.nombreComercial!,
                            softWrap: true,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (c.direccionTraducida != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            c.direccionTraducida!,
                            softWrap: true,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 170,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    primaryDoc,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    secondaryDoc,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 84,
              child: Align(
                alignment: Alignment.centerLeft,
                child: AppStatusBadge(
                  label: fiscal ? 'Fiscal' : 'Natural',
                  color: accent,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c.telefono?.trim().isNotEmpty == true)
                    Row(
                      children: [
                        Icon(
                          Icons.phone_outlined,
                          size: 13,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            c.telefono!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (c.email?.trim().isNotEmpty == true) ...[
                    const SizedBox(height: 2),
                    Text(
                      c.email!,
                      softWrap: true,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if ((c.telefono?.trim().isEmpty ?? true) &&
                      (c.email?.trim().isEmpty ?? true))
                    Text(
                      '—',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 82,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _ActionIconBtn(
                    tooltip: 'Editar cliente',
                    icon: Icons.edit_outlined,
                    color: colors.primary,
                    onTap: widget.onEdit,
                  ),
                  if (widget.onDelete != null) ...[
                    const SizedBox(width: 6),
                    _ActionIconBtn(
                      tooltip: 'Eliminar cliente',
                      icon: Icons.delete_outline_rounded,
                      color: colors.error,
                      onTap: widget.onDelete!,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionIconBtn extends StatelessWidget {
  const _ActionIconBtn({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 16, color: color),
          ),
        ),
      ),
    );
  }
}
