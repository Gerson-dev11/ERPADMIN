import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/modules/auth/SessionStorage.dart';
import 'package:frenzos/modules/auth/TenantStorage.dart';

enum AccountRole {
  megaadmin('Mega Admin'),
  administrador('Administrador'),
  gerente('Gerente'),
  vendedor('Vendedor');

  const AccountRole(this.label);
  final String label;

  static AccountRole fromApi(String? value) {
    final role = value?.trim().toLowerCase();
    for (final candidate in AccountRole.values) {
      if (candidate.name == role) return candidate;
    }
    throw FormatException('Rol de usuario no reconocido: $value');
  }
}

class BusinessUser {
  const BusinessUser({
    required this.id,
    required this.name,
    required this.role,
    required this.active,
    this.permisos = const {},
  });

  final int id;
  final String name;
  final AccountRole role;
  final bool active;
  final Set<String> permisos;

  bool get isMegaAdmin => role == AccountRole.megaadmin;

  bool get isAdmin =>
      role == AccountRole.administrador ||
      role == AccountRole.megaadmin ||
      permisos.contains('*');

  bool get hasFullAccess =>
      permisos.contains('*') ||
      (permisos.isEmpty &&
          (role == AccountRole.administrador || role == AccountRole.megaadmin));

  bool can(String permiso) => hasFullAccess || permisos.contains(permiso);

  bool get canReadHistory => permisos.isNotEmpty
      ? can('historial.leer')
      : (role == AccountRole.administrador ||
            role == AccountRole.megaadmin ||
            role == AccountRole.gerente);

  factory BusinessUser.fromJson(Map json) {
    final rawPermisos = json['permisos'];
    final parsedPermisos = rawPermisos is Iterable
        ? rawPermisos
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toSet()
        : const <String>{};
    return BusinessUser(
      id: int.parse(json['id'].toString()),
      name: json['nombre'] as String,
      role: AccountRole.fromApi(json['rol']?.toString()),
      active: json['activo'] as bool,
      permisos: parsedPermisos,
    );
  }
}

class AuthController extends ChangeNotifier {
  AuthController() {
    apiClient.onUnauthorized = _expire;
    _restoring = kIsWeb || _storage.supported;
    unawaited(_restore());
  }

  final _storage = const SessionStorage();
  final _tenantStorage = const TenantStorage();
  bool _restoring = false;
  bool get restoring => _restoring;
  BusinessUser? _user;
  Map<String, dynamic>? _empresa;
  List<Map<String, dynamic>> _puestos = [];
  int? _puestoId;
  int? _boundEmpresaId;
  String? _boundEmpresaNombre;
  bool _megaadmin = false;
  List<Map<String, dynamic>> _megaadminEmpresas = [];
  int? _megaadminEmpresaId;
  Timer? _timer;
  bool _busy = false;
  bool _disposed = false;
  String? _message;

  BusinessUser? get user => _user;
  Map<String, dynamic>? get empresa => _empresa;
  List<Map<String, dynamic>> get puestos => _puestos;
  int? get puestoId => _puestoId;
  int? get boundEmpresaId => _boundEmpresaId;
  String? get boundEmpresaNombre => _boundEmpresaNombre;
  bool get isMegaadmin => _megaadmin;
  List<Map<String, dynamic>> get megaadminEmpresas => _megaadminEmpresas;
  int? get megaadminEmpresaId => _megaadminEmpresaId;
  Map<String, dynamic>? get megaadminEmpresaSeleccionada {
    final selected = _megaadminEmpresaId;
    if (selected == null) return null;
    for (final empresa in _megaadminEmpresas) {
      if (int.tryParse(empresa['id'].toString()) == selected) return empresa;
    }
    return null;
  }

  bool get busy => _busy;
  String? get message => _message;

  List<Map<String, dynamic>> _asMapList(dynamic value) => value is List
      ? value
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
      : const [];

  Future<void> _restore() async {
    try {
      final bound = await _tenantStorage.read();
      if (!_disposed && bound != null) {
        _boundEmpresaId = bound.empresaId;
        _boundEmpresaNombre = bound.empresaNombre;
      }
      if (!kIsWeb && !_storage.supported) return;
      final stored = await _storage.read().timeout(const Duration(seconds: 3));
      if (_disposed || (!kIsWeb && stored == null)) return;
      apiClient.token = stored?.token;
      await _restoreMegaadmin();
    } on ApiException catch (error) {
      if (error.status == 401 || error.status == 403) {
        await _clearStoredSession();
      }
      if (!_disposed) apiClient.token = null;
    } catch (_) {
      if (!_disposed) apiClient.token = null;
    } finally {
      _restoring = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _restoreMegaadmin() async {
    final data =
        await readApiResponse(
              apiClient.get(
                Uri.parse('${ApiConstants.baseUrl}/megaadmin/auth/me'),
                headers: ApiConstants.defaultHeaders,
              ),
            )
            as Map;
    if (_disposed) return;
    final expiration = DateTime.tryParse(data['expiraEn']?.toString() ?? '');
    _setMegaadminContext(data);
    _open(BusinessUser.fromJson(data), expiration);
  }

  void _open(BusinessUser user, DateTime? expiration) {
    if (!user.active ||
        (expiration != null && !expiration.isAfter(DateTime.now()))) {
      throw const ApiException('La sesión ya no es válida.', 401);
    }
    _user = user;
    apiClient.authenticated = true;
    _timer?.cancel();
    if (expiration != null)
      _timer = Timer(expiration.difference(DateTime.now()), _expire);
  }

  void _setMegaadminContext(Map data) {
    _megaadmin = true;
    _megaadminEmpresas = _asMapList(data['empresas']);
    if (_megaadminEmpresaId != null &&
        !_megaadminEmpresas.any(
          (e) => int.tryParse(e['id'].toString()) == _megaadminEmpresaId,
        )) {
      _megaadminEmpresaId = null;
    }
    _empresa = null;
    _puestos = [];
    _puestoId = null;
  }

  void selectMegaadminEmpresa(int? empresaId) {
    if (empresaId != null &&
        !_megaadminEmpresas.any(
          (e) => int.tryParse(e['id'].toString()) == empresaId,
        )) {
      return;
    }
    if (_megaadminEmpresaId == empresaId) return;
    _megaadminEmpresaId = empresaId;
    notifyListeners();
  }

  void updateCurrentUserName(String nombre) {
    final current = _user;
    final clean = nombre.trim();
    if (current == null || clean.isEmpty || current.name == clean) return;
    _user = BusinessUser(
      id: current.id,
      name: clean,
      role: current.role,
      active: current.active,
      permisos: current.permisos,
    );
    notifyListeners();
  }

  Future<void> selectPuesto(int puestoId) async {
    if (!_puestos.any((p) => int.tryParse(p['id'].toString()) == puestoId)) {
      throw const ApiException('Puesto no autorizado.');
    }
    await readApiResponse(
      apiClient.post(
        Uri.parse('${ApiConstants.baseUrl}/auth/puesto'),
        headers: ApiConstants.defaultHeaders,
        body: jsonEncode({'puestoId': puestoId}),
      ),
    );
    _puestoId = puestoId;
    notifyListeners();
  }

  Future<void> _clearStoredSession() async {
    try {
      await _storage.clear();
    } catch (_) {
      debugPrint('No se pudo limpiar el almacenamiento de sesión.');
    }
  }

  Future<Map> _loginRequest(
    String path,
    String usuario,
    String password, {
    required bool includeEmpresaId,
  }) async {
    final result =
        await readApiResponse(
              apiClient.post(
                Uri.parse('${ApiConstants.baseUrl}$path'),
                headers: ApiConstants.defaultHeaders,
                body: jsonEncode({
                  'usuario': usuario.trim(),
                  'clave': password,
                  if (includeEmpresaId && _boundEmpresaId != null)
                    'empresaId': _boundEmpresaId,
                }),
              ),
            )
            as Map;
    return result;
  }

  Future<void> signIn(String usuario, String password) async {
    if (_busy || _restoring || _user != null) return;
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      final result = await _loginRequest(
        '/megaadmin/auth/login',
        usuario,
        password,
        includeEmpresaId: false,
      );
      final user = BusinessUser.fromJson(result['usuario'] as Map);
      if (!user.isMegaAdmin) {
        throw const ApiException(
          'Esta aplicación es exclusiva para administradores globales (Megaadmin).',
          403,
        );
      }
      final token = result['token'] as String;
      final expiration = DateTime.parse(result['expiraEn'] as String);
      if (_disposed) return;
      if (token.isEmpty && !kIsWeb) throw const FormatException('Falta la sesión.');
      _megaadmin = true;
      if (!kIsWeb) {
        apiClient.token = token;
        try {
          await _storage.write(token, megaadmin: true);
        } catch (_) {
          debugPrint(
            'La sesión solo se conservará mientras la app esté abierta.',
          );
        }
      }
      if (!_disposed) _open(user, expiration);
      if (!_disposed) {
        _setMegaadminContext(result);
      }
    } on ApiException catch (error) {
      _message = error.message;
    } catch (_) {
      _message = 'No pudimos conectarnos al servidor. Intenta nuevamente.';
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _expire() {
    unawaited(_clearStoredSession());
    _clear('Tu sesión terminó. Ingresa tu contraseña para continuar.');
  }

  Future<void> signOut() async {
    final token = apiClient.token;
    final megaadmin = _megaadmin;
    if (_user == null || _busy) return;
    _busy = true;
    _clear();
    await _clearStoredSession();
    try {
      await apiClient
          .post(
            Uri.parse(
              '${ApiConstants.baseUrl}/${megaadmin ? 'megaadmin/auth/logout' : 'auth/logout'}',
            ),
            headers: ApiConstants.headersWithExtra({
              if (token != null) 'Authorization': 'Bearer $token',
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // La sesión local ya se cerró y la del servidor tiene vencimiento.
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _clear([String? message]) {
    _timer?.cancel();
    apiClient.token = null;
    apiClient.authenticated = false;
    _user = null;
    _empresa = null;
    _puestos = [];
    _puestoId = null;
    _megaadmin = false;
    _megaadminEmpresas = [];
    _megaadminEmpresaId = null;
    _message = message;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    apiClient.onUnauthorized = null;
    apiClient.authenticated = false;
    apiClient.token = null;
    super.dispose();
  }
}
