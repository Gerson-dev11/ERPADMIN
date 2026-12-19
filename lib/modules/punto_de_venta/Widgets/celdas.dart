import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';
import 'package:frenzos/modules/punto_de_venta/Models/VentaModel.dart';

abstract final class POSTicketColumns {
  static const double removeWidth = 34;
  static const double skuWidth = 72;
  static const double measureWidth = 122;
  static const double priceWidth = 92;
  static const double qtyWidth = 74;
  static const double totalWidth = 96;
}

class ExcelRow extends StatefulWidget {
  final VentaItemModel item;
  final int index;
  final String actividadEconomica;
  final Function(VentaItemModel) onUpdate;
  final VoidCallback onRemove;
  final Function(String message, {bool isError, bool isInfo})? onNotification;

  const ExcelRow({
    super.key,
    required this.item,
    required this.index,
    required this.actividadEconomica,
    required this.onUpdate,
    required this.onRemove,
    this.onNotification,
  });

  @override
  State<ExcelRow> createState() => ExcelRowState();
}

class ExcelRowState extends State<ExcelRow>
    with SingleTickerProviderStateMixin {
  late TextEditingController _skuCtrl;
  late TextEditingController _nombreCtrl;
  late TextEditingController _precioCtrl;
  late TextEditingController _cantCtrl;

  late FocusNode _nombreFocus;
  late FocusNode _precioFocus;
  late FocusNode _cantFocus;
  late FocusNode _medidaFocus;

  String _unidadSeleccionada = 'UNIDAD';
  late AnimationController _animController;
  Timer? _debounce;

  List<String> get _opcionesMedida {
    if (widget.actividadEconomica == 'SECUNDARIA') {
      return const ['LIBRAS'];
    }
    return const ['UNIDAD', 'DOCENA'];
  }

  @override
  void initState() {
    super.initState();
    _initializeControllers();

    _nombreFocus = FocusNode();
    _precioFocus = FocusNode();
    _cantFocus = FocusNode();
    _medidaFocus = FocusNode();

    if (widget.item.esManual && widget.item.nombre.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _nombreFocus.requestFocus();
      });
    }

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
  }

  void _initializeControllers() {
    _skuCtrl = TextEditingController(text: widget.item.sku);
    final nombreLimpio =
        widget.item.nombre.replaceAll(RegExp(r'\s*\(DOCENA\)\s*'), '').trim();
    _nombreCtrl = TextEditingController(text: nombreLimpio);

    if (widget.actividadEconomica == 'SECUNDARIA') {
      _unidadSeleccionada = 'LIBRAS';
    } else {
      _unidadSeleccionada = widget.item.unidadMedida ??
          (widget.item.nombre.contains('DOCENA') ? 'DOCENA' : 'UNIDAD');
    }

    _precioCtrl = TextEditingController(
      text: widget.item.precioUnitario.toStringAsFixed(2),
    );
    _cantCtrl = TextEditingController(text: widget.item.cantidad.toString());
  }

  @override
  void didUpdateWidget(covariant ExcelRow oldWidget) {
    super.didUpdateWidget(oldWidget);

    final nuevaCantStr = widget.item.cantidad.toString();
    if (!_cantFocus.hasFocus && _cantCtrl.text != nuevaCantStr) {
      _cantCtrl.text = nuevaCantStr;
    }

    final nuevoPrecioStr = widget.item.precioUnitario.toStringAsFixed(2);
    if (!_precioFocus.hasFocus && _precioCtrl.text != nuevoPrecioStr) {
      _precioCtrl.text = nuevoPrecioStr;
    }
  }

  @override
  void dispose() {
    _nombreFocus.dispose();
    _precioFocus.dispose();
    _cantFocus.dispose();
    _medidaFocus.dispose();
    _skuCtrl.dispose();
    _nombreCtrl.dispose();
    _precioCtrl.dispose();
    _cantCtrl.dispose();
    _animController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _notifyChange() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 280),
      _performUpdate,
    );
  }

  void _performUpdate() {
    if (!mounted) return;

    double precio = double.tryParse(_precioCtrl.text) ?? 0.0;
    if (precio > 1000.0) {
      precio = 1000.0;
      _precioCtrl.text = '1000.00';
      _precioCtrl.selection = TextSelection.fromPosition(
        TextPosition(offset: _precioCtrl.text.length),
      );
      widget.onNotification?.call(
        'Precio máximo permitido: \$1,000.00',
        isError: true,
      );
    }

    final cantInput = double.tryParse(_cantCtrl.text);
    final double cantidad =
        (cantInput == null || cantInput < 1) ? 1.0 : cantInput;
    if (cantInput == null || cantInput < 1) {
      _cantCtrl.text = '1';
    }

    final bool tomarNombreDelInput =
        widget.item.esManual || _skuCtrl.text == '0';
    String nombreFinal = tomarNombreDelInput
        ? _nombreCtrl.text
        : widget.item.nombre.replaceAll(RegExp(r'\s*\(DOCENA\)\s*'), '').trim();

    if (_unidadSeleccionada == 'DOCENA' && !nombreFinal.contains('(DOCENA)')) {
      nombreFinal += ' (DOCENA)';
    }

    final newItem = VentaItemModel(
      id: widget.item.id,
      sku: _skuCtrl.text,
      nombre: nombreFinal,
      cantidad: cantidad.toInt(),
      precioUnitario: precio,
      esManual: widget.item.esManual,
      stockMaximo: widget.item.stockMaximo,
      unidadMedida: _unidadSeleccionada,
    );

    widget.onUpdate(newItem);
    setState(() {});
  }

  double _calcularTotal() {
    final cantidad = double.tryParse(_cantCtrl.text) ?? 0.0;
    final precio = double.tryParse(_precioCtrl.text) ?? 0.0;
    return cantidad * precio;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bool canEditName = widget.item.esManual || _skuCtrl.text == '0';

    final successColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        final flashAlpha = (1.0 - _animController.value) * (isDark ? 0.22 : 0.14);
        final zebraBg = (widget.index % 2 == 0)
            ? colors.surface
            : (isDark
                ? colors.surfaceContainerHighest.withValues(alpha: 0.25)
                : colors.surfaceContainerLow.withValues(alpha: 0.55));
        final rowBg = Color.alphaBlend(
          successColor.withValues(alpha: flashAlpha),
          zebraBg,
        );

        return Container(
          height: 46,
          decoration: BoxDecoration(
            color: rowBg,
            border: Border(
              bottom: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.35),
              ),
            ),
          ),
          child: Row(
            children: [
              // Quitar fila
              SizedBox(
                width: POSTicketColumns.removeWidth,
                child: IconButton(
                  tooltip: 'Quitar línea',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: colors.error,
                  ),
                  onPressed: widget.onRemove,
                  padding: EdgeInsets.zero,
                ),
              ),

              // SKU
              SizedBox(
                width: POSTicketColumns.skuWidth,
                child: _ExcelCell(
                  controller: _skuCtrl,
                  enabled: widget.item.esManual,
                  onChanged: (_) => _notifyChange(),
                  isMonospace: true,
                ),
              ),

              // Descripción
              Expanded(
                flex: 4,
                child: _ExcelCell(
                  controller: _nombreCtrl,
                  enabled: canEditName,
                  align: TextAlign.left,
                  placeholder: 'Descripción del producto...',
                  onChanged: (_) => _notifyChange(),
                  focusNode: _nombreFocus,
                  textInputAction: TextInputAction.next,
                  onEditingComplete: () => _precioFocus.requestFocus(),
                ),
              ),

              // Unidad de medida
              SizedBox(
                width: POSTicketColumns.measureWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: SandriDropdownSelector<String>(
                    focusNode: _medidaFocus,
                    height: 36,
                    radius: 9,
                    selectedValue: _opcionesMedida.contains(_unidadSeleccionada)
                        ? _unidadSeleccionada
                        : _opcionesMedida.first,
                    options: [
                      for (final val in _opcionesMedida)
                        SandriDropdownOption(value: val, label: val),
                    ],
                    onSelected: (val) {
                      if (val != _unidadSeleccionada) {
                        final precioActual =
                            double.tryParse(_precioCtrl.text) ?? 0.0;
                        if (_unidadSeleccionada == 'UNIDAD' &&
                            val == 'DOCENA') {
                          _precioCtrl.text =
                              (precioActual * 12).toStringAsFixed(2);
                        } else if (_unidadSeleccionada == 'DOCENA' &&
                            val == 'UNIDAD') {
                          _precioCtrl.text =
                              (precioActual / 12).toStringAsFixed(2);
                        }
                        setState(() => _unidadSeleccionada = val);
                        _notifyChange();
                      }
                    },
                  ),
                ),
              ),

              // Precio unitario
              SizedBox(
                width: POSTicketColumns.priceWidth,
                child: _buildFieldBox(
                  context,
                  focusNode: _precioFocus,
                  child: TextField(
                    controller: _precioCtrl,
                    focusNode: _precioFocus,
                    textInputAction: TextInputAction.next,
                    onEditingComplete: () => _cantFocus.requestFocus(),
                    textAlign: TextAlign.right,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}'),
                      ),
                    ],
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: successColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    decoration: InputDecoration(
                      prefixText: r'$ ',
                      prefixStyle: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: 3,
                      ),
                    ),
                    onChanged: (_) => _notifyChange(),
                  ),
                ),
              ),

              // Cantidad
              SizedBox(
                width: POSTicketColumns.qtyWidth,
                child: _buildFieldBox(
                  context,
                  tintColor: colors.primary.withValues(alpha: 0.08),
                  focusNode: _cantFocus,
                  child: TextField(
                    controller: _cantCtrl,
                    focusNode: _cantFocus,
                    textInputAction: TextInputAction.done,
                    onEditingComplete: () => _cantFocus.unfocus(),
                    textAlign: TextAlign.center,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}'),
                      ),
                    ],
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 9),
                    ),
                    onChanged: (_) => _notifyChange(),
                  ),
                ),
              ),

              // Total fila
              SizedBox(
                width: POSTicketColumns.totalWidth,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    '\$${_calcularTotal().toStringAsFixed(2)}',
                    textAlign: TextAlign.right,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFieldBox(
    BuildContext context, {
    required Widget child,
    Color? tintColor,
    FocusNode? focusNode,
  }) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg = tintColor ??
        (isDark
            ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
            : colors.surfaceContainerLow);

    if (focusNode == null) {
      return Container(
        margin: const EdgeInsets.all(3),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: baseBg,
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.5),
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      );
    }

    return AnimatedBuilder(
      animation: focusNode,
      builder: (context, widgetChild) {
        final bool isFocused = focusNode.hasFocus;
        return Container(
          margin: const EdgeInsets.all(3),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          decoration: BoxDecoration(
            color: baseBg,
            border: Border.all(
              color: isFocused
                  ? colors.primary
                  : colors.outlineVariant.withValues(alpha: 0.5),
              width: isFocused ? 1.8 : 1.0,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: widgetChild,
        );
      },
      child: child,
    );
  }
}

class _ExcelCell extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final bool isNumeric;
  final bool isInteger;
  final TextAlign align;
  final Function(String) onChanged;
  final Color? textColor;
  final String? placeholder;
  final bool isMonospace;
  final bool isHighlight;

  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final VoidCallback? onEditingComplete;

  const _ExcelCell({
    required this.controller,
    this.enabled = true,
    required this.onChanged,
    this.isNumeric = false,
    this.isInteger = false,
    this.align = TextAlign.center,
    this.textColor,
    this.placeholder,
    this.isMonospace = false,
    this.isHighlight = false,
    this.focusNode,
    this.textInputAction,
    this.onEditingComplete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final style = theme.textTheme.bodySmall!.copyWith(
      fontWeight: FontWeight.w600,
      color: textColor ?? colors.onSurface,
      fontFeatures: isMonospace ? const [FontFeature.tabularFigures()] : null,
    );

    if (!enabled) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: align == TextAlign.center
            ? Alignment.center
            : (align == TextAlign.right
                ? Alignment.centerRight
                : Alignment.centerLeft),
        child: Text(
          controller.text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(color: colors.onSurfaceVariant),
        ),
      );
    }

    final baseBg = isHighlight
        ? colors.primary.withValues(alpha: 0.08)
        : (isDark
            ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
            : colors.surfaceContainerLow);

    final textFieldWidget = TextField(
      controller: controller,
      focusNode: focusNode,
      textInputAction: textInputAction,
      onEditingComplete: onEditingComplete,
      onChanged: onChanged,
      textAlign: align,
      style: style.copyWith(fontWeight: FontWeight.w700),
      keyboardType: isNumeric
          ? TextInputType.numberWithOptions(decimal: !isInteger)
          : TextInputType.text,
      inputFormatters: isNumeric
          ? [
              isInteger
                  ? FilteringTextInputFormatter.digitsOnly
                  : FilteringTextInputFormatter.allow(
                      RegExp(r'^\d+\.?\d{0,2}'),
                    ),
            ]
          : [],
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        border: InputBorder.none,
        hintText: placeholder,
        hintStyle: theme.textTheme.bodySmall?.copyWith(
          color: colors.onSurfaceVariant.withValues(alpha: 0.6),
        ),
      ),
    );

    if (focusNode == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        decoration: BoxDecoration(
          color: baseBg,
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.5),
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: textFieldWidget,
      );
    }

    return AnimatedBuilder(
      animation: focusNode!,
      builder: (context, child) {
        final bool isFocused = focusNode!.hasFocus;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          decoration: BoxDecoration(
            color: baseBg,
            border: Border.all(
              color: isFocused
                  ? colors.primary
                  : colors.outlineVariant.withValues(alpha: 0.5),
              width: isFocused ? 1.8 : 1.0,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: child,
        );
      },
      child: textFieldWidget,
    );
  }
}

class POSTicketEmptyState extends StatelessWidget {
  const POSTicketEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.shopping_cart_outlined,
              size: 46,
              color: colors.primary.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Ticket vacío',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Escanea un código o selecciona productos del catálogo',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}