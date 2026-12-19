import 'dart:async';

import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/POSProductList.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey, RawKeyDownEvent;
import 'package:google_fonts/google_fonts.dart';

class POSCatalog extends StatefulWidget {
  final TextEditingController searchController;
  final List<ProductoModel> productos;
  final Function(ProductoModel) onProductTap;
  final bool isLoading;
  
  final List<String> categories;
  final String selectedCategory;
  final Function(String) onCategorySelected;
  
  // Nueva propiedad para manejar búsqueda directa
  final Function(String)? onBarcodeScanned;

  const POSCatalog({
    super.key,
    required this.searchController,
    required this.productos,
    required this.onProductTap,
    this.isLoading = false,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
    this.onBarcodeScanned,
  });

  @override
  State<POSCatalog> createState() => _POSCatalogState();
}

class _POSCatalogState extends State<POSCatalog> {
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  int _selectedIndex = -1;
  bool _isListActive = false;
  
  // Timer para detectar código de barras
  Timer? _barcodeTimer;
  String _barcodeBuffer = '';

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        _isListActive = false;
        _selectedIndex = -1;
        setState(() {});
      }
    });
    
    // Escuchar cambios en el texto de búsqueda
    widget.searchController.addListener(_onSearchTextChanged);
  }

  @override
  void dispose() {
    widget.searchController.removeListener(_onSearchTextChanged);
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _barcodeTimer?.cancel();
    super.dispose();
  }

  void _onSearchTextChanged() {
    final text = widget.searchController.text;
    
    // Si el texto está vacío, resetear buffer
    if (text.isEmpty) {
      _barcodeBuffer = '';
      _barcodeTimer?.cancel();
      return;
    }
    
    // Si es un código de barras (más de 8 caracteres y solo números)
    if (text.length >= 8 && RegExp(r'^\d+$').hasMatch(text)) {
      _handleBarcodeScan(text);
    }
  }

  void _handleBarcodeScan(String barcode) {
    // Cancelar timer anterior si existe
    _barcodeTimer?.cancel();
    
    // Establecer nuevo timer para detectar fin de escaneo
    _barcodeTimer = Timer(const Duration(milliseconds: 100), () {
      // Solo procesar si el buffer no está vacío
      if (_barcodeBuffer.isNotEmpty) {
        final scannedBarcode = _barcodeBuffer;
        _barcodeBuffer = '';
        
        // Buscar producto por SKU
        final producto = _findProductByBarcode(scannedBarcode);
        
        if (producto != null) {
          // Limpiar campo de búsqueda
          widget.searchController.clear();
          
          // Notificar al padre que se encontró un producto
          if (widget.onBarcodeScanned != null) {
            widget.onBarcodeScanned!(scannedBarcode);
          }
          
          // Agregar directamente al carrito
          widget.onProductTap(producto);
          
          // Feedback visual
          _showBarcodeFeedback(context, true, producto.nombre);
        } else {
          // Producto no encontrado
          _showBarcodeFeedback(context, false, null);
        }
      }
    });
    
    // Acumular caracteres en buffer
    _barcodeBuffer = barcode;
  }

ProductoModel? _findProductByBarcode(String barcode) {
  // Buscar exactamente por SKU
  return widget.productos.firstWhere(
    (producto) {
      // Asegurarse de que producto.sku no sea nulo antes de llamar toUpperCase()
      final sku = producto.sku;
      if (sku == null || sku.isEmpty) return false;
      
      final barcodeUpper = barcode.toUpperCase();
      final skuUpper = sku.toUpperCase();
      
      return skuUpper == barcodeUpper;
    },
    orElse: () => ProductoModel(
      sku: '',
      nombre: '',
      precio: 0.0,
      categoria: '',
      unidadBase: '',
      stock: 0,
    ),
  );
}

  void _showBarcodeFeedback(BuildContext context, bool success, String? productName) {
    // Mostrar snackbar de feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: success ? Colors.green : Colors.red,
        content: Row(
          children: [
            Icon(
              success ? Icons.check_circle : Icons.error,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                success 
                  ? '✓ Producto agregado: $productName'
                  : '✗ Producto no encontrado',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  void _activateListNavigation() {
    if (widget.productos.isNotEmpty) {
      _isListActive = true;
      _selectedIndex = 0;
      setState(() {});
      _scrollToSelectedItem();
    }
  }

  void _deactivateListNavigation() {
    _isListActive = false;
    _selectedIndex = -1;
    _searchFocusNode.requestFocus();
    setState(() {});
  }

  void _handleKeyPress(RawKeyEvent event) {
    if (event is RawKeyDownEvent && _isListActive && widget.productos.isNotEmpty) {
      final int oldIndex = _selectedIndex;
      
      switch (event.logicalKey.keyId) {
        case 0x10070052: // Arrow Down
          if (_selectedIndex < widget.productos.length - 1) {
            setState(() => _selectedIndex++);
            _scrollToSelectedItem();
          }
          break;
        case 0x10070051: // Arrow Up
          if (_selectedIndex > 0) {
            setState(() => _selectedIndex--);
            _scrollToSelectedItem();
          }
          break;
        case 0x10070028: // Enter
          if (_selectedIndex >= 0) {
            widget.onProductTap(widget.productos[_selectedIndex]);
          }
          break;
        case 0x1007002B: // Escape
          _deactivateListNavigation();
          break;
      }
      
      if (oldIndex != _selectedIndex) {
        _scrollToSelectedItem();
      }
    }
  }

  void _scrollToSelectedItem() {
    if (_selectedIndex >= 0 && _selectedIndex < widget.productos.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final double itemHeight = 120;
        final double scrollOffset = _selectedIndex * itemHeight;
        final double viewportHeight = _scrollController.position.viewportDimension;
        
        final double targetOffset = scrollOffset - (viewportHeight / 2) + (itemHeight / 2);
        
        _scrollController.animateTo(
          targetOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RawKeyboardListener(
      focusNode: FocusNode(),
      onKey: _handleKeyPress,
      child: Container(
        color: AppColors.background,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.list_alt, color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Catálogo",
                      style: GoogleFonts.raleway(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const Text(
                      "Seleccione productos para la venta",
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // BARRA DE BÚSQUEDA
            Focus(
              focusNode: _searchFocusNode,
              child: TextField(
                controller: widget.searchController,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Buscar por SKU, Nombre o Código... (Escáner activo)',
                  hintStyle: TextStyle(color: AppColors.textSecondary.withOpacity(0.7)),
                  prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isListActive)
                        Tooltip(
                          message: 'Navegación por teclado activa',
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.success,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(Icons.keyboard, size: 16, color: Colors.white),
                          ),
                        ),
                      IconButton(
                        icon: const Icon(Icons.qr_code_scanner, color: AppColors.textSecondary),
                        onPressed: () {
                          // Aquí puedes agregar funcionalidad de escáner de cámara
                        },
                      ),
                    ],
                  ),
                ),
                onTap: () {
                  if (_isListActive) {
                    _deactivateListNavigation();
                  }
                },
                onSubmitted: (_) {
                  _activateListNavigation();
                },
              ),
            ),
            
            const SizedBox(height: 16),
            
            // SELECTOR DE CATEGORÍAS
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.categories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final category = widget.categories[index];
                  final isSelected = category == widget.selectedCategory;
                  return _buildCategoryChip(category, isSelected);
                },
              ),
            ),

            const SizedBox(height: 20),
            
            // LISTA DE PRODUCTOS
            Expanded(
              child: widget.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : widget.productos.isEmpty
                      ? _buildEmptyState()
                      : ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.only(bottom: 20),
                          itemCount: widget.productos.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, index) => GestureDetector(
                            onTap: () => widget.onProductTap(widget.productos[index]),
                            child: ProductListTile(
                              producto: widget.productos[index],
                              isSelected: _isListActive && _selectedIndex == index,
                            ),
                          ),
                        ),
            ),
            
            // INDICADOR DE ESTADO
            if (_isListActive && widget.productos.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primary),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.keyboard, size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(
                          "NAVEGACIÓN POR TECLADO ACTIVADA",
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      children: [
                        _buildKeyInstruction("↑↓", "Navegar"),
                        _buildKeyInstruction("Enter", "Seleccionar"),
                        _buildKeyInstruction("Esc", "Volver a Buscar"),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyInstruction(String key, String action) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            key,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          action,
          style: TextStyle(
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String label, bool isSelected) {
    return InkWell(
      onTap: () {
        widget.onCategorySelected(label);
        if (_isListActive && widget.productos.isNotEmpty) {
          _selectedIndex = 0;
          _scrollToSelectedItem();
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: AppColors.primary.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary.withOpacity(0.8),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 64, color: AppColors.textSecondary.withOpacity(0.2)),
          const SizedBox(height: 16),
          const Text("No se encontraron productos", style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
        ],
      ),
    );
  }
}