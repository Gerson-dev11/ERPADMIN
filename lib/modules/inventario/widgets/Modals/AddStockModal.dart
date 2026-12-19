import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/sandri_segmented_control.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';
import 'package:provider/provider.dart';

class AddStockModal extends StatefulWidget {
  final Map<String, dynamic> producto;
  final VoidCallback onStockAdded;
  final VoidCallback onFocusScanner;

  const AddStockModal({
    super.key,
    required this.producto,
    required this.onStockAdded,
    required this.onFocusScanner,
  });

  @override
  State<AddStockModal> createState() => _AddStockModalState();
}

class _AddStockModalState extends State<AddStockModal> {
  final TextEditingController _cantidadController = TextEditingController();
  final FocusNode _cantidadFocus = FocusNode();
  String _unidadSeleccionada = 'UNIDAD';
  bool _isLoading = false;

  static const int MAX_UNIDADES_PERMITIDAS = 9999;
  static const int MAX_DIGITOS = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _cantidadFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    _cantidadFocus.dispose();
    super.dispose();
  }

  int get _stockActual {
    final raw = widget.producto['stock'];
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  int get _cantidadIngresada => int.tryParse(_cantidadController.text) ?? 0;

  int get _cantidadFinal {
    return _unidadSeleccionada == 'DOCENA'
        ? _cantidadIngresada * 12
        : _cantidadIngresada;
  }

  bool get _isCantidadValida {
    final total = _cantidadFinal;
    return total > 0 && total <= MAX_UNIDADES_PERMITIDAS;
  }

  Future<void> _submitAddStock() async {
    if (!_isCantidadValida || _isLoading) return;

    setState(() => _isLoading = true);
    try {
      final viewModel = context.read<ProductoViewModel>();
      final result = await viewModel.addStockToProduct(
        sku: widget.producto['sku'],
        cantidad: int.parse(_cantidadController.text),
        unidad: _unidadSeleccionada,
      );

      if (mounted) {
        if (result != null) {
          Navigator.pop(context);
          widget.onStockAdded();
          ToastService.showSuccess(
            context,
            'Stock agregado · Nuevo total: ${result['nuevoStock']}',
          );
          widget.onFocusScanner();
        } else {
          ToastService.showError(
            context,
            viewModel.errorMessage ?? 'Error al actualizar el inventario',
          );
        }
      }
    } catch (e) {
      if (mounted) ToastService.showError(context, 'Error crítico: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleInputChange(String text) {
    if (text.isEmpty) return;

    final int? cant = int.tryParse(text);
    if (cant == null) return;

    final int total = _unidadSeleccionada == 'DOCENA' ? cant * 12 : cant;
    if (total > MAX_UNIDADES_PERMITIDAS) {
      final int maxInput = _unidadSeleccionada == 'DOCENA'
          ? (MAX_UNIDADES_PERMITIDAS / 12).floor()
          : MAX_UNIDADES_PERMITIDAS;

      _cantidadController.text = maxInput.toString();
      _cantidadController.selection = TextSelection.fromPosition(
        TextPosition(offset: _cantidadController.text.length),
      );
      HapticFeedback.vibrate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final successColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!_isLoading) Navigator.pop(context);
        },
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (_isCantidadValida && !_isLoading) _submitAddStock();
        },
      },
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _cantidadController,
        builder: (context, _, _) {
          final totalAgregar = _cantidadFinal;
          final excedido = totalAgregar > MAX_UNIDADES_PERMITIDAS;
          final stockResultante = _stockActual + totalAgregar;
          final nombre =
              widget.producto['nombre']?.toString().trim() ?? 'Producto';
          final sku = widget.producto['sku']?.toString().trim() ?? 'SIN SKU';

          return WorkDialog(
            size: WorkDialogSize.compact,
            title: 'Agregar existencias',
            icon: Icons.add_box_outlined,
            busy: _isLoading,
            onClose: () {
              Navigator.pop(context);
              widget.onFocusScanner();
            },
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'SKU: $sku',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Unidad de ingreso',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                SandriSegmentedControl<String>(
                  enabled: !_isLoading,
                  selected: _unidadSeleccionada,
                  options: const [
                    SandriSegmentOption(
                      value: 'UNIDAD',
                      label: 'Unidad',
                      icon: Icons.inventory_2_outlined,
                    ),
                    SandriSegmentOption(
                      value: 'DOCENA',
                      label: 'Docena (12)',
                      icon: Icons.layers_outlined,
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _unidadSeleccionada = value);
                    _cantidadFocus.requestFocus();
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  'Cantidad a agregar',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _cantidadController,
                  focusNode: _cantidadFocus,
                  enabled: !_isLoading,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(MAX_DIGITOS),
                  ],
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: excedido ? colors.error : colors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    filled: true,
                    fillColor: colors.surfaceContainerLow,
                    suffixText:
                        _unidadSeleccionada == 'DOCENA' ? 'docenas' : 'unidades',
                    errorText: excedido
                        ? 'Máximo $MAX_UNIDADES_PERMITIDAS unidades por ingreso'
                        : null,
                  ),
                  onChanged: _handleInputChange,
                  onSubmitted: (_) {
                    if (_isCantidadValida && !_isLoading) _submitAddStock();
                  },
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: excedido
                        ? colors.errorContainer.withValues(alpha: 0.25)
                        : colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: excedido
                          ? colors.error.withValues(alpha: 0.4)
                          : colors.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StockMetric(
                          label: 'Stock actual',
                          value: '$_stockActual',
                          valueColor: colors.onSurface,
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                      Expanded(
                        child: _StockMetric(
                          label: 'Cantidad',
                          value: '+$totalAgregar',
                          valueColor:
                              excedido ? colors.error : colors.primary,
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                      Expanded(
                        child: _StockMetric(
                          label: 'Stock resultante',
                          value: '$stockResultante',
                          valueColor: excedido ? colors.error : successColor,
                          emphasize: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              OutlinedButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        Navigator.pop(context);
                        widget.onFocusScanner();
                      },
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed:
                    _isCantidadValida && !_isLoading ? _submitAddStock : null,
                child: Text(_isLoading ? 'Guardando…' : 'Agregar stock'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StockMetric extends StatelessWidget {
  const _StockMetric({
    required this.label,
    required this.value,
    required this.valueColor,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          textAlign: TextAlign.center,
          style: (emphasize
                  ? theme.textTheme.titleMedium
                  : theme.textTheme.titleSmall)
              ?.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
