import 'package:frenzos/core/constants/ApiClient.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';

extension FirstWhereOrNullExtension<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (var element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}

class ClientesViewModel extends ChangeNotifier {
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  final String _baseUrl = ApiConstants.clientes;

  List<ClienteModel> _clientes = [];
  List<ClienteModel> get clientes => _clientes;

  Set<int?> _newClienteIds = {};
  bool isClienteNew(int? id) => id != null && _newClienteIds.contains(id);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _lastError;
  String? get lastError => _lastError;

  /// --- HEADERS ANTI-CACHE ---
  Map<String, String> get _headers => ApiConstants.headersWithExtra({
    'Cache-Control': 'no-cache, no-store, must-revalidate',
    'Pragma': 'no-cache',
    'Expires': '0',
  });

  /// --- HELPER PARA URL SIN CACHE ---
  /// Agrega un timestamp para forzar al servidor a ignorar cualquier cache guardado
  Uri _buildUri(String url, {Map<String, String>? queryParams}) {
    final uri = Uri.parse(url);
    final params = Map<String, String>.from(uri.queryParameters);
    if (queryParams != null) params.addAll(queryParams);

    return uri.replace(queryParameters: params);
  }

  /// Extrae la lista de clientes soportando {clientes: [...]}, {data: [...]} o [...]
  List<dynamic> _extractClientesList(dynamic decodedData) {
    if (decodedData is Map && decodedData.containsKey('clientes')) {
      return (decodedData['clientes'] as List<dynamic>?) ?? [];
    }
    if (decodedData is Map && decodedData.containsKey('data')) {
      return (decodedData['data'] as List<dynamic>?) ?? [];
    }
    if (decodedData is List) {
      return decodedData;
    }
    return [];
  }

  /// OBTENER CLIENTE POR ID
  Future<ClienteModel?> obtenerClientePorId(int id) async {
    try {
      final url = '$_baseUrl/$id';
      final response = await apiClient
          .get(_buildUri(url), headers: _headers)
          .timeout(const Duration(seconds: 15));
      _log("GET BY ID", url, response.statusCode, response.body);

      if (response.statusCode == 200) {
        final decodedData = json.decode(response.body);

        // 🛡️ BLINDAJE: Si el backend manda un Array directo, lo toma. Si manda un Objeto con 'data', lo extrae.
        final List<dynamic> listaJson = (decodedData is List)
            ? decodedData
            : (decodedData is Map && decodedData.containsKey('data')
                  ? decodedData['data']
                  : []);

        _clientes = listaJson.map((map) => ClienteModel.fromMap(map)).toList();
      }
      return null;
    } catch (e) {
      debugPrint('🔥 Error obteniendo cliente por ID: $e');
      return null;
    }
  }

  ClienteModel? getClienteLocalPorId(int id) {
    return _clientes.firstWhereOrNull((cliente) => cliente.id == id);
  }

  void _log(String method, String url, int status, String body) {
    debugPrint("📡 [HTTP $method] | Status: $status | URL: $url");
  }

  Stream<List<ClienteModel>> observarClientes({
    String search = '',
    int page = 1,
    bool force = false,
  }) async* {
    final uri = _buildUri(
      _baseUrl,
      queryParams: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (page != 1) 'page': '$page',
      },
    );
    await for (final response in apiClient.watchGet(
      uri,
      headers: ApiConstants.defaultHeaders,
      force: force,
    )) {
      if (response.statusCode != 200) {
        throw ApiException(_extractErrorMessage(response), response.statusCode);
      }
      yield _extractClientesList(
          jsonDecode(response.body),
        ).whereType<Map<String, dynamic>>().map(ClienteModel.fromMap).toList()
        ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    }
  }

  Future<List<ClienteModel>> consultarClientes({
    String search = '',
    int page = 1,
  }) => observarClientes(search: search, page: page, force: true).last;

  /// CARGAR CLIENTES (local-first + sincronización en segundo plano)
  Future<void> cargarClientes() async {
    _isLoading = _clientes.isEmpty;
    if (!_disposed) notifyListeners();

    try {
      final remoteBody = await (() async {
        final response = await apiClient
            .get(_buildUri(_baseUrl), headers: _headers)
            .timeout(const Duration(seconds: 15));
        _log("GET", _baseUrl, response.statusCode, response.body);
        if (response.statusCode == 200) {
          return response.body;
        }
        return null;
      })();
      if (remoteBody == null) return;
      final previousIds = _clientes.map((c) => c.id).toSet();
      final dynamic decodedData = json.decode(remoteBody);
      final List<dynamic> listaJson = _extractClientesList(decodedData);
      final updated = listaJson
          .map((map) => ClienteModel.fromMap(map as Map<String, dynamic>))
          .toList();
      _newClienteIds = previousIds.isEmpty
          ? {}
          : updated
                .where((c) => c.id != null && !previousIds.contains(c.id))
                .map((c) => c.id)
                .toSet();
      _clientes = updated;
      _isLoading = false;
      if (!_disposed) notifyListeners();
    } catch (e) {
      debugPrint('🔥 Error API cargarClientes: $e');
    } finally {
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// BUSCAR CLIENTE POR DOCUMENTO
  Future<ClienteModel?> buscarPorDocumento(String tipo, String numero) async {
    try {
      final numLimpio = numero.replaceAll(RegExp(r'[^0-9]'), '');
      final url = '$_baseUrl/documento/$tipo/$numLimpio';

      final response = await apiClient
          .get(_buildUri(url), headers: _headers)
          .timeout(const Duration(seconds: 15));
      _log("GET SEARCH DOC", url, response.statusCode, response.body);

      if (response.statusCode == 200) {
        return ClienteModel.fromMap(json.decode(response.body));
      }
      return null;
    } catch (e) {
      debugPrint('🔥 Error buscando documento: $e');
      return null;
    }
  }

  /// Extrae un mensaje de error legible desde la respuesta HTTP.
  String _extractErrorMessage(http.Response response) {
    try {
      final decoded = json.decode(response.body);
      if (decoded is Map) {
        final raw =
            decoded['error'] ?? decoded['message'] ?? decoded['errores'];
        if (raw is List && raw.isNotEmpty) {
          return raw.map((e) => e.toString()).join(', ');
        }
        if (raw != null && raw.toString().trim().isNotEmpty) {
          return raw.toString();
        }
      }
    } catch (_) {
      // Si no es JSON válido, usar fallback abajo.
    }
    final body = response.body.trim();
    return body.isNotEmpty ? body : 'Error HTTP ${response.statusCode}';
  }

  bool _validarDatosRegistrados(ClienteModel cliente) {
    final dui = (cliente.dui ?? '').replaceAll(RegExp(r'\D'), '');
    final nit = cliente.nit.replaceAll(RegExp(r'\D'), '');
    if (dui.isEmpty && nit.isEmpty) {
      _lastError = 'Ingresa al menos el DUI o el NIT del cliente.';
    } else if (dui.isNotEmpty && dui.length != 9) {
      _lastError = 'El DUI debe tener 9 dígitos.';
    } else if (nit.isNotEmpty && nit.length != 9 && nit.length != 14) {
      _lastError = 'El NIT debe tener 9 o 14 dígitos.';
    } else if ((cliente.nombre.trim().isEmpty) ||
        [
          cliente.departamento,
          cliente.distrito,
        ].any((code) => !RegExp(r'^\d{2}$').hasMatch(code?.trim() ?? '')) ||
        !RegExp(r'^\d{2,3}$').hasMatch(cliente.municipio?.trim() ?? '') ||
        (cliente.complemento ?? cliente.direccion ?? '').trim().isEmpty) {
      _lastError =
          'Complete el nombre, departamento, municipio, distrito y dirección.';
    }
    return _lastError == null;
  }

  /// CREAR CLIENTE
  Future<bool> crearCliente(ClienteModel cliente) async {
    _lastError = null;
    if (!_validarDatosRegistrados(cliente)) return false;
    try {
      final response = await apiClient
          .post(
            Uri.parse(_baseUrl), // No necesita cache busting por ser POST
            headers: _headers,
            body: json.encode(cliente.toMap()),
          )
          .timeout(const Duration(seconds: 15));

      _log("POST", _baseUrl, response.statusCode, response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return true;
      }
      _lastError = _extractErrorMessage(response);
      return false;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('🔥 Error creando cliente: $e');
      return false;
    }
  }

  /// ACTUALIZAR CLIENTE
  Future<bool> actualizarCliente(ClienteModel cliente) async {
    _lastError = null;
    if (cliente.id == null) {
      _lastError = 'El cliente no tiene ID válido';
      return false;
    }
    if (!_validarDatosRegistrados(cliente)) return false;
    try {
      final url = '$_baseUrl/${cliente.id}';
      final payload = cliente.toMap()..remove('id_cliente');
      final response = await apiClient
          .put(Uri.parse(url), headers: _headers, body: json.encode(payload))
          .timeout(const Duration(seconds: 15));

      _log("PUT", url, response.statusCode, response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      }
      _lastError = _extractErrorMessage(response);
      return false;
    } catch (e) {
      _lastError = e.toString();
      debugPrint('🔥 Error actualizando cliente: $e');
      return false;
    }
  }

  /// ELIMINAR CLIENTE
  Future<bool> eliminarCliente(int id) async {
    try {
      final url = '$_baseUrl/$id';
      final response = await apiClient
          .delete(Uri.parse(url), headers: _headers)
          .timeout(const Duration(seconds: 15));
      _log("DELETE", url, response.statusCode, response.body);

      if (response.statusCode == 200) {
        _clientes.removeWhere((c) => c.id == id);
        if (!_disposed) notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('🔥 Error eliminando cliente: $e');
      return false;
    }
  }

  /// BÚSQUEDA FILTRADA
  Future<void> buscarClientes(String query) async {
    if (query.isEmpty) {
      await cargarClientes();
      return;
    }

    _isLoading = true;
    if (!_disposed) notifyListeners();

    try {
      final uri = _buildUri(_baseUrl, queryParams: {'search': query});
      final response = await apiClient
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      _log("GET SEARCH", uri.toString(), response.statusCode, response.body);

      if (response.statusCode == 200) {
        // 1. Recibir como dinámico
        final dynamic decodedData = json.decode(response.body);

        // 2. Extraer la lista soportando {clientes}, {data} o Array directo
        final List<dynamic> listaJson = _extractClientesList(decodedData);

        _clientes = listaJson
            .map((map) => ClienteModel.fromMap(map as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('🔥 Error en búsqueda: $e');
    } finally {
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }
}
