import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';
import 'package:frenzos/modules/inventario/widgets/Utils/Forms.dart';
import 'package:provider/provider.dart';

class UpdateStockModal extends StatefulWidget {
  final Map<String, dynamic> producto;
  final List<String> categoriasDisponibles;
  final VoidCallback onStockUpdated;
  final VoidCallback onFocusScanner;

  const UpdateStockModal({
    super.key,
    required this.producto,
    required this.categoriasDisponibles,
    required this.onStockUpdated,
    required this.onFocusScanner,
  });

  @override
  State<UpdateStockModal> createState() => _UpdateStockModalState();
}

class _UpdateStockModalState extends State<UpdateStockModal> {
  final _formData = UpdateStockFormData();

  static const int MAX_SKU_LENGTH = 20;
  static const int MAX_NOMBRE_LENGTH = 50;
  static const int MAX_CATEGORIA_LENGTH = 30;
  static const int MAX_PRECIO_DIGITS = 3; // Límite de 999
  static const int MAX_STOCK_DIGITS = 4; // Límite de 9999

  final FocusNode _skuFocus = FocusNode();
  final FocusNode _nombreFocus = FocusNode();
  final FocusNode _precioFocus = FocusNode();
  final FocusNode _stockFocus = FocusNode();

  late Map<LogicalKeySet, VoidCallback> _keyBindings;
  late List<String> _categoriasLocales;

  @override
  void initState() {
    super.initState();
    _categoriasLocales = List.from(widget.categoriasDisponibles);
    _formData.initializeFromProduct(widget.producto);
    _validateInitialValues();
    _initializeKeyBindings();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nombreFocus.requestFocus();
    });
  }

  void _initializeKeyBindings() {
    _keyBindings = {
      LogicalKeySet(LogicalKeyboardKey.escape): () {
        if (!_formData.isActualizando) Navigator.pop(context);
      },
      LogicalKeySet(LogicalKeyboardKey.f2): _selectAllCurrentField,
    };
  }

  void _ejecutarCambioUnidad(String nuevaUnidad) {
    if (_formData.tipoEmpaque == nuevaUnidad) return;

    setState(() {
      int stockFisicoActual = 0;
      if (_formData.tipoEmpaque == 'DOCENA') {
        stockFisicoActual =
            (int.tryParse(_formData.docenasController.text) ?? 0) * 12;
      } else {
        stockFisicoActual = int.tryParse(_formData.unidadesController.text) ?? 0;
      }

      _formData.tipoEmpaque = nuevaUnidad;

      if (nuevaUnidad == 'DOCENA') {
        final docenas = stockFisicoActual ~/ 12;
        _formData.docenasController.text = docenas.toString();
        _formData.unidadesController.clear();
      } else {
        _formData.unidadesController.text = stockFisicoActual.toString();
        _formData.docenasController.clear();
      }
    });
  }

  void _selectAllCurrentField() {
    if (_skuFocus.hasFocus) {
      _formData.skuController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _formData.skuController.text.length,
      );
    } else if (_nombreFocus.hasFocus) {
      _formData.nombreController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _formData.nombreController.text.length,
      );
    } else if (_precioFocus.hasFocus) {
      _formData.precioVentaController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _formData.precioVentaController.text.length,
      );
    } else if (_stockFocus.hasFocus) {
      final controller = _formData.tipoEmpaque == 'DOCENA'
          ? _formData.docenasController
          : _formData.unidadesController;
      controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: controller.text.length,
      );
    }
  }

  void _validateInitialValues() {
    if (!_categoriasLocales.contains(_formData.categoria)) {
      if (_formData.categoria.isNotEmpty) {
        _categoriasLocales.add(_formData.categoria);
      } else {
        _formData.categoria = 'GENERAL';
      }
    }

    if (_formData.skuController.text.length > MAX_SKU_LENGTH) {
      _formData.skuController.text =
          _formData.skuController.text.substring(0, MAX_SKU_LENGTH);
    }

    if (_formData.nombreController.text.length > MAX_NOMBRE_LENGTH) {
      _formData.nombreController.text =
          _formData.nombreController.text.substring(0, MAX_NOMBRE_LENGTH);
    }
  }

  @override
  void dispose() {
    _formData.dispose();
    _skuFocus.dispose();
    _nombreFocus.dispose();
    _precioFocus.dispose();
    _stockFocus.dispose();
    super.dispose();
  }

  Future<void> _guardarCambios() async {
    final sku = _formData.skuController.text.trim().toUpperCase();
    if (sku.isEmpty) {
      ToastService.showError(context, 'El SKU es obligatorio');
      _skuFocus.requestFocus();
      return;
    }

    if (sku.length > MAX_SKU_LENGTH) {
      ToastService.showError(
        context,
        'El SKU no puede exceder los $MAX_SKU_LENGTH caracteres',
      );
      _skuFocus.requestFocus();
      return;
    }

    final nombre = _formData.nombreController.text.trim().toUpperCase();
    if (nombre.isEmpty) {
      ToastService.showError(context, 'El nombre es obligatorio');
      _nombreFocus.requestFocus();
      return;
    }

    if (nombre.length > MAX_NOMBRE_LENGTH) {
      ToastService.showError(
        context,
        'El nombre no puede exceder los $MAX_NOMBRE_LENGTH caracteres',
      );
      _nombreFocus.requestFocus();
      return;
    }

    final precioText = _formData.precioVentaController.text.trim();
    if (precioText.isEmpty) {
      ToastService.showError(context, 'El precio es obligatorio');
      _precioFocus.requestFocus();
      return;
    }

    final precio = double.tryParse(precioText) ?? 0;
    if (precio <= 0 || precio > 999.99) {
      ToastService.showError(
        context,
        'El precio debe ser mayor a \$0 y máximo \$999.99',
      );
      _precioFocus.requestFocus();
      return;
    }

    final stockText = _formData.tipoEmpaque == 'DOCENA'
        ? _formData.docenasController.text.trim()
        : _formData.unidadesController.text.trim();

    if (stockText.isEmpty) {
      ToastService.showError(context, 'El stock es obligatorio');
      _stockFocus.requestFocus();
      return;
    }

    final int stockAEnviar =
        _formData.tipoEmpaque == 'DOCENA' ? _formData.docenas : _formData.unidades;

    if (stockAEnviar < 0 || stockAEnviar > 9999) {
      ToastService.showError(context, 'El stock debe ser de 0 a 9,999');
      _stockFocus.requestFocus();
      return;
    }

    if (_formData.categoria.length > MAX_CATEGORIA_LENGTH) {
      ToastService.showError(
        context,
        'La categoría no puede exceder los $MAX_CATEGORIA_LENGTH caracteres',
      );
      return;
    }

    setState(() => _formData.isActualizando = true);

    try {
      final viewModel = context.read<ProductoViewModel>();
      final updates = {
        'sku': sku,
        'nombre': nombre,
        'categoria': _formData.categoria,
        'unidad_base': _formData.tipoEmpaque,
        'stock': stockAEnviar,
        'precio': precio,
      };

      final originalSku = widget.producto['sku']?.toString() ?? '';
      final success = await viewModel.updateProduct(originalSku, updates);

      if (!mounted) return;
      if (success) {
        Navigator.pop(context);
        widget.onStockUpdated();
        ToastService.showSuccess(context, 'Producto actualizado correctamente');
        widget.onFocusScanner();
      } else {
        ToastService.showError(
          context,
          viewModel.errorMessage ?? 'Error al actualizar',
        );
      }
    } catch (e) {
      if (mounted) ToastService.showError(context, 'Error crítico: $e');
    } finally {
      if (mounted) setState(() => _formData.isActualizando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _formData.isActualizando;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final stockController = _formData.tipoEmpaque == 'DOCENA'
        ? _formData.docenasController
        : _formData.unidadesController;

    return CallbackShortcuts(
      bindings: _keyBindings,
      child: WorkDialog(
        size: WorkDialogSize.medium,
        title: 'Editar producto',
        icon: Icons.edit_outlined,
        busy: busy,
        onClose: () {
          Navigator.pop(context);
          widget.onFocusScanner();
        },
        body: LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 420;

            final nombreField = _FormFieldGroup(
              label: 'Información general',
              child: TextField(
                controller: _formData.nombreController,
                focusNode: _nombreFocus,
                enabled: !busy,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(MAX_NOMBRE_LENGTH),
                  UpperCaseTextFormatter(),
                ],
                onSubmitted: (_) => _skuFocus.requestFocus(),
                decoration: InputDecoration(
                  hintText: 'Nombre del producto (máx. $MAX_NOMBRE_LENGTH)',
                  filled: true,
                  fillColor: colors.surfaceContainerLow,
                ),
              ),
            );

            final skuField = _FormFieldGroup(
              label: 'SKU',
              child: TextField(
                controller: _formData.skuController,
                focusNode: _skuFocus,
                enabled: !busy,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(MAX_SKU_LENGTH),
                  UpperCaseTextFormatter(),
                ],
                onSubmitted: (_) => _precioFocus.requestFocus(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  hintText: 'Código SKU',
                  filled: true,
                  fillColor: colors.surfaceContainerLow,
                ),
              ),
            );

            final precioField = _FormFieldGroup(
              label: 'Precio',
              child: TextField(
                controller: _formData.precioVentaController,
                focusNode: _precioFocus,
                enabled: !busy,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  _NumericRangeFormatter(
                    maxDigits: MAX_PRECIO_DIGITS,
                    isInteger: false,
                  ),
                ],
                onChanged: (value) {
                  final parsed = double.tryParse(value);
                  if (parsed != null && parsed > 999.99) {
                    _formData.precioVentaController.text = '999.99';
                    _formData.precioVentaController.selection =
                        TextSelection.fromPosition(
                      TextPosition(
                        offset: _formData.precioVentaController.text.length,
                      ),
                    );
                  }
                },
                onSubmitted: (_) => _stockFocus.requestFocus(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  prefixText: '\$ ',
                  hintText: '0.00',
                  filled: true,
                  fillColor: colors.surfaceContainerLow,
                ),
              ),
            );

            final categoriaField = _FormFieldGroup(
              label: 'Categoría',
              child: SandriDropdownSelector<String>(
                height: SandriLayout.control,
                radius: SandriLayout.radius,
                enabled: !busy,
                selectedValue: _categoriasLocales.contains(_formData.categoria)
                    ? _formData.categoria
                    : _categoriasLocales.first,
                options: [
                  for (final cat in _categoriasLocales)
                    SandriDropdownOption(value: cat, label: cat),
                ],
                onSelected: (val) => setState(() => _formData.categoria = val),
              ),
            );

            final unidadField = _FormFieldGroup(
              label: 'Unidad',
              child: SandriDropdownSelector<String>(
                height: SandriLayout.control,
                radius: SandriLayout.radius,
                enabled: !busy,
                selectedValue: _formData.tipoEmpaque,
                options: const [
                  SandriDropdownOption(value: 'UNIDAD', label: 'Unidad'),
                  SandriDropdownOption(value: 'DOCENA', label: 'Docena'),
                ],
                onSelected: _ejecutarCambioUnidad,
              ),
            );

            final stockField = _FormFieldGroup(
              label: _formData.tipoEmpaque == 'DOCENA'
                  ? 'Existencias (en docenas)'
                  : 'Existencias (en unidades)',
              child: TextField(
                controller: stockController,
                focusNode: _stockFocus,
                enabled: !busy,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  _NumericRangeFormatter(
                    maxDigits: MAX_STOCK_DIGITS,
                    isInteger: true,
                  ),
                ],
                onSubmitted: (_) => _guardarCambios(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  suffixText: _formData.tipoEmpaque == 'DOCENA' ? 'doc' : 'und',
                  filled: true,
                  fillColor: colors.surfaceContainerLow,
                ),
              ),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                nombreField,
                const SizedBox(height: 14),
                if (twoColumns) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: skuField),
                      const SizedBox(width: 12),
                      Expanded(child: precioField),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: categoriaField),
                      const SizedBox(width: 12),
                      Expanded(child: unidadField),
                    ],
                  ),
                  const SizedBox(height: 14),
                  stockField,
                ] else ...[
                  skuField,
                  const SizedBox(height: 12),
                  precioField,
                  const SizedBox(height: 12),
                  categoriaField,
                  const SizedBox(height: 12),
                  unidadField,
                  const SizedBox(height: 12),
                  stockField,
                ],
              ],
            );
          },
        ),
        actions: [
          OutlinedButton(
            onPressed: busy
                ? null
                : () {
                    Navigator.pop(context);
                    widget.onFocusScanner();
                  },
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: busy ? null : _guardarCambios,
            child: Text(busy ? 'Guardando…' : 'Guardar cambios'),
          ),
        ],
      ),
    );
  }
}

class _FormFieldGroup extends StatelessWidget {
  const _FormFieldGroup({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _NumericRangeFormatter extends TextInputFormatter {
  final int maxDigits;
  final bool isInteger;

  _NumericRangeFormatter({required this.maxDigits, required this.isInteger});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    final newText = newValue.text;
    if (isInteger) {
      if (newText.length > maxDigits) return oldValue;
    } else {
      if (newText.contains('.')) {
        final parts = newText.split('.');
        if (parts[0].length > maxDigits) return oldValue;
        if (parts.length > 1 && parts[1].length > 2) return oldValue;
      } else {
        if (newText.length > maxDigits) return oldValue;
      }
    }

    return newValue;
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
