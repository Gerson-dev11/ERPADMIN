import 'dart:convert';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';

Uri megaadminUri(String path, [Map<String, dynamic>? query]) {
  final base = Uri.parse('${ApiConstants.baseUrl}/megaadmin/$path');
  if (query == null || query.isEmpty) return base;
  final params = <String, String>{};
  for (final entry in query.entries) {
    final value = entry.value;
    if (value == null) continue;
    final text = value.toString().trim();
    if (text.isEmpty) continue;
    params[entry.key] = text;
  }
  return params.isEmpty ? base : base.replace(queryParameters: params);
}

String? megaadminIsoDate(DateTime? date) {
  if (date == null) return null;
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String megaadminError(Object? error) => error is ApiException
    ? error.message
    : 'No pudimos completar la solicitud. Intenta nuevamente.';

class MegaadminListResult {
  const MegaadminListResult({
    required this.rows,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final List<Map<String, dynamic>> rows;
  final int page;
  final int limit;
  final int total;
  final int totalPages;
}

int _intValue(dynamic value, int fallback) =>
    int.tryParse(value?.toString() ?? '') ?? fallback;

Future<Map<String, dynamic>> megaadminGetMap(
  String path, [
  Map<String, dynamic>? query,
]) async {
  final data = await readApiResponse(
    apiClient.get(megaadminUri(path, query), headers: ApiConstants.defaultHeaders),
  );
  if (data is Map) return Map<String, dynamic>.from(data);
  throw const ApiException('El servidor devolvió una respuesta inesperada.');
}

Future<MegaadminListResult> megaadminGetList(
  String path, [
  Map<String, dynamic>? query,
]) async {
  final response = await apiClient
      .get(megaadminUri(path, query), headers: ApiConstants.defaultHeaders)
      .timeout(const Duration(seconds: 15));
  Object? body;
  try {
    body = jsonDecode(response.body);
  } catch (_) {
    body = null;
  }
  if (response.statusCode >= 200 &&
      response.statusCode < 300 &&
      body is Map &&
      body['ok'] == true) {
    final rawRows = body['data'];
    final rows = rawRows is List
        ? rawRows
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
        : <Map<String, dynamic>>[];
    final rawPagination = body['pagination'];
    final pagination = rawPagination is Map
        ? Map<String, dynamic>.from(rawPagination)
        : const <String, dynamic>{};
    final limit = _intValue(pagination['limit'], 50);
    final total = _intValue(pagination['total'], rows.length);
    final page = _intValue(pagination['page'], 1);
    final safeLimit = limit <= 0 ? 50 : limit;
    final totalPages = pagination['totalPages'] != null
        ? _intValue(pagination['totalPages'], 1)
        : (total == 0 ? 0 : (total + safeLimit - 1) ~/ safeLimit);
    return MegaadminListResult(
      rows: rows,
      page: page < 1 ? 1 : page,
      limit: safeLimit,
      total: total < 0 ? 0 : total,
      totalPages: totalPages < 0 ? 0 : totalPages,
    );
  }
  final message = body is Map && body['error'] is String
      ? body['error'] as String
      : 'El servidor no pudo completar la solicitud.';
  throw ApiException(message, response.statusCode);
}
