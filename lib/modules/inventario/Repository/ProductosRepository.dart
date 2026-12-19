import 'package:frenzos/core/constants/ApiClient.dart';
// ProductoService.dart
import 'dart:async';
import 'dart:convert';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:http/http.dart' as http;

class ProductoService {
  // Asegúrate de que esta URL base no termine en '/'
  final String baseUrl = ApiConstants.productos;

  Map<String, dynamic> _parseProductsResponse(
    String body, {
    required int page,
    required int limit,
  }) {
    final result = jsonDecode(body);

    List<dynamic> data = [];
    if (result is Map && result.containsKey('data')) {
      data = result['data'];
    } else if (result is Map && result.containsKey('productos')) {
      data = result['productos'];
    } else if (result is List) {
      data = result;
    }

    final pagination = result is Map ? result['pagination'] : null;
    final total = pagination?['total'] ??
        (result is Map ? result['total'] : null) ??
        data.length;
    final pageActual = pagination?['page'] ?? page;
    final totalPages = pagination?['totalPages'] ?? 1;
    final hasMore = (pagination != null)
        ? (pageActual < totalPages)
        : ((result is Map ? result['hasMore'] : null) ??
            (data.length == limit));

    return {
      'data': data,
      'total': total,
      'hasMore': hasMore,
    };
  }

  Uri _productsUri({
    String q = "",
    String category = "TODAS",
    String empaque = "TODOS",
    int page = 1,
    int limit = 20,
  }) {
    return Uri.parse(baseUrl).replace(
      queryParameters: {
        'q': q,
        'category': category,
        'empaque': empaque,
        'page': page.toString(),
        'limit': limit.toString(),
      },
    );
  }

  Future<Map<String, dynamic>> fetchProducts({
    String q = '',
    String category = 'TODAS',
    String empaque = 'TODOS',
    int page = 1,
    int limit = 20,
  }) async {
    final uri = _productsUri(q: q, category: category, empaque: empaque, page: page, limit: limit);
    final response = await apiClient.get(uri, headers: ApiConstants.defaultHeaders)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw StateError('No se pudo consultar el catálogo (HTTP ${response.statusCode}).');
    }
    return _parseProductsResponse(response.body, page: page, limit: limit);
  }

  Stream<Map<String, dynamic>> watchProducts({
    String q = '',
    String category = 'TODAS',
    String empaque = 'TODOS',
    int page = 1,
    int limit = 20,
    bool force = false,
  }) async* {
    final uri = _productsUri(q: q, category: category, empaque: empaque, page: page, limit: limit);
    await for (final response in apiClient.watchGet(
      uri,
      headers: ApiConstants.defaultHeaders,
      force: force,
    )) {
      if (response.statusCode != 200) {
        throw StateError('No se pudo consultar el catálogo (HTTP ${response.statusCode}).');
      }
      yield _parseProductsResponse(response.body, page: page, limit: limit);
    }
  }

  Future<http.Response> createProduct(dynamic data) async {
    final url = Uri.parse(baseUrl);
    
    final bodyData = (data is List<ProductoModel>)
        ? ProductoModel.listToJson(data) 
        : data.toJson();

    return await apiClient.post(
      url,
      headers: ApiConstants.defaultHeaders,
      body: jsonEncode(bodyData),
    ).timeout(const Duration(seconds: 15));
  }

  Future<http.Response> updateProduct(String sku, Map<String, dynamic> data) async {
    final encodedSku = Uri.encodeComponent(sku.trim());
    final url = Uri.parse('$baseUrl/$encodedSku');
    
    // Limpieza de seguridad: No envíes el ID primario si viene en el Map
    final safeData = Map<String, dynamic>.from(data)..remove('id_producto');

    return await apiClient.put(
      url,
      headers: ApiConstants.defaultHeaders,
      body: jsonEncode(safeData),
    ).timeout(const Duration(seconds: 15));
  }

  Future<http.Response> deleteProduct(String sku) async {
    final encodedSku = Uri.encodeComponent(sku.trim());
    final url = Uri.parse('$baseUrl/$encodedSku');
    
    return await apiClient.delete(
      url,
      headers: ApiConstants.defaultHeaders,
    ).timeout(const Duration(seconds: 15));
  }

  Future<http.Response> addStockToProduct({
    required String sku,
    required int cantidad,
    required String unidad, 
  }) async {
    final encodedSku = Uri.encodeComponent(sku.trim());
    final url = Uri.parse('$baseUrl/$encodedSku/add-stock');

    // SOLUCIÓN AL PUNTO CIEGO: El backend NO procesa la unidad en este endpoint.
    // Debes convertir docenas a unidades aquí en el frontend antes de enviar.
    int cantidadFinal = cantidad;
    if (unidad.trim().toUpperCase() == 'DOCENA') {
      cantidadFinal = cantidad * 12;
    }
    
    final body = {
      'cantidad': cantidadFinal,
    };

    return await apiClient.patch(
      url,
      headers: ApiConstants.defaultHeaders,
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 15));
  }
}