import 'dart:async';
import 'dart:convert';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:frenzos/modules/inventario/Repository/ProductosRepository.dart';
import 'package:flutter/material.dart';

class ProductoViewModel extends ChangeNotifier {
  final ProductoService _apiService = ProductoService();

  // Estado del UI
  List<ProductoModel> _productos = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  
  // Paginación numérica
  int _currentPage = 1;
  int _totalItems = 0;
  int _totalPages = 1;
  bool _hasMore = true;
  String _lastQuery = '';
  int _itemsPerPage = 13;
  bool _isDisposed = false;
  bool _isExporting = false;
  int _request = 0;

  // Filtros actuales
  String _currentCategory = 'TODAS';
  String _currentEmpaque = 'TODOS';

  // Getters
  List<ProductoModel> get productos => _productos;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get errorMessage => _errorMessage;
  bool get hasMore => _hasMore;
  int get totalItems => _totalItems;
  int get totalPages => _totalPages;
  int get currentPage => _currentPage;
  int get itemsPerPage => _itemsPerPage;
  bool get isExporting => _isExporting;

  Future<Map<String, dynamic>?> addStockToProduct({
    required String sku,
    required int cantidad,
    required String unidad,
  }) async {
    _setManualLoading(true);
    _errorMessage = null;
    
    try {
      final response = await _apiService.addStockToProduct(
        sku: sku,
        cantidad: cantidad,
        unidad: unidad,
      );
      
      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        
        // CORRECCIÓN: La llave exacta del backend es 'nuevoStock'
        final int nuevoStock = result['nuevoStock'] ?? 0;
        _updateLocalStock(sku, nuevoStock);
        
        return result;
      } else {
        final error = jsonDecode(response.body);
        _errorMessage = error['error'] ?? 'Error al actualizar stock';
        return null;
      }
    } catch (e) {
      _errorMessage = "Error de conexión: $e";
      return null;
    } finally {
      _setManualLoading(false);
    }
  }

  void _updateLocalStock(String sku, int nuevoStock) {
    final index = _productos.indexWhere((p) => p.sku == sku);
    if (index != -1) {
      final producto = _productos[index];
      _productos[index] = producto.copyWith(stock: nuevoStock);
      if (!_isDisposed) notifyListeners();
    }
  }

  void reset() {
    _request++;
    _isLoading = false;
    _isLoadingMore = false;
    _productos = [];
    _currentPage = 1;
    _totalItems = 0;
    _totalPages = 1;
    _hasMore = true;
    _errorMessage = null;
    if (!_isDisposed) notifyListeners();
  }

  Future<void> goToPage(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > _totalPages || _isLoading) return;
    _currentPage = pageNumber;
    await _loadProducts(clear: true);
  }

  Future<void> refreshProducts({
    String query = '',
    String? category,
    String? empaque,
    bool loadMore = false,
    bool force = false,
    bool keepPage = false,
  }) async {
    if (_isDisposed) return;
    if (loadMore) {
      if (!_hasMore || _isLoadingMore || _isLoading) return;
      _currentPage++;
    } else {
      _lastQuery = query;
      _currentCategory = category ?? 'TODAS';
      _currentEmpaque = empaque ?? 'TODOS';
      if (!keepPage) _currentPage = 1;
    }
    await _loadProducts(
      clear: !loadMore && !keepPage,
      loadMore: loadMore,
      force: force,
    );
  }

  Future<void> _loadProducts({
    required bool clear,
    bool loadMore = false,
    bool force = false,
  }) async {
    final request = ++_request;
    if (clear) _productos = [];
    _isLoading = !loadMore && _productos.isEmpty;
    _isLoadingMore = loadMore;
    notifyListeners();

    var applied = false;
    final previous = _productos;
    try {
      await for (final result in _apiService.watchProducts(
        q: _lastQuery,
        category: _currentCategory,
        empaque: _currentEmpaque,
        page: _currentPage,
        limit: _itemsPerPage,
        force: force,
      )) {
        if (_isDisposed || request != _request) return;
        if (loadMore) _productos = List.of(previous);
        _handleResponse(result, loadMore);
        applied = true;
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      if (_isDisposed || request != _request || applied) return;
      if (loadMore) _currentPage--;
      if (_productos.isEmpty) {
        _errorMessage = "Error: ${e.toString().replaceAll('Exception: ', '')}";
      }
    } finally {
      if (!_isDisposed && request == _request) {
        _isLoading = false;
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  // CORRECCIÓN: Código limpio y directo. Si el modelo falla, falla, no enmascares con 20 try-catch.
  void _handleResponse(Map<String, dynamic> result, bool loadMore) {
    if (result.containsKey('data')) {
      final List<dynamic> data = result['data'] ?? [];
      
      try {
        final List<ProductoModel> newItems = data
            .whereType<Map<String, dynamic>>()
            .map((item) => ProductoModel.fromJson(item))
            .toList();

        if (loadMore) {
          _productos.addAll(newItems);
        } else {
          _productos = newItems;
        }

        _totalItems = result['total'] ?? 0;
        final int limit = result['limit'] ?? _itemsPerPage;
        
        _totalPages = (_totalItems > 0 && limit > 0) ? (_totalItems / limit).ceil() : 1;
        _hasMore = (_currentPage < _totalPages);
        
        if (_productos.isEmpty && !loadMore) {
          _errorMessage = "No se encontraron productos";
        } else {
          _errorMessage = null; // Limpiar errores previos si la carga fue exitosa
        }
      } catch (e) {
        _errorMessage = "Error al procesar datos del servidor";
      }
    } else {
      _errorMessage = "Respuesta del servidor en formato incorrecto";
    }
  }

  // CORRECCIÓN: Usar refreshProducts con loadMore en lugar de goToPage para mantener el historial
  Future<void> loadMoreProducts() async {
    if (_currentPage < _totalPages) {
      await refreshProducts(
        query: _lastQuery,
        category: _currentCategory,
        empaque: _currentEmpaque,
        loadMore: true, 
      );
    }
  }

  Future<void> changeItemsPerPage(int newItemsPerPage) async {
    if (newItemsPerPage <= 0 || _isLoading) return;
    
    _itemsPerPage = newItemsPerPage;
    _currentPage = 1; 
    
    await refreshProducts(
      query: _lastQuery,
      category: _currentCategory,
      empaque: _currentEmpaque,
    );
  }

  Future<Map<String, dynamic>> saveProductsBulk(List<ProductoModel> productos) async {
    _setManualLoading(true);
    try {
      final response = await _apiService.createProduct(productos); 
      final data = jsonDecode(response.body);
      
      if (response.statusCode == 201 || response.statusCode == 207) {
        await refreshProducts(query: _lastQuery);
        return {
          'success': true,
          'insertados': data['insertados'] ?? 0,
          'fallidos': data['fallidos'] ?? 0,
          'errores': data['errores'] ?? [],
        };
      }
      _errorMessage = _parseServerError(response.body);
      return {'success': false, 'error': _errorMessage};
    } catch (e) {
      _errorMessage = "Error al guardar masivo: $e";
      return {'success': false, 'error': _errorMessage};
    } finally {
      _setManualLoading(false);
    }
  }
  
  Future<bool> updateProduct(String sku, Map<String, dynamic> updates) async {
    _setManualLoading(true);
    try {
      final response = await _apiService.updateProduct(sku, updates);
      if (response.statusCode == 200) {
        await refreshProducts(query: _lastQuery);
        return true;
      }
      _errorMessage = "Error al actualizar producto";
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setManualLoading(false);
    }
  }

  Future<bool> deleteProduct(String sku) async {
    try {
      final response = await _apiService.deleteProduct(sku);
      if (response.statusCode == 200) {
        // Eliminar localmente para no recargar toda la lista si no es estrictamente necesario
        _productos.removeWhere((p) => p.sku == sku);
        _totalItems--;
        if (!_isDisposed) notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  void _setManualLoading(bool value) {
    _isLoading = value;
    if (!_isDisposed) notifyListeners();
  }

  String _parseServerError(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded['detalles']?.join("\n") ?? decoded['error'] ?? "Error de servidor";
    } catch (_) {
      return "Error de comunicación";
    }
  }

  Future<List<ProductoModel>> fetchAllProductsForExport() async {
    _isExporting = true;
    if (!_isDisposed) notifyListeners();

    try {
      final List<ProductoModel> allProducts = [];
      int page = 1;
      bool hasMore = true;

      while (hasMore && page <= 100) {
        final result = await _apiService.fetchProducts(
          q: "",
          category: "TODAS",
          empaque: "TODOS",
          page: page,
          limit: 100,
        );

        final List<dynamic> data = result['data'] ?? [];
        final items = data
            .whereType<Map<String, dynamic>>()
            .map(ProductoModel.fromJson)
            .toList();

        allProducts.addAll(items);
        hasMore = result['hasMore'] == true && items.isNotEmpty;
        page++;
      }

      allProducts.sort(
        (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
      );
      return allProducts;
    } finally {
      _isExporting = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}