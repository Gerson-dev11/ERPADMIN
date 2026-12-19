import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';

/// Remote data source handling HTTP endpoint connections for billing history.
class BillingHistoryRemoteSource {
  const BillingHistoryRemoteSource();

  /// Fetches paginated billing history documents from the backend.
  Future<http.Response> fetchHistory({
    required String type,
    required int page,
    required int limit,
    required String query,
    String? startDate,
    String? endDate,
  }) async {
    final params = <String, String>{
      'type': type,
      'page': page.toString(),
      'limit': limit.toString(),
      if (query.isNotEmpty) 'search': query,
      if (startDate != null && startDate.isNotEmpty) 'startDate': startDate,
      if (endDate != null && endDate.isNotEmpty) 'endDate': endDate,
    };
    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/hacienda/history',
    ).replace(queryParameters: params);
    return apiClient.get(uri);
  }

  /// Fetches full detail for a specific fiscal document.
  Future<http.Response> fetchDocumentDetail(String id) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/hacienda/document/$id');
    return apiClient.get(uri);
  }

  /// Sends an invalidation (anulación) request for a document.
  Future<http.Response> invalidateDocument(
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/hacienda/invalidate');
    return apiClient.post(
      uri,
      body: jsonEncode(payload),
    );
  }

  /// Sends a credit note (nota de crédito) request.
  Future<http.Response> createCreditNote(
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/hacienda/credit-note');
    return apiClient.post(
      uri,
      body: jsonEncode(payload),
    );
  }

  /// Sends a product return (devolución) request.
  Future<http.Response> createReturn(
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/hacienda/return');
    return apiClient.post(
      uri,
      body: jsonEncode(payload),
    );
  }

  /// Fetches public Hacienda verification data from an external URI.
  Future<Map<String, dynamic>> fetchPublicVerification(Uri uri) async {
    final response = await apiClient.get(uri);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    }
    throw StateError('HTTP ${response.statusCode}');
  }
}
