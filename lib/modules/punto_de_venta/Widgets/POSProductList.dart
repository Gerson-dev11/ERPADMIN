import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';

class POSProductList extends StatefulWidget {
  final List<ProductoModel> productos;
  final Function(ProductoModel) onProductTap;
  final bool isLoading;
  final bool isNavigationActive;
  final bool isDisabled;
  final VoidCallback onExitNavigation;
  final VoidCallback onActivateNavigation;
  final VoidCallback? onRefresh;

  const POSProductList({
    super.key,
    required this.productos,
    required this.onProductTap,
    this.isLoading = false,
    this.isNavigationActive = false,
    this.isDisabled = false,
    required this.onExitNavigation,
    required this.onActivateNavigation,
    this.onRefresh,
  });

  @override
  State<POSProductList> createState() => _POSProductListState();
}

class _POSProductListState extends State<POSProductList> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _containerFocusNode = FocusNode(skipTraversal: true);
  int _selectedIndex = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    _containerFocusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (widget.isDisabled || !widget.isNavigationActive) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final isNavKey = key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.tab;

    if (!isNavKey) return KeyEventResult.ignored;

    if (event is KeyDownEvent && widget.productos.isNotEmpty) {
      if (key == LogicalKeyboardKey.arrowDown) {
        if (_selectedIndex < widget.productos.length - 1) {
          setState(() => _selectedIndex++);
          _scrollToSelectedItem();
        }
      } else if (key == LogicalKeyboardKey.arrowUp) {
        if (_selectedIndex > 0) {
          setState(() => _selectedIndex--);
          _scrollToSelectedItem();
        }
      } else if (key == LogicalKeyboardKey.enter) {
        if (_selectedIndex >= 0 && _selectedIndex < widget.productos.length) {
          widget.onProductTap(widget.productos[_selectedIndex]);
        }
      } else if (key == LogicalKeyboardKey.escape ||
          key == LogicalKeyboardKey.tab) {
        widget.onExitNavigation();
        setState(() => _selectedIndex = -1);
      }
    }
    return KeyEventResult.handled;
  }

  void _scrollToSelectedItem() {
    if (_selectedIndex >= 0 && _selectedIndex < widget.productos.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        const double itemHeight = 84.0;
        final double scrollOffset = _selectedIndex * itemHeight;
        final double viewportHeight =
            _scrollController.position.viewportDimension;
        final double targetOffset =
            scrollOffset - (viewportHeight / 2) + (itemHeight / 2);

        _scrollController.animateTo(
          targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      });
    }
  }

  void _activateListNavigation() {
    if (widget.isDisabled) return;
    if (widget.productos.isNotEmpty && !widget.isNavigationActive) {
      setState(() => _selectedIndex = 0);
      widget.onActivateNavigation();
      _containerFocusNode.requestFocus();
      _scrollToSelectedItem();
    }
  }

  @override
  void didUpdateWidget(covariant POSProductList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isNavigationActive &&
        !oldWidget.isNavigationActive &&
        widget.productos.isNotEmpty) {
      setState(() => _selectedIndex = 0);
      _containerFocusNode.requestFocus();
      _scrollToSelectedItem();
    }
    if (!widget.isNavigationActive && oldWidget.isNavigationActive) {
      setState(() => _selectedIndex = -1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final Widget listContent = Focus(
      focusNode: _containerFocusNode,
      onKeyEvent: _handleKeyEvent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            // Cabecera compacta de catálogo
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Text(
                    'CATÁLOGO (${widget.productos.length} productos)',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const Spacer(),
                  if (widget.onRefresh != null)
                    Tooltip(
                      message: 'Actualizar catálogo (F5)',
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.isLoading || widget.isDisabled
                            ? null
                            : widget.onRefresh,
                        icon: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: (widget.isLoading || widget.isDisabled)
                              ? colors.onSurfaceVariant.withValues(alpha: 0.4)
                              : colors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            if (widget.isLoading && widget.productos.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: const LinearProgressIndicator(minHeight: 2.5),
              ),

            Expanded(
              child: (widget.isLoading && widget.productos.isEmpty)
                  ? const ProductListSkeleton()
                  : widget.productos.isEmpty
                      ? _buildEmptyState(context)
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (_) {
                            if (!widget.isNavigationActive) {
                              _activateListNavigation();
                            }
                          },
                          child: ListView.separated(
                            controller: _scrollController,
                            padding: const EdgeInsets.only(bottom: 10, top: 4),
                            itemCount: widget.productos.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: colors.outlineVariant.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            itemBuilder: (context, index) => GestureDetector(
                              onTap: () =>
                                  widget.onProductTap(widget.productos[index]),
                              child: ProductListTile(
                                producto: widget.productos[index],
                                isSelected: widget.isNavigationActive &&
                                    _selectedIndex == index,
                              ),
                            ),
                          ),
                        ),
            ),

            // Barra de ayuda de teclado
            if (widget.isNavigationActive && widget.productos.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.keyboard_rounded,
                        size: 15, color: colors.primary),
                    const SizedBox(width: 8),
                    _buildKeyHint(context, '↑↓', 'Navegar'),
                    const SizedBox(width: 10),
                    _buildKeyHint(context, 'Enter', 'Agregar'),
                    const SizedBox(width: 10),
                    _buildKeyHint(context, 'Esc', 'Buscar'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    return Expanded(
      child: widget.isDisabled
          ? Opacity(
              opacity: 0.4,
              child: IgnorePointer(ignoring: true, child: listContent),
            )
          : listContent,
    );
  }

  Widget _buildKeyHint(BuildContext context, String key, String action) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            key,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          action,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10.5,
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48,
            color: colors.onSurfaceVariant.withValues(alpha: 0.35),
          ),
          const SizedBox(height: 12),
          Text(
            'No se encontraron productos',
            style: theme.textTheme.titleSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (widget.onRefresh != null) ...[
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: widget.onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Actualizar catálogo'),
            ),
          ],
        ],
      ),
    );
  }
}

class ProductListSkeleton extends StatefulWidget {
  const ProductListSkeleton({super.key});

  @override
  State<ProductListSkeleton> createState() => _ProductListSkeletonState();
}

class _ProductListSkeletonState extends State<ProductListSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.06, end: 0.16).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16, top: 6),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) => AnimatedBuilder(
        animation: _animation,
        builder: (context, _) {
          final skelColor =
              colors.onSurface.withValues(alpha: _animation.value);
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: skelColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 90,
                        height: 10,
                        decoration: BoxDecoration(
                          color: skelColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Container(
                        width: 210,
                        height: 14,
                        decoration: BoxDecoration(
                          color: skelColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 64,
                  height: 20,
                  decoration: BoxDecoration(
                    color: skelColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class ProductListTile extends StatefulWidget {
  final ProductoModel producto;
  final bool isSelected;

  const ProductListTile({
    super.key,
    required this.producto,
    required this.isSelected,
  });

  @override
  State<ProductListTile> createState() => _ProductListTileState();
}

class _ProductListTileState extends State<ProductListTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final Color categoryColor = _getCategoryColor(widget.producto.categoria);
    final bool hasStock = widget.producto.stock > 0;
    final successColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    final String skuDisplay = widget.producto.sku ?? 'SIN SKU';
    final String nombreDisplay = widget.producto.nombre.isEmpty
        ? 'PRODUCTO SIN NOMBRE'
        : widget.producto.nombre;
    final String marcaDisplay = widget.producto.marca ?? '';
    final String tallaDisplay = widget.producto.talla ?? '';

    final bool active = widget.isSelected || _isHovered;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: widget.isSelected
              ? colors.primary.withValues(alpha: isDark ? 0.16 : 0.08)
              : (_isHovered
                    ? colors.primary.withValues(alpha: 0.04)
                    : Colors.transparent),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (active) ...[
                  Container(
                    width: 3,
                    height: 36,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.inventory_2_outlined,
                    size: 18,
                    color: categoryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombreDisplay,
                        softWrap: true,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                          color: widget.isSelected
                              ? colors.primary
                              : colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$skuDisplay · ${widget.producto.categoria}'
                        '${marcaDisplay.isNotEmpty ? ' · $marcaDisplay' : ''}'
                        '${tallaDisplay.isNotEmpty ? ' · $tallaDisplay' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11.5,
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (hasStock ? successColor : colors.error)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    hasStock ? '${widget.producto.stock} u.' : 'Agotado',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: hasStock ? successColor : colors.error,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '\$${widget.producto.precio.toStringAsFixed(2)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: widget.isSelected
                        ? colors.primary
                        : colors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: active
                        ? colors.primary
                        : colors.primaryContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: active ? colors.onPrimary : colors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getCategoryColor(String text) {
    if (text.isEmpty) return const Color(0xFF6366F1);
    const colors = [
      Color(0xFF6366F1),
      Color(0xFFEC4899),
      Color(0xFF0EA5E9),
      Color(0xFF10B981),
      Color(0xFFF59E0B),
      Color(0xFF8B5CF6),
    ];
    final index = text.codeUnits.fold(0, (p, c) => p + c) % colors.length;
    return colors[index];
  }
}