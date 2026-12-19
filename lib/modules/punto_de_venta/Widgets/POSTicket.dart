import 'package:flutter/material.dart';
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';
import 'package:frenzos/modules/clientes/Modals/updatecliente.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:frenzos/modules/punto_de_venta/Models/VentaModel.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/TICKET_CALCULATIONS.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/celdas.dart';

class POSTicket extends StatefulWidget {
  final ClienteModel? cliente;
  final List<VentaItemModel> items;
  final String tipoFactura;
  final String metodoPago;
  final String? referenciaPago;
  final bool isProcessing;
  final bool isContingency;
  final bool isRetencion;
  final String actividadEconomica;
  final String? validationError;
  final Function(String) onActividadChanged;

  final VoidCallback onSelectClient;
  final Function(String) onInvoiceTypeChanged;
  final Function(String, {String? referencia}) onMetodoPagoChanged;
  final Function(int) onRemoveItem;
  final VoidCallback onProcessSale;
  final Function(int index, VentaItemModel item) onUpdateItem;
  final VoidCallback onAddManualItem;
  final Function(String message, {bool isError, bool isInfo})? onNotification;
  final Function(ClienteModel)? onClienteUpdated;
  final Function(bool) onContingencyModeChanged;
  final Function(bool)? onRetencionModeChanged;

  const POSTicket({
    super.key,
    this.cliente,
    required this.items,
    required this.tipoFactura,
    required this.metodoPago,
    this.referenciaPago,
    required this.onSelectClient,
    required this.onInvoiceTypeChanged,
    required this.onMetodoPagoChanged,
    required this.onRemoveItem,
    required this.onProcessSale,
    required this.onUpdateItem,
    required this.onAddManualItem,
    this.onNotification,
    required this.isProcessing,
    this.onClienteUpdated,
    this.isContingency = false,
    this.isRetencion = false,
    required this.onContingencyModeChanged,
    this.onRetencionModeChanged,
    required this.actividadEconomica,
    this.validationError,
    required this.onActividadChanged,
  });

  @override
  State<POSTicket> createState() => _POSTicketState();
}

class _POSTicketState extends State<POSTicket> {
  final ScrollController _scrollController = ScrollController();
  final _tableScroll = ScrollController();
  final FocusNode _actividadFocus = FocusNode();
  final FocusNode _pagoFocus = FocusNode();

  @override
  void didUpdateWidget(POSTicket oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.length > oldWidget.items.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _tableScroll.dispose();
    _actividadFocus.dispose();
    _pagoFocus.dispose();
    super.dispose();
  }

  bool get _debeEmitirCreditoFiscal {
    if (widget.cliente == null) return false;
    final nitValido = widget.cliente!.nit.isNotEmpty &&
        widget.cliente!.nit != '00000000' &&
        widget.cliente!.nit != '0';
    return widget.cliente!.esCreditoFiscal && nitValido;
  }

  bool get _tieneDatosIncompletosParaCreditoFiscal {
    if (!_debeEmitirCreditoFiscal) return false;
    final faltaNit =
        widget.cliente!.nit.isEmpty || widget.cliente!.nit == '00000000';
    final faltaNrc = widget.cliente!.nrc == null ||
        widget.cliente!.nrc!.isEmpty ||
        widget.cliente!.nrc == '0';
    final faltaActividad = widget.cliente!.codActividad == null ||
        widget.cliente!.codActividad!.isEmpty;
    return faltaNit || faltaNrc || faltaActividad;
  }

  @override
  Widget build(BuildContext context) {
    final calculations = POSTicketCalculations.calculateTotals(
      widget.items,
      isRetencion: widget.isRetencion,
      actividadEconomica: widget.actividadEconomica,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildClientHeader(context, compact: compact),
            Expanded(
              child: Scrollbar(
                controller: _tableScroll,
                thumbVisibility: constraints.maxWidth < 640,
                child: SingleChildScrollView(
                  controller: _tableScroll,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: constraints.maxWidth < 640 ? 640 : constraints.maxWidth,
                    child: Column(
                      children: [
                        _buildTableHeader(context),
                        Expanded(
                          child: widget.items.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primaryContainer
                                                .withValues(alpha: 0.55),
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.shopping_cart_outlined,
                                            size: 26,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Carrito vacío',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Selecciona productos del catálogo o presiona F2 para agregar una línea manual.',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  controller: _scrollController,
                                  padding: EdgeInsets.zero,
                                  itemCount: widget.items.length,
                                  itemBuilder: (context, index) =>
                                      RepaintBoundary(
                                        child: ExcelRow(
                                          key: ValueKey(widget.items[index].id),
                                          item: widget.items[index],
                                          index: index,
                                          actividadEconomica:
                                              widget.actividadEconomica,
                                          onUpdate: (item) => widget
                                              .onUpdateItem(index, item),
                                          onRemove: () =>
                                              widget.onRemoveItem(index),
                                          onNotification: widget.onNotification,
                                        ),
                                      ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.validationError case final errorText?)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.errorContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        errorText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            _buildAddRowButton(context),
            _buildTotalsSection(
              context,
              calculations['totalGravado']!,
              calculations['impuestos']!,
              calculations['retencionISR']!,
              calculations['totalPagarLiquido']!,
            ),
          ],
        );
      },
    );
  }

  Widget _buildClientHeader(BuildContext context, {required bool compact}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final bool isCCF = _debeEmitirCreditoFiscal;
    final documento = isCCF
        ? widget.cliente?.nit
        : widget.cliente?.dui ?? widget.cliente?.nit;
    final Color accentColor =
        isCCF ? const Color(0xFF0D9488) : colors.primary;

    if (compact) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onSelectClient,
                    child: Text(
                      widget.cliente?.nombre ?? 'Seleccionar cliente',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (isCCF)
                  IconButton(
                    tooltip: 'Editar datos del contribuyente',
                    onPressed: () => _showEditClienteModal(context),
                    icon: const Icon(Icons.edit_outlined),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            _buildActividadSelector(context),
            const SizedBox(height: 4),
            _buildPaymentMethodDropdown(context),
            if (_tieneDatosIncompletosParaCreditoFiscal)
              Text('Completa los datos fiscales del cliente.', style: TextStyle(color: colors.error)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      child: Column(
        children: [
          // FILA 1: CLIENTE + GIRO
          Row(
            children: [
              Expanded(
                flex: 6,
                child: InkWell(
                  onTap: widget.onSelectClient,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: isDark ? 0.16 : 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.35),
                        width: 1.4,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isCCF ? Icons.business_rounded : Icons.person_rounded,
                          color: accentColor,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isCCF ? 'CRÉDITO FISCAL' : 'CONSUMIDOR FINAL',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 9.5,
                                  color: accentColor,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                widget.cliente?.nombre ?? 'Seleccionar cliente',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: colors.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isCCF && widget.cliente != null)
                          IconButton(
                            tooltip: 'Editar datos del contribuyente',
                            icon: Icon(Icons.edit_note_rounded,
                                color: accentColor),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => _showEditClienteModal(context),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: _buildActividadSelector(context),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // FILA 2: BADGE DTE + MÉTODO DE PAGO
          Row(
            children: [
              Expanded(
                flex: 6,
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
                        : colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isCCF
                            ? Icons.verified_user_rounded
                            : Icons.receipt_long_rounded,
                        color: accentColor,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isCCF ? 'CCF (DTE-03)' : 'Factura (DTE-01)',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (documento != null && documento.isNotEmpty)
                        Text(
                          documento,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: _buildPaymentMethodDropdown(context),
              ),
            ],
          ),

          if (isCCF && _tieneDatosIncompletosParaCreditoFiscal)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFD97706),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Faltan datos fiscales obligatorios (NIT, NRC o Giro).',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActividadSelector(BuildContext context) {
    const options = [
      SandriDropdownOption(
        value: 'PRIMARIA',
        label: 'Librería y Cartón',
        icon: Icons.storefront_outlined,
      ),
      SandriDropdownOption(
        value: 'SECUNDARIA',
        label: 'Encomiendas',
        icon: Icons.local_shipping_outlined,
      ),
      SandriDropdownOption(
        value: 'TERCIARIA',
        label: 'Art. Personalizados',
        icon: Icons.auto_awesome_outlined,
      ),
    ];

    return SandriDropdownSelector<String>(
      focusNode: _actividadFocus,
      height: 52,
      radius: 12,
      overline: 'GIRO DEL COMPROBANTE',
      selectedValue: widget.actividadEconomica,
      enabled: !widget.isProcessing,
      options: options,
      onSelected: widget.onActividadChanged,
    );
  }

  Widget _buildPaymentMethodDropdown(BuildContext context) {
    const options = [
      SandriDropdownOption(
        value: '01',
        label: 'EFECTIVO',
        icon: Icons.payments_outlined,
      ),
      SandriDropdownOption(
        value: '05',
        label: 'TRANSFERENCIA',
        icon: Icons.account_balance_outlined,
      ),
    ];

    return SandriDropdownSelector<String>(
      focusNode: _pagoFocus,
      height: 42,
      radius: 10,
      selectedValue: widget.metodoPago,
      enabled: !(widget.isProcessing || widget.isContingency),
      options: options,
      onSelected: widget.onMetodoPagoChanged,
    );
  }

  Future<void> _showEditClienteModal(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditarClienteModal(
        cliente: widget.cliente!,
        onClienteEditado: (cliente) => widget.onClienteUpdated?.call(cliente),
      ),
    );
  }

  Widget _buildTableHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final headerStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
      color: colors.primary,
      letterSpacing: 0.5,
    );

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: isDark
            ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
            : colors.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: POSTicketColumns.removeWidth),
          SizedBox(
            width: POSTicketColumns.skuWidth,
            child: Text(' SKU', style: headerStyle),
          ),
          Expanded(child: Text(' DESCRIPCIÓN', style: headerStyle)),
          SizedBox(
            width: POSTicketColumns.measureWidth,
            child: Center(child: Text('MEDIDA', style: headerStyle)),
          ),
          SizedBox(
            width: POSTicketColumns.priceWidth,
            child: Text('PRECIO', style: headerStyle, textAlign: TextAlign.right),
          ),
          SizedBox(
            width: POSTicketColumns.qtyWidth,
            child: Center(child: Text('CANT.', style: headerStyle)),
          ),
          SizedBox(
            width: POSTicketColumns.totalWidth,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                'TOTAL',
                style: headerStyle,
                textAlign: TextAlign.right,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddRowButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: TextButton.icon(
        onPressed: widget.onAddManualItem,
        icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
        label: const Text(
          'Agregar línea manual (F2)',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: const Size(double.infinity, 34),
        ),
      ),
    );
  }

  Widget _buildTotalsSection(
    BuildContext context,
    double totalGravado,
    double impuestos,
    double retencionISR,
    double granTotalLiquido,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bool esCreditoFiscal = _debeEmitirCreditoFiscal;

    final contingencyColor =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

    final String buttonText = widget.isProcessing
        ? 'Transmitiendo…'
        : (widget.isContingency
            ? 'Procesar contingencia'
            : 'Finalizar venta (F12)');

    final Color buttonColor = widget.isContingency ? colors.tertiary : colors.primary;

    final double totalUnidades = widget.items.fold<double>(
      0,
      (sum, item) => sum + item.cantidad,
    );
    final String unidadesLabel = totalUnidades == totalUnidades.roundToDouble()
        ? '${totalUnidades.toInt()} ${totalUnidades == 1 ? 'unidad' : 'unidades'}'
        : '${totalUnidades.toStringAsFixed(2)} unidades';
    final Color accentColor = widget.isContingency
        ? contingencyColor
        : (esCreditoFiscal ? const Color(0xFF0D9488) : colors.primary);
    final Color tonalBg = widget.isContingency
        ? contingencyColor.withValues(alpha: 0.12)
        : (esCreditoFiscal
              ? const Color(0xFF0D9488).withValues(alpha: 0.12)
              : colors.primaryContainer.withValues(alpha: 0.55));
    final String metodoLabel = switch (widget.metodoPago) {
      '01' => 'Efectivo · USD',
      '02' => 'Cheque · USD',
      '03' => 'Transferencia · USD',
      '05' => 'Tarjeta · USD',
      _ => '${widget.metodoPago} · USD',
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.receipt_long_outlined, size: 16, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Resumen de venta',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),
              Text(
                unidadesLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Divider(
            height: 16,
            color: colors.outlineVariant.withValues(alpha: 0.5),
          ),
          _summaryRow(
            context,
            esCreditoFiscal ? 'Suma Gravada (Sin IVA)' : 'Subtotal',
            esCreditoFiscal ? totalGravado : (granTotalLiquido + retencionISR),
          ),
          if (esCreditoFiscal)
            _summaryRow(context, 'IVA (13%)', impuestos),
          if (retencionISR > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Retención ISR (10%)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '-\$${retencionISR.toStringAsFixed(2)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.error,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: tonalBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOTAL A PAGAR',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        widget.isContingency
                            ? 'MODO CONTINGENCIA · $metodoLabel'
                            : metodoLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '\$${granTotalLiquido.toStringAsFixed(2)}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                    letterSpacing: -0.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton(
              onPressed: widget.items.isEmpty ||
                      (esCreditoFiscal &&
                          _tieneDatosIncompletosParaCreditoFiscal) ||
                      widget.isProcessing
                  ? null
                  : widget.onProcessSale,
              style: FilledButton.styleFrom(
                backgroundColor: buttonColor,
                foregroundColor: widget.isContingency
                    ? colors.onTertiary
                    : colors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: Row(
                children: [
                  if (widget.isProcessing)
                    const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  else
                    Icon(
                      widget.isContingency
                          ? Icons.wifi_off_rounded
                          : Icons.print_outlined,
                      size: 18,
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.isProcessing
                          ? 'Transmitiendo…'
                          : (widget.isContingency
                                ? 'Procesar contingencia'
                                : 'Finalizar venta'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.onPrimary.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'F12',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(BuildContext context, String label, double value) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Text(
            '\$${value.toStringAsFixed(2)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

