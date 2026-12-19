import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:frenzos/core/utils/CustomToast.dart';

class ProductDetailModal extends StatefulWidget {
  final ProductoModel producto;

  const ProductDetailModal({super.key, required this.producto});

  @override
  State<ProductDetailModal> createState() => _ProductDetailModalState();
}

class _ProductDetailModalState extends State<ProductDetailModal> {
  int _cantidad = 1;
  String _unidadSeleccionada = 'UNIDAD';
  final FocusNode _modalFocusNode = FocusNode(skipTraversal: true);
  late double _precioBasePorUnidad;

  @override
  void initState() {
    super.initState();
    _precioBasePorUnidad = widget.producto.unidadBase == 'DOCENA'
        ? widget.producto.precio / 12
        : widget.producto.precio;

    if (widget.producto.stock >= 12 && widget.producto.unidadBase == 'DOCENA') {
      _unidadSeleccionada = 'DOCENA';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _modalFocusNode.requestFocus();
  }

  @override
  void dispose() {
    _modalFocusNode.dispose();
    super.dispose();
  }

  bool get _stockMenorA12 => widget.producto.stock < 12;
  bool get _stockAgotado => widget.producto.stock <= 0;

  void _agregarAlCarrito() {
    if (_stockAgotado) {
      ToastService.showError(
        context,
        '${widget.producto.nombre}: Stock agotado (0 unidades)',
      );
      return;
    }

    final unidadesReales = _unidadSeleccionada == 'DOCENA'
        ? _cantidad * 12
        : _cantidad;

    if (unidadesReales > widget.producto.stock) {
      ToastService.showError(
        context,
        'Stock insuficiente. Disponible: ${widget.producto.stock} unidades',
      );
      return;
    }

    final double precioVenta = _unidadSeleccionada == 'DOCENA'
        ? _precioBasePorUnidad * 12
        : _precioBasePorUnidad;

    Navigator.pop(context, {
      'cantidad': _cantidad,
      'tipo': _unidadSeleccionada,
      'precio': precioVenta,
      'precioPorUnidad': _precioBasePorUnidad,
      'unidadesReales': unidadesReales,
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final handledKeys = {
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.escape,
    };

    if (!handledKeys.contains(key)) return KeyEventResult.ignored;

    if (event is KeyDownEvent) {
      if (key == LogicalKeyboardKey.escape) {
        Navigator.pop(context);
        return KeyEventResult.handled;
      }
      if (_stockAgotado) return KeyEventResult.handled;

      if (key == LogicalKeyboardKey.arrowLeft &&
          !_stockMenorA12 &&
          _unidadSeleccionada == 'DOCENA') {
        setState(() {
          _unidadSeleccionada = 'UNIDAD';
          _cantidad = 1;
        });
      } else if (key == LogicalKeyboardKey.arrowRight &&
          !_stockMenorA12 &&
          _unidadSeleccionada == 'UNIDAD') {
        setState(() {
          _unidadSeleccionada = 'DOCENA';
          _cantidad = 1;
        });
      } else if (key == LogicalKeyboardKey.arrowUp) {
        final unidadesReales = _unidadSeleccionada == 'DOCENA'
            ? (_cantidad + 1) * 12
            : _cantidad + 1;
        if (unidadesReales <= widget.producto.stock) {
          setState(() => _cantidad++);
        }
      } else if (key == LogicalKeyboardKey.arrowDown && _cantidad > 1) {
        setState(() => _cantidad--);
      } else if (key == LogicalKeyboardKey.enter) {
        _agregarAlCarrito();
      }
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final product = widget.producto;
    final currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
    final byDozen = _unidadSeleccionada == 'DOCENA';
    final unitsPerItem = byDozen ? 12 : 1;
    final maximum = product.stock ~/ unitsPerItem;

    return Focus(
      focusNode: _modalFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: WorkDialog(
        width: 480,
        title: product.nombre,
        icon: Icons.inventory_2_outlined,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [
                if (product.sku?.isNotEmpty == true) 'SKU ${product.sku}',
                if (product.categoria.isNotEmpty) product.categoria,
                '${product.stock} unidades en existencia',
              ].join(' · '),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (_stockAgotado)
              Text('Producto agotado', style: TextStyle(color: colors.error))
            else ...[
              Text('Unidad de venta', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final (index, unit) in const [
                    'UNIDAD',
                    'DOCENA',
                  ].indexed) ...[
                    if (index > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _unitOption(
                        context,
                        unit,
                        currency.format(
                          _precioBasePorUnidad * (unit == 'DOCENA' ? 12 : 1),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Cantidad'),
                  IconButton.outlined(
                    tooltip: 'Reducir cantidad',
                    onPressed: _cantidad > 1
                        ? () => setState(() => _cantidad--)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Text('$_cantidad', style: theme.textTheme.titleMedium),
                  IconButton.outlined(
                    tooltip: 'Aumentar cantidad',
                    onPressed: _cantidad < maximum
                        ? () => setState(() => _cantidad++)
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Text(
                'Precio por ${byDozen ? 'docena' : 'unidad'} · ${currency.format(_precioBasePorUnidad * unitsPerItem)}',
              ),
              Text(
                'Total ${currency.format(_precioBasePorUnidad * unitsPerItem * _cantidad)}',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colors.primary,
                ),
              ),
            ],
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _stockAgotado ? null : _agregarAlCarrito,
            child: const Text('Agregar al ticket'),
          ),
        ],
      ),
    );
  }

  Widget _unitOption(BuildContext context, String unit, String price) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dozen = unit == 'DOCENA';
    final enabled = !dozen || !_stockMenorA12;
    final selected = _unidadSeleccionada == unit;
    final foreground = selected ? colors.onPrimaryContainer : colors.onSurface;

    return Semantics(
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () => setState(() {
                  _unidadSeleccionada = unit;
                  _cantidad = 1;
                })
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Column(
              children: [
                Icon(
                  dozen ? Icons.grid_view_rounded : Icons.crop_square_rounded,
                  color: enabled ? colors.primary : colors.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(height: 4),
                Text(
                  dozen ? 'Docena' : 'Unidad',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: foreground,
                  ),
                ),
                Text(
                  enabled ? price : 'Stock insuficiente',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
