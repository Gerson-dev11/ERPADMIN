import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/core/widgets/AnimatedNewItem.dart';
import 'package:frenzos/core/widgets/sandri_action_menu.dart';

enum TableType { CF, CCF, NC, RET }

final _currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
final _date = DateFormat('dd/MM/yyyy');

typedef _RowAction = ({
  String label,
  IconData icon,
  Color? color,
  VoidCallback run,
});

class HaciendaTable extends StatelessWidget {
  final List<dynamic> data;
  final Set<String> newDocumentIds;
  final String? selectedDocumentId;
  final bool showActions;
  final TableType tableType;
  final Function(dynamic)? onCopyUUID;
  final Function(dynamic)? onAnularDocumento;
  final Function(dynamic)? onVerDetalles;
  final Function(dynamic)? onEmitirNotaCredito;
  final Function(Map<String, dynamic>)? onEmitirRetorno;
  final Function(dynamic)? onConsultaPublica;
  final Function(dynamic)? onAbrirPortalHacienda;
  final Function(Map<String, dynamic>)? onRetransmitir;
  final Function(Map<String, dynamic>)? onReenviarCorreo;

  const HaciendaTable({
    super.key,
    required this.data,
    this.newDocumentIds = const {},
    this.selectedDocumentId,
    this.showActions = false,
    required this.tableType,
    this.onCopyUUID,
    this.onAnularDocumento,
    this.onVerDetalles,
    this.onEmitirNotaCredito,
    this.onEmitirRetorno,
    this.onConsultaPublica,
    this.onAbrirPortalHacienda,
    this.onRetransmitir,
    this.onReenviarCorreo,
  });

  bool get _isReturn => tableType == TableType.RET;
  bool get _hasTax => tableType == TableType.CCF;

  IconData get _typeIcon => switch (tableType) {
    TableType.CF => Icons.receipt_long_outlined,
    TableType.CCF => Icons.domain_verification_outlined,
    TableType.NC || TableType.RET => Icons.assignment_return_outlined,
  };

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(child: Text('No hay documentos para mostrar.'));
    }
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < SandriLayout.table;
        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              if (!compact) _columnHeader(context),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: data.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    thickness: 1,
                    color: colors.outlineVariant.withValues(alpha: 0.55),
                  ),
                  itemBuilder: (context, index) {
                    final doc = Map<String, dynamic>.from(data[index] as Map);
                    final code = doc['codigo_generacion']?.toString();
                    final status = _status(doc);
                    final isNew = newDocumentIds.contains(code);
                    final selected = code != null && code == selectedDocumentId;
                    final invalid = _isInvalidStatus(status);
                    final open = showActions && onVerDetalles != null
                        ? () => onVerDetalles!(doc)
                        : null;

                    return AnimatedNewItem(
                      key: code == null || code.isEmpty ? null : ValueKey(code),
                      isNew: isNew,
                      child: Material(
                        color: selected
                            ? colors.primary.withValues(alpha: 0.12)
                            : isNew
                            ? colors.primary.withValues(alpha: 0.06)
                            : invalid
                            ? colors.surfaceContainerLow
                            : colors.surface,
                        child: InkWell(
                          hoverColor: colors.surfaceContainerLow,
                          onTap: open,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 12 : 16,
                              vertical: compact ? 10 : 12,
                            ),
                            child: _row(
                              context,
                              doc,
                              status: status,
                              invalid: invalid,
                              compact: compact,
                              onOpen: open,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _columnHeader(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: colors.onSurfaceVariant,
      letterSpacing: 0.4,
    );
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 46),
          Expanded(flex: 4, child: Text('N.º DE CONTROL', style: style)),
          Expanded(flex: 4, child: Text('RECEPTOR', style: style)),
          SizedBox(width: 140, child: Text('EMISIÓN', style: style)),
          SizedBox(
            width: 100,
            child: Text('GRAVADO', textAlign: TextAlign.right, style: style),
          ),
          SizedBox(
            width: 125,
            child: Text('TOTAL', textAlign: TextAlign.right, style: style),
          ),
          const SizedBox(width: 16),
          SizedBox(width: 112, child: Text('ESTADO', style: style)),
          if (showActions)
            SizedBox(
              width: 118,
              child: Text('ACCIONES', textAlign: TextAlign.right, style: style),
            ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    Map<String, dynamic> doc, {
    required String status,
    required bool invalid,
    required bool compact,
    required VoidCallback? onOpen,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final customer = _text(doc['cliente'], 'Consumidor final');
    final control = _isReturn
        ? '#${_text(doc['evento_retorno_id'])}'
        : _text(doc['numero_control']);
    final date = _formattedDate(doc);
    final amount = _money(
      doc['total_retornado'] ?? doc['monto_total'] ?? doc['total'],
    );
    final actions = _rowActions(context, doc, status);
    final badge = DteStatusBadge(status: status);
    final controls = _DocumentRowActions(actions: actions, onOpen: onOpen);
    final statusColor = _statusColor(context, status);

    final icon = DecoratedBox(
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(9),
      ),
      child: SizedBox.square(
        dimension: 34,
        child: Icon(_typeIcon, size: 18, color: statusColor),
      ),
    );

    Widget cell(String text, {TextStyle? style, bool right = false}) => Tooltip(
      message: text,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: right ? TextAlign.end : TextAlign.start,
        style: style,
      ),
    );

    if (compact) {
      final parts = control.split('-');
      final serial = parts.last;
      final suffix = serial.length > 7
          ? serial.substring(serial.length - 7)
          : serial;
      final compactControl = parts.length >= 4 && parts.first == 'DTE'
          ? 'DTE-${parts[1]} · …$suffix'
          : control;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              icon,
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    cell(customer, style: theme.textTheme.titleSmall),
                    Text(
                      compactControl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (showActions) controls,
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 42, top: 6, right: 4),
            child: Wrap(
              spacing: 10,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  amount,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: invalid
                        ? colors.onSurfaceVariant.withValues(alpha: 0.6)
                        : colors.onSurface,
                    decoration: invalid ? TextDecoration.lineThrough : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                badge,
                Text(
                  date,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final gravadoText = _money(doc['total_gravada'] ?? doc['gravada']);
    return Row(
      children: [
        icon,
        const SizedBox(width: 12),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: cell(
              control,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: invalid
                    ? colors.onSurfaceVariant
                    : colors.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: cell(
              customer,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: invalid
                    ? colors.onSurfaceVariant
                    : colors.onSurface,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 140,
          child: cell(
            date,
            style: TextStyle(
              fontSize: 12.5,
              color: colors.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(
          width: 100,
          child: Text(
            gravadoText,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: invalid
                  ? colors.onSurfaceVariant.withValues(alpha: 0.6)
                  : colors.onSurfaceVariant,
              decoration: invalid ? TextDecoration.lineThrough : null,
              decorationColor: colors.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(
          width: 125,
          child: Text(
            amount,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: invalid
                  ? colors.onSurfaceVariant.withValues(alpha: 0.6)
                  : colors.onSurface,
              decoration: invalid ? TextDecoration.lineThrough : null,
              decorationColor: colors.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 112,
          child: Align(alignment: Alignment.centerLeft, child: badge),
        ),
        if (showActions) SizedBox(width: 118, child: controls),
      ],
    );
  }

  bool _isInvalidStatus(String status) => const {
    'ANULADO',
    'ANULADA',
    'INVALIDADO',
    'RECHAZADO',
    'RECHAZADO_MH',
  }.contains(status);

  List<_RowAction> _rowActions(
    BuildContext context,
    Map<String, dynamic> doc,
    String status,
  ) => showActions
      ? [
          if (onCopyUUID != null)
            (
              label: 'Copiar UUID',
              icon: Icons.copy_outlined,
              color: null,
              run: () => onCopyUUID!(doc),
            ),
          if (onConsultaPublica != null)
            (
              label: 'Verificar en Hacienda',
              icon: Icons.verified_outlined,
              color: Theme.of(context).colorScheme.primary,
              run: () => onConsultaPublica!(doc),
            ),
          if (onAbrirPortalHacienda != null)
            (
              label: 'Abrir en portal de Hacienda',
              icon: Icons.open_in_new_rounded,
              color: Theme.of(context).colorScheme.primary,
              run: () => onAbrirPortalHacienda!(doc),
            ),
          ..._fiscalActions(context, doc, status),
        ]
      : const [];

  List<_RowAction> _fiscalActions(
    BuildContext context,
    Map<String, dynamic> doc,
    String status,
  ) {
    final colors = Theme.of(context).colorScheme;
    final inactive = const {
      'INVALIDADO',
      'ANULADO',
      'ANULADA',
      'RECHAZADO',
      'RECHAZADO_MH',
    }.contains(status);
    final affected = doc['productos_afectados'];
    final hasNote = _hasTax &&
        (status == 'AJUSTADO' || (affected is List && affected.isNotEmpty));
    final retransmitible = const {
      'RECHAZADO',
      'RECHAZADO_MH',
      'ERROR_FIRMA',
      'PENDIENTE_FIRMA',
      'PENDIENTE_TRANSMISION',
    }.contains(status);
    return [
      if (const {
            'APROBADO',
            'ENVIANDO_REPRESENTACION_GRAFICA',
            'ENVIADO_A_RECEPTOR',
          }.contains(status) &&
          onReenviarCorreo != null)
        (
          label: status == 'ENVIADO_A_RECEPTOR'
              ? 'Reenviar correo al receptor'
              : 'Enviar correo al receptor',
          icon: Icons.mark_email_read_outlined,
          color: colors.primary,
          run: () => onReenviarCorreo!(Map<String, dynamic>.from(doc)),
        ),
      if (retransmitible &&
          (tableType == TableType.CF || tableType == TableType.CCF) &&
          onRetransmitir != null)
        (
          label: 'Editar y retransmitir',
          icon: Icons.send_rounded,
          color: colors.primary,
          run: () => onRetransmitir!(Map<String, dynamic>.from(doc)),
        ),
      if (!inactive && !_hasTax && !_isReturn && onEmitirRetorno != null)
        (
          label: 'Devolución de producto',
          icon: Icons.assignment_return_outlined,
          color: colors.primary,
          run: () => onEmitirRetorno!(Map<String, dynamic>.from(doc)),
        ),
      if (!inactive && _hasTax && onEmitirNotaCredito != null)
        (
          label: hasNote ? 'Ver o ajustar nota' : 'Emitir nota de crédito',
          icon: Icons.assignment_return_outlined,
          color: colors.primary,
          run: () => onEmitirNotaCredito!(doc),
        ),
      if (!inactive && onAnularDocumento != null)
        (
          label: status == 'RETORNADO'
              ? 'Ver retornos para invalidar'
              : hasNote
                  ? 'Ver notas de crédito para invalidar'
                  : 'Anular documento',
          icon: status == 'RETORNADO' || hasNote
              ? Icons.list_alt_outlined
              : Icons.block_outlined,
          color: status == 'RETORNADO' || hasNote
              ? colors.primary
              : colors.error,
          run: () => onAnularDocumento!(doc),
        ),
    ];
  }

  String _status(Map<String, dynamic> doc) {
    final value = (doc['estado'] ?? doc['estado_mh'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    return value.isEmpty ? 'PENDIENTE' : value;
  }

  String _formattedDate(Map<String, dynamic> doc) {
    final raw = (doc['fecha'] ?? doc['fecha_hora_envio'] ?? '').toString();
    final date = DateTime.tryParse(raw);
    if (date == null) return _text(raw);
    final time = raw.contains('T') || raw.contains(' ')
        ? DateFormat('HH:mm').format(date)
        : _text(doc['hora'], '');
    return [_date.format(date), if (time.isNotEmpty) time].join(' · ');
  }

  String _text(Object? value, [String fallback = '—']) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  Color _statusColor(BuildContext context, String status) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return switch (status) {
      'ENVIADO_A_RECEPTOR' ||
      'CORREO_ENVIADO' ||
      'APROBADO' ||
      'PROCESADO' ||
      'PROCESADA' =>
        isDark ? const Color(0xFF6EE7B7) : const Color(0xFF10B981),
      'ANULADO' ||
      'ANULADA' ||
      'INVALIDADO' ||
      'RECHAZADO' ||
      'RECHAZADO_MH' ||
      'ERROR_FIRMA' =>
        isDark ? const Color(0xFFFCA5A5) : const Color(0xFFEF4444),
      'AJUSTADO' ||
      'PENDIENTE_FIRMA' ||
      'PENDIENTE_TRANSMISION' ||
      'ENVIANDO_REPRESENTACION_GRAFICA' =>
        isDark ? const Color(0xFFFCD34D) : const Color(0xFFF59E0B),
      'RETORNADO' || 'VALIDADO' || 'FIRMADO' || 'ENVIADO' =>
        isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0EA5E9),
      _ => const Color(0xFF6B7280),
    };
  }

  String _money(Object? value) {
    final number = double.tryParse(value.toString());
    return number == null || !number.isFinite ? '—' : _currency.format(number);
  }
}

class _DocumentRowActions extends StatelessWidget {
  const _DocumentRowActions({required this.actions, required this.onOpen});

  final List<_RowAction> actions;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (onOpen != null)
          Tooltip(
            message: 'Ver detalles',
            child: InkWell(
              onTap: onOpen,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.visibility_outlined,
                      size: 15,
                      color: colors.onSurface,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Ver',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (actions.isNotEmpty) ...[
          const SizedBox(width: 6),
          SandriActionMenu(
            tooltip: 'Más acciones',
            items: [
              for (var i = 0; i < actions.length; i++)
                SandriActionMenuItem(
                  id: actions[i].label,
                  label: actions[i].label,
                  icon: actions[i].icon,
                  color: actions[i].label.toLowerCase().contains('devol')
                      ? const Color(0xFFD97706)
                      : (actions[i].color ?? colors.primary),
                  dividerBefore:
                      actions[i].label.toLowerCase().contains('anular') &&
                      i > 0,
                  isDestructive:
                      actions[i].label.toLowerCase().contains('anular'),
                  onSelected: actions[i].run,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class DteStatusBadge extends StatelessWidget {
  const DteStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (String label, Color accent) = switch (status) {
      'ENVIADO_A_RECEPTOR' || 'CORREO_ENVIADO' => (
        'Enviado a receptor',
        isDark ? const Color(0xFF6EE7B7) : const Color(0xFF16A34A),
      ),
      'APROBADO' => (
        'Aprobado',
        isDark ? const Color(0xFF6EE7B7) : const Color(0xFF16A34A),
      ),
      'PROCESADO' || 'PROCESADA' => (
        'Procesado',
        isDark ? const Color(0xFF6EE7B7) : const Color(0xFF16A34A),
      ),
      'VALIDADO' => (
        'Validado',
        isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0284C7),
      ),
      'FIRMADO' => (
        'Firmado',
        isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0284C7),
      ),
      'ENVIADO' => (
        'Transmitido a MH',
        isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0284C7),
      ),
      'ENVIANDO_REPRESENTACION_GRAFICA' => (
        'Enviando representación gráfica',
        isDark ? const Color(0xFFFCD34D) : const Color(0xFFD97706),
      ),
      'PENDIENTE_FIRMA' => (
        'Pendiente de firma',
        isDark ? const Color(0xFFFCD34D) : const Color(0xFFD97706),
      ),
      'PENDIENTE_TRANSMISION' => (
        'Pendiente transmisión',
        isDark ? const Color(0xFFFCD34D) : const Color(0xFFD97706),
      ),
      'INVALIDADO' => ('Invalidado', const Color(0xFFDC2626)),
      'ANULADO' || 'ANULADA' => ('Anulado', const Color(0xFFDC2626)),
      'ERROR_FIRMA' => ('Error de firma', const Color(0xFFDC2626)),
      'RECHAZADO' || 'RECHAZADO_MH' => ('Rechazado', const Color(0xFFDC2626)),
      'AJUSTADO' => (
        'Ajustado',
        isDark ? const Color(0xFFFCD34D) : const Color(0xFFD97706),
      ),
      'RETORNADO' => (
        'Retornado',
        isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0284C7),
      ),
      'PENDIENTE' => ('Pendiente', const Color(0xFF6B7280)),
      _ => (status.replaceAll('_', ' '), const Color(0xFF6B7280)),
    };

    return Tooltip(
      message: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: accent.withValues(alpha: isDark ? 0.45 : 0.35),
            width: 1,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: accent,
            fontWeight: FontWeight.w700,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }
}
