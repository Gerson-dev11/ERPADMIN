import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:frenzos/modules/inventario/Utils/TableUtils.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';
import 'package:frenzos/modules/inventario/widgets/Modals/AddStockModal.dart';
import 'package:frenzos/modules/inventario/widgets/PaginationWidget.dart';
import 'package:provider/provider.dart';

class ProductTableWidget extends StatelessWidget {
  final List<ProductoModel> products;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int totalItems;
  final String? errorMessage;

  final bool isShowingScanned;
  final Map<String, dynamic>? scannedProduct;
  final VoidCallback onClearScanned;

  final ScrollController verticalScroll;
  final ScrollController horizontalScroll;

  final Function(ProductoModel)? onEdit;
  final Function(ProductoModel)? onDelete;
  final VoidCallback onRefresh;

  const ProductTableWidget({
    super.key,
    required this.products,
    required this.isLoading,
    required this.isLoadingMore,
    required this.hasMore,
    required this.totalItems,
    this.errorMessage,
    required this.isShowingScanned,
    this.scannedProduct,
    required this.onClearScanned,
    required this.verticalScroll,
    required this.horizontalScroll,
    required this.onEdit,
    required this.onDelete,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final viewModel = _maybeWatchViewModel(context);
    return WorkSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isShowingScanned) TableUtils.buildScannedBanner(onClearScanned),
          Expanded(child: _buildContent(context)),
          if (viewModel != null && totalItems > 0 && !isLoading)
            _InventoryPaginationFooter(
              visibleCount: products.length,
              totalItems: totalItems,
              viewModel: viewModel,
            ),
        ],
      ),
    );
  }

  ProductoViewModel? _maybeWatchViewModel(BuildContext context) {
    try {
      return context.watch<ProductoViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isLoading && products.isEmpty) {
      return _buildSkeletonTable(context);
    }

    if (products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 42,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No se encontraron productos',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Intenta ajustar los filtros o recargar el catálogo.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Recargar inventario'),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < SandriLayout.table) {
          return ListView.separated(
            controller: verticalScroll,
            itemCount: products.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final product = products[index];
              return WorkListRow(
                title: product.nombre,
                subtitle: '${product.sku} · ${product.categoria}',
                detail: Text('${product.stock} en existencia'),
                trailing: onEdit == null && onDelete == null ? null : PopupMenuButton<String>(
                  tooltip: 'Acciones del producto',
                  onSelected: (value) {
                    switch (value) {
                      case 'stock': _showAddStockModal(context, product);
                      case 'edit': onEdit?.call(product);
                      case 'delete': onDelete?.call(product);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'stock', child: Text('Agregar stock')),
                    if (onEdit != null)
                      const PopupMenuItem(value: 'edit', child: Text('Editar')),
                    if (onDelete != null)
                      const PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                  ],
                ),
              );
            },
          );
        }
        const double minTableWidth = 820.0;
        final double actualWidth = constraints.maxWidth > minTableWidth
            ? constraints.maxWidth
            : minTableWidth;

        return Scrollbar(
          controller: horizontalScroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: horizontalScroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: actualWidth,
              child: Column(
                children: [
                  _buildCustomHeader(context),
                  Expanded(
                    child: Scrollbar(
                      controller: verticalScroll,
                      thumbVisibility: true,
                      child: ListView.builder(
                        controller: verticalScroll,
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final prod = products[index];
                          final isScanned = isShowingScanned &&
                              prod.sku == scannedProduct?['sku'];
                          return _ProductTableRow(
                            product: prod,
                            isScanned: isScanned,
                            canManage: onEdit != null || onDelete != null,
                            onAddStock: () => _showAddStockModal(context, prod),
                            onEdit: onEdit != null ? () => onEdit!(prod) : null,
                            onDelete:
                                onDelete != null ? () => onDelete!(prod) : null,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCell(
    Widget child,
    int flex, {
    Alignment alignment = Alignment.centerLeft,
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: alignment,
        child: child,
      ),
    );
  }

  Widget _buildCustomHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final headerStyle = theme.textTheme.labelSmall?.copyWith(
      color: colorScheme.primary,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.6,
    );

    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
            : colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
      ),
      child: Row(
        children: [
          _buildCell(Text('PRODUCTO', style: headerStyle), 5),
          _buildCell(Text('CATEGORÍA', style: headerStyle), 2),
          _buildCell(Text('UNIDAD', style: headerStyle), 2),
          _buildCell(
            Text('STOCK', style: headerStyle),
            2,
            alignment: Alignment.centerRight,
          ),
          _buildCell(
            Text('PRECIO', style: headerStyle),
            2,
            alignment: Alignment.centerRight,
          ),
          if (onEdit != null || onDelete != null)
            _buildCell(
              Text('ACCIONES', style: headerStyle),
              2,
              alignment: Alignment.center,
            ),
        ],
      ),
    );
  }

  void _showAddStockModal(BuildContext context, ProductoModel product) {
    showDialog(
      context: context,
      builder: (context) => AddStockModal(
        producto: product.toJson(),
        onStockAdded: onRefresh,
        onFocusScanner: () {},
      ),
    );
  }

  Widget _buildSkeletonTable(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double actualWidth = constraints.maxWidth > 820.0
            ? constraints.maxWidth
            : 820.0;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: SizedBox(
            width: actualWidth,
            child: StaggeredSkeletonList(
              itemCount: 10,
              spacing: 0,
              header: Container(
                height: 42,
                color: isDark
                    ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
                    : colorScheme.surfaceContainerLow,
                child: Row(
                  children: [
                    _buildCell(
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: _SkeletonBox(width: 112, height: 11),
                      ),
                      5,
                    ),
                    _buildCell(
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: _SkeletonBox(width: 72, height: 11),
                      ),
                      2,
                    ),
                    _buildCell(
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: _SkeletonBox(width: 58, height: 11),
                      ),
                      2,
                    ),
                    _buildCell(
                      const _SkeletonBox(width: 44, height: 11),
                      2,
                      alignment: Alignment.centerRight,
                    ),
                    _buildCell(
                      const _SkeletonBox(width: 48, height: 11),
                      2,
                      alignment: Alignment.centerRight,
                    ),
                    if (onEdit != null || onDelete != null)
                      _buildCell(
                        const _SkeletonBox(width: 66, height: 11),
                        2,
                        alignment: Alignment.center,
                      ),
                  ],
                ),
              ),
              itemBuilder: (context, index) => Container(
                height: 54,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    _buildCell(
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SkeletonBox(
                            width: index.isEven ? 190 : 155,
                            height: 14,
                          ),
                          const SizedBox(height: 5),
                          const _SkeletonBox(width: 82, height: 11),
                        ],
                      ),
                      5,
                    ),
                    _buildCell(
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: SkeletonBone(
                          width: 84,
                          height: 24,
                          borderRadius: 999,
                        ),
                      ),
                      2,
                    ),
                    _buildCell(
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: SkeletonBone(
                          width: 76,
                          height: 24,
                          borderRadius: 999,
                        ),
                      ),
                      2,
                    ),
                    _buildCell(
                      const SkeletonBone(
                        width: 38,
                        height: 22,
                        borderRadius: 999,
                      ),
                      2,
                      alignment: Alignment.centerRight,
                    ),
                    _buildCell(
                      const _SkeletonBox(width: 56, height: 15),
                      2,
                      alignment: Alignment.centerRight,
                    ),
                    if (onEdit != null || onDelete != null)
                      _buildCell(
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _SkeletonBox(width: 26, height: 26),
                            SizedBox(width: 6),
                            _SkeletonBox(width: 26, height: 26),
                            SizedBox(width: 6),
                            _SkeletonBox(width: 26, height: 26),
                          ],
                        ),
                        2,
                        alignment: Alignment.center,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProductTableRow extends StatefulWidget {
  const _ProductTableRow({
    required this.product,
    required this.isScanned,
    required this.canManage,
    required this.onAddStock,
    this.onEdit,
    this.onDelete,
  });

  final ProductoModel product;
  final bool isScanned;
  final bool canManage;
  final VoidCallback onAddStock;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  State<_ProductTableRow> createState() => _ProductTableRowState();
}

class _ProductTableRowState extends State<_ProductTableRow> {
  bool _hovered = false;

  Widget _cell(
    Widget child,
    int flex, {
    Alignment alignment = Alignment.centerLeft,
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: alignment,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final prod = widget.product;

    final successColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final lowStock = prod.stock <= 5;

    final rowBg = widget.isScanned
        ? successColor.withValues(alpha: 0.12)
        : (_hovered
            ? colorScheme.primary.withValues(alpha: isDark ? 0.08 : 0.04)
            : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 54),
        decoration: BoxDecoration(
          color: rowBg,
          border: Border(
            bottom: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            _cell(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    prod.nombre,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          widget.isScanned ? FontWeight.w800 : FontWeight.w600,
                      color:
                          widget.isScanned ? successColor : colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      prod.sku ?? 'SIN SKU',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 10.5,
                        color: widget.isScanned
                            ? successColor
                            : colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              5,
            ),
            _cell(_buildCategoryChip(context, prod.categoria), 2),
            _cell(_buildUnitChip(context, prod.unidadBase), 2),
            _cell(
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: lowStock
                      ? colorScheme.error.withValues(alpha: 0.13)
                      : colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '${prod.stock}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: lowStock
                        ? colorScheme.error
                        : colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              2,
              alignment: Alignment.centerRight,
            ),
            _cell(
              Text(
                '\$${prod.precio.toStringAsFixed(2)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: successColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              2,
              alignment: Alignment.centerRight,
            ),
            if (widget.canManage)
              _cell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _RowActionIcon(
                      tooltip: 'Agregar existencias',
                      icon: Icons.add_box_outlined,
                      color: isDark
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFF0284C7),
                      onTap: widget.onAddStock,
                    ),
                    if (widget.onEdit != null) ...[
                      const SizedBox(width: 6),
                      _RowActionIcon(
                        tooltip: 'Editar producto',
                        icon: Icons.edit_outlined,
                        color: colorScheme.primary,
                        onTap: widget.onEdit!,
                      ),
                    ],
                    if (widget.onDelete != null) ...[
                      const SizedBox(width: 6),
                      _RowActionIcon(
                        tooltip: 'Eliminar producto',
                        icon: Icons.delete_outline_rounded,
                        color: colorScheme.error,
                        onTap: widget.onDelete!,
                      ),
                    ],
                  ],
                ),
                2,
                alignment: Alignment.center,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChip(BuildContext context, String categoria) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color baseColor = switch (categoria.toUpperCase()) {
      'MUJER' => const Color(0xFFEC4899),
      'HOMBRE' => const Color(0xFF3B82F6),
      'NIÑOS' => const Color(0xFF10B981),
      'NIÑAS' => const Color(0xFFA855F7),
      'CALZADO' => const Color(0xFFF59E0B),
      _ => Theme.of(context).colorScheme.primary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        categoria,
        style: TextStyle(
          color: isDark ? baseColor.withValues(alpha: 0.95) : baseColor,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildUnitChip(BuildContext context, String unidad) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDozen = unidad.toUpperCase() == 'DOCENA';
    final baseColor =
        isDozen ? const Color(0xFFF59E0B) : const Color(0xFF10B981);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDozen ? Icons.layers_rounded : Icons.shopping_bag_outlined,
            size: 13,
            color: baseColor,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              unidad,
              style: TextStyle(
                color: baseColor,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _RowActionIcon extends StatelessWidget {
  const _RowActionIcon({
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
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 17, color: color),
          ),
        ),
      ),
    );
  }
}

class _InventoryPaginationFooter extends StatelessWidget {
  const _InventoryPaginationFooter({
    required this.visibleCount,
    required this.totalItems,
    required this.viewModel,
  });

  final int visibleCount;
  final int totalItems;
  final ProductoViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.55)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final summary = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Mostrando $visibleCount de $totalItems productos',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 148,
                  child: SandriDropdownSelector<int>(
                    height: 36,
                    radius: 8,
                    selectedValue: viewModel.itemsPerPage,
                    options: const [
                      SandriDropdownOption(value: 10, label: '10 por página'),
                      SandriDropdownOption(value: 13, label: '13 por página'),
                      SandriDropdownOption(value: 25, label: '25 por página'),
                      SandriDropdownOption(value: 50, label: '50 por página'),
                      SandriDropdownOption(value: 100, label: '100 por página'),
                    ],
                    onSelected: viewModel.changeItemsPerPage,
                  ),
                ),
              ],
            );

            if (constraints.maxWidth < SandriLayout.compact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  summary,
                  if (viewModel.totalPages > 1) ...[
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerRight,
                      child: PaginationWidget(),
                    ),
                  ],
                ],
              );
            }

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                summary,
                const PaginationWidget(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double width;
  final double height;

  const _SkeletonBox({
    this.width = double.infinity,
    this.height = 16,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonBone(
      width: width,
      height: height,
      borderRadius: 6,
    );
  }
}