import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:frenzos/core/constants/ApiTransport.dart' if (dart.library.js_interop) 'ApiTransportWeb.dart';

import 'package:frenzos/core/constants/ApiConstants.dart';

final apiClient = SessionApiClient();

class SessionApiClient extends http.BaseClient {
  String? token;
  bool _authenticated = false;
  int _session = 0;
  final _cache = <Uri, _CachedRead>{};
  final _pending = <Uri, Future<http.Response>>{};

  set authenticated(bool value) {
    _authenticated = value;
    _session++;
    _cache.clear();
    _pending.clear();
  }

  String _path(Uri url) => url.path.startsWith('${_base.path}/')
      ? url.path.substring(_base.path.length)
      : '';

  String _group(Uri url) => _path(url).split('/').skip(1).firstOrNull ?? '';

  bool _canCache(Uri url) =>
      _authenticated &&
      url.hasAuthority &&
      url.origin == _base.origin &&
      !url.queryParameters.containsKey('version') &&
      _cachedRoutes.hasMatch(_path(url));

  static final _cachedRoutes = RegExp(
    r'^/(clientes|productos|historial/(periodos|detalle|invalidaciones|dashboard|notas)|contingencia/(pendientes|reportados|rechazados))$',
  );

  /// Emits the matching snapshot immediately, then the updated response if changed.
  Stream<http.Response> watchGet(
    Uri url, {
    Map<String, String>? headers,
    bool force = false,
  }) async* {
    final session = _session;
    final cached = _canCache(url) ? _cache[url] : null;
    if (cached != null) {
      yield cached.response;
      final maxAge = switch (_group(url)) {
        'clientes' => const Duration(minutes: 2),
        'productos' => const Duration(minutes: 1),
        _ => Duration.zero,
      };
      if (!force &&
          identical(cached, _cache[url]) &&
          !_pending.containsKey(url) &&
          DateTime.now().difference(cached.checkedAt) < maxAge) {
        return;
      }
    }
    if (session != _session) return;
    try {
      final response = await get(url, headers: headers);
      if (session == _session &&
          (response.statusCode != 200 ||
              response.body != cached?.response.body)) {
        yield response;
      }
    } catch (_) {
      if (session == _session) rethrow;
    }
  }

  @override
  Future<http.Response> get(Uri url, {Map<String, String>? headers}) {
    if (!_canCache(url)) {
      return super
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 15));
    }

    final pending = _pending[url];
    if (pending != null) return pending;

    final session = _session;
    late final Future<http.Response> request;
    request = _refresh(url, _cache[url], headers)
        .then<http.Response>((result) {
          if (session != _session) {
            throw http.ClientException('La sesión cambió.', url);
          }
          if (!identical(_pending[url], request)) {
            return get(url, headers: headers);
          }
          if (result.response.statusCode == 200 &&
              result.response.bodyBytes.length <= 512 * 1024) {
            _cache.remove(url);
            if (_cache.length >= 32) _cache.remove(_cache.keys.first);
            _cache[url] = result;
          }
          return result.response;
        })
        .whenComplete(() {
          if (identical(_pending[url], request)) _pending.remove(url);
        });
    _pending[url] = request;
    return request;
  }

  Future<_CachedRead> _refresh(
    Uri url,
    _CachedRead? previous,
    Map<String, String>? headers,
  ) async {
    final uri = url.replace(
      queryParameters: {
        ...url.queryParameters,
        'version': previous?.version ?? '',
        'soloCambios': '1',
      },
    );
    final remote = await super
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 15));
    var response = remote;
    String? version;
    if (remote.statusCode == 200) {
      final body = jsonDecode(remote.body);
      if (body is Map && body['version'] is String && body['cambio'] is bool) {
        version = body['version'] as String;
        if (body['cambio'] == false && previous?.version == version) {
          response = previous!.response;
        } else if (body['data'] != null) {
          response = http.Response(
            jsonEncode(body['data']),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
            request: remote.request,
          );
        } else {
          throw const FormatException(
            'La API no devolvió los datos solicitados.',
          );
        }
      }
    }
    return (version: version, response: response, checkedAt: DateTime.now());
  }

  void Function()? onUnauthorized;
  final _base = Uri.parse(ApiConstants.baseUrl);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final url = request.url;
    final local = const {'localhost', '127.0.0.1', '::1'}.contains(_base.host);
    if (_base.scheme != 'https' && !(_base.scheme == 'http' && local)) {
      throw StateError('Configura una URL HTTPS para conectarte a Sandri.');
    }
    if (!url.hasAuthority ||
        url.origin != _base.origin ||
        !url.path.startsWith('${_base.path}/')) {
      throw ArgumentError('La solicitud no corresponde a la API de Sandri.');
    }
    final current = token;
    final session = _session;
    final authenticated = _authenticated;
    if (current != null) {
      request.headers.putIfAbsent('Authorization', () => 'Bearer $current');
    }
    request.followRedirects = false;
    final response = await sendApiRequest(request);
    if (response.statusCode == 401 && authenticated && session == _session) {
      onUnauthorized?.call();
    }
    if (authenticated &&
        session == _session &&
        response.statusCode >= 200 &&
        response.statusCode < 300 &&
        const {'POST', 'PUT', 'PATCH', 'DELETE'}.contains(request.method)) {
      final groups = switch (_group(url)) {
        'clientes' => const {'clientes'},
        'productos' => const {'productos', 'historial'},
        'facturacion' ||
        'notas-credito' => const {'historial', 'contingencia', 'productos'},
        'contingencia' => const {
          'historial',
          'contingencia',
          'productos',
          'clientes',
        },
        _ => const <String>{},
      };
      // Keep the previous history snapshot to detect new invoices on return,
      // except when explicitly resending email or updating an existing record.
      final clearHistorial = _path(url).endsWith('/reenviar-correo');
      _cache.removeWhere(
        (uri, _) =>
            groups.contains(_group(uri)) &&
            (clearHistorial || _group(uri) != 'historial'),
      );
      _pending.removeWhere((uri, _) => groups.contains(_group(uri)));
    }
    return response;
  }
}

typedef _CachedRead = ({
  String? version,
  http.Response response,
  DateTime checkedAt,
});

class ApiException implements Exception {
  const ApiException(this.message, [this.status]);
  final int? status;
  final String message;
}

Future<Object?> readApiResponse(Future<http.Response> request) async {
  final response = await request.timeout(const Duration(seconds: 15));
  final Object? body = jsonDecode(response.body);
  if (body is Map &&
      response.statusCode >= 200 &&
      response.statusCode < 300 &&
      body['ok'] == true) {
    return body['data'];
  }
  throw ApiException(
    body is Map && body['error'] is String
        ? body['error'] as String
        : 'El servidor no pudo completar la solicitud.',
    response.statusCode,
  );
}
