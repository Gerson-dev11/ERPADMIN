import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:frenzos/modules/inventario/Repository/ExcelExportService.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';
import 'package:intl/intl.dart';
import 'package:frenzos/modules/inventario/widgets/ExcelImportWidget.dart';
import 'package:frenzos/modules/inventario/widgets/InventoryToolbar.dart';
import 'package:frenzos/modules/inventario/widgets/ProductTableWidget.dart';
import 'package:frenzos/modules/inventario/widgets/Modals/ActualizarProductoModal.dart';
import 'package:frenzos/modules/inventario/widgets/Modals/ProductoModal.dart';
import 'package:frenzos/modules/inventario/widgets/Modals/DeleteProductModal.dart';
import 'package:frenzos/modules/inventario/Utils/Scanner.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// 🔴 INYECCIÓN DEL SERVICIO ESTÁNDAR
import 'package:frenzos/core/utils/CustomToast.dart'; 

class InventorySearchTab extends StatefulWidget {
  const InventorySearchTab({super.key, this.readOnly = false, this.active = true});

  final bool readOnly;
  final bool active;

  @override
  State<InventorySearchTab> createState() => _InventorySearchTabState();
}

class _InventorySearchTabState extends State<InventorySearchTab> {
  // Controladores y Nodos de Foco
  final TextEditingController _filterController = TextEditingController();
  final FocusNode _globalFocusNode = FocusNode();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _verticalScroll = ScrollController();
  final ScrollController _horizontalScroll = ScrollController();

  final ScannerUtils _scanner = ScannerUtils();
  Timer? _searchDebounce;

  // Estado de Filtros
  String _selectedCategory = 'TODAS';
  String _selectedEmpaque = 'TODOS';
  ProductoModel? _scannedProduct;
  bool _showScannedProductOnly = false;

  final List<String> _packaging = ['TODOS', 'DOCENA', 'UNIDAD'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initialLoad();
    });
  }

  @override
  void didUpdateWidget(covariant InventorySearchTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.active) _initialLoad(keepPage: true);
      });
    }
  }

  @override
  void dispose() {
    _scanner.dispose();
    _filterController.dispose();
    _globalFocusNode.dispose();
    _searchFocusNode.dispose();
    _verticalScroll.dispose();
    _horizontalScroll.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  static const List<String> _defaultModalCategories = [
    'GENERAL',
    'PAPELERIA',
    'UTILES',
    'CUADERNOS',
    'LIBROS',
    'SERVICIOS',
  ];

  List<String> _buildCategoriesList(
    List<ProductoModel> productos, {
    bool forModal = false,
  }) {
    final categories = <String>{
      if (forModal) ..._defaultModalCategories else 'TODAS',
    };
    for (final p in productos) {
      if (p.categoria.isNotEmpty) {
        categories.add(p.categoria.toUpperCase());
      }
    }
    return categories.toList()..sort();
  }

  List<ProductoModel> _filterProducts(List<ProductoModel> productos) {
    return productos.where((p) {
      final matchesCategory =
          _selectedCategory == 'TODAS' ||
          p.categoria.toUpperCase() == _selectedCategory;
      final matchesEmpaque =
          _selectedEmpaque == 'TODOS' ||
          p.unidadBase.toUpperCase() == _selectedEmpaque;
      return matchesCategory && matchesEmpaque;
    }).toList();
  }

  // --- LÓGICA DE DATOS ---
  Future<void> _initialLoad({bool keepPage = false}) async {
    try {
      await context.read<ProductoViewModel>().refreshProducts(
        query: _filterController.text,
        category: _selectedCategory,
        empaque: _selectedEmpaque,
        keepPage: keepPage,
      );
    } catch (e) {
      if (!mounted) return;
      ToastService.showError(context, "Error al cargar inventario");
    }
  }

  // --- GESTIÓN DE FILTROS ---
  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        context.read<ProductoViewModel>().refreshProducts(
          query: query,
          category: _selectedCategory,
          empaque: _selectedEmpaque,
        );
      }
    });
  }

  void _onCategoryChanged(String? val) {
    if (val != null) {
      setState(() => _selectedCategory = val);
      context.read<ProductoViewModel>().refreshProducts(
        query: _filterController.text,
        category: val == 'TODAS' ? null : val,
        empaque: _selectedEmpaque,
      );
    }
  }

  // --- SCANNER ---
  void _processScannedCode(String code) {
    if (widget.readOnly) {
      _filterController.text = code.trim();
      _onSearchChanged(_filterController.text);
      return;
    }
    if (!_scanner.isValidEan13(code)) {
      _scanner.reset();
      return;
    }
    _searchScannedProduct(code.trim());
  }

  Future<void> _searchScannedProduct(String sku) async {
    try {
      final viewModel = context.read<ProductoViewModel>();
      // Buscamos localmente primero para feedback instantáneo
      final productIndex = viewModel.productos.indexWhere((p) => p.sku == sku);

      if (productIndex != -1) {
        final found = viewModel.productos[productIndex];
        setState(() {
          _scannedProduct = found;
          _showScannedProductOnly = true;
          _filterController.text = sku;
        });
        ToastService.showSuccess(context, "✅ Producto en sistema");
        _showUpdateModal(found);
      } else {
        ToastService.showInfo(context, "⚠️ Código nuevo");
        _showCreateModal(sku);
      }
    } catch (e) {
      ToastService.showError(context, "Error al procesar scanner");
    } finally {
      _scanner.reset();
    }
  }

  // --- UI BUILD ---
  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _globalFocusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (_scanner.processKeyEvent(event, _searchFocusNode)) {
          if (_scanner.buffer.length == _scanner.requiredLength) {
            _processScannedCode(_scanner.buffer);
          }
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () => _globalFocusNode.requestFocus(),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Consumer<ProductoViewModel>(
            builder: (context, viewModel, child) {
              final categoriesList = _buildCategoriesList(viewModel.productos);
              final filteredList = _filterProducts(viewModel.productos);

              return Column(
                children: [
                  InventoryToolbar(
                    searchController: _filterController,
                    searchFocusNode: _searchFocusNode,
                    selectedCategory: _selectedCategory,
                    selectedEmpaque: _selectedEmpaque,
                    categories: categoriesList,
                    packaging: _packaging,
                    onSearchChanged: _onSearchChanged,
                    onClearSearch: () {
                      _filterController.clear();
                      setState(() {
                        _showScannedProductOnly = false;
                        _scannedProduct = null;
                        _selectedCategory = 'TODAS';
                        _selectedEmpaque = 'TODOS';
                      });
                      viewModel.refreshProducts();
                    },
                    onCategoryChanged: _onCategoryChanged,
                    onEmpaqueChanged: (value) {
                      if (value == null) return;
                      setState(() => _selectedEmpaque = value);
                      _onSearchChanged(_filterController.text);
                    },
                    onImportTap: widget.readOnly ? null : _showImportModal,
                    onNewProductTap: widget.readOnly ? null : () =>
                        _showCreateModal(_filterController.text),
                    onExportTap: widget.readOnly ? null : _exportarInventarioExcel,
                    isExporting: viewModel.isExporting,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: ProductTableWidget(
                        products: filteredList,
                        isLoading: viewModel.isLoading,
                        isLoadingMore: viewModel.isLoadingMore,
                        hasMore: viewModel.hasMore,
                        totalItems: viewModel.totalItems,
                        errorMessage: viewModel.errorMessage,

                        // --- PARÁMETROS AGREGADOS AQUÍ ---
                        isShowingScanned: _showScannedProductOnly,
                        scannedProduct: _scannedProduct?.toJson(),
                        onClearScanned: () {
                          setState(() {
                            _showScannedProductOnly = false;
                            _scannedProduct = null;
                            _filterController.clear();
                          });
                          viewModel.refreshProducts();
                        },

                        // ---------------------------------
                        verticalScroll: _verticalScroll,
                        horizontalScroll: _horizontalScroll,
                        onEdit: widget.readOnly ? null : (prod) => _showUpdateModal(prod),
                        onDelete: widget.readOnly ? null : (prod) => _deleteProduct(prod),
                        onRefresh: () => viewModel.refreshProducts(
                          query: _filterController.text,
                          category: _selectedCategory,
                          empaque: _selectedEmpaque,
                          keepPage: true,
                          force: true,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // --- MODALES ---

  void _showCreateModal(String sku) async {
    _globalFocusNode.unfocus();
    final viewModel = context.read<ProductoViewModel>();
    final categoriesList = _buildCategoriesList(
      viewModel.productos,
      forModal: true,
    );

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CreateProductModal(
        skuLeido: sku,
        categoriasDisponibles: categoriesList,
        onProductCreated: () => viewModel.refreshProducts(),
        onFocusScanner: () => _globalFocusNode.requestFocus(),
      ),
    );
    _ensureFocus();
  }

  void _showUpdateModal(ProductoModel product) async {
    _globalFocusNode.unfocus();
    final productMap = product.toJson();
    if (product.id != null) productMap['id_producto'] = product.id;

    final viewModel = context.read<ProductoViewModel>();
    final categoriesList = _buildCategoriesList(
      viewModel.productos,
      forModal: true,
    );

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => UpdateStockModal(
        producto: productMap,
        categoriasDisponibles: categoriesList,
        onStockUpdated: () => viewModel.refreshProducts(),
        onFocusScanner: () => _globalFocusNode.requestFocus(),
      ),
    );
    _ensureFocus();
  }

  void _showImportModal() async {
    _globalFocusNode.unfocus();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: ImportExcelWidget(
          onImportComplete: () =>
              context.read<ProductoViewModel>().refreshProducts(),
        ),
      ),
    );
    _ensureFocus();
  }

  Future<void> _deleteProduct(ProductoModel prod) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => DeleteProductModal(producto: prod),
    );

    if (confirm == true && mounted) {
      final success = await context.read<ProductoViewModel>().deleteProduct(
        prod.sku ?? "",
      );
      
      if (mounted) {
        if (success) {
          ToastService.showSuccess(context, "Eliminado correctamente");
          context.read<ProductoViewModel>().refreshProducts();
        } else {
          ToastService.showError(context, "No se pudo eliminar (¿Tiene ventas asociadas?)");
        }
      }
    }
  }

  Future<void> _exportarInventarioExcel() async {
    try {
      ToastService.showInfo(context, "Generando reporte de inventario...");
      final productos = await context.read<ProductoViewModel>().fetchAllProductsForExport();
      if (!mounted) return;

      if (productos.isEmpty) {
        ToastService.showInfo(context, "No hay productos para exportar");
        return;
      }

      final ahora = DateTime.now();
      final bytes = ExcelExportService.generarExcelInventario(
        productos,
        fechaGeneracion: ahora,
      );

      final outputPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Guardar Inventario',
        fileName: 'Inventario_Frenzos_${DateFormat('yyyy-MM-dd_HH-mm').format(ahora)}.xlsx',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (!mounted) return;
      if (outputPath != null) {
        final finalPath = outputPath.toLowerCase().endsWith('.xlsx')
            ? outputPath
            : '$outputPath.xlsx';
        await File(finalPath).writeAsBytes(bytes, flush: true);
        if (!mounted) return;
        ToastService.showSuccess(
          context,
          "Inventario exportado (${productos.length} productos)",
        );
      }
    } catch (e) {
      if (mounted) {
        ToastService.showError(context, "Error al exportar inventario: $e");
      }
    }
  }

  void _ensureFocus() {
    if (mounted) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _globalFocusNode.requestFocus();
      });
    }
  }
}