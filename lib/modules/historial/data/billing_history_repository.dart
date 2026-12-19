import 'dart:convert';

import 'package:frenzos/modules/historial/data/billing_history_local_source.dart';
import 'package:frenzos/modules/historial/data/billing_history_remote_source.dart';

/// Repository coordinating remote endpoints and local cache for billing history.
class BillingHistoryRepository {
  const BillingHistoryRepository({
    this.remote = const BillingHistoryRemoteSource(),
    this.local = const BillingHistoryLocalSource(),
  });

  final BillingHistoryRemoteSource remote;
  final BillingHistoryLocalSource local;

  /// Loads billing history, falling back to local cache if the network fails.
  Future<Map<String, dynamic>> getHistory({
    required String type,
    required int page,
    required int limit,
    required String query,
    String? startDate,
    String? endDate,
  }) async {
    final cacheKey = local.buildHistoryCacheKey(
      type: type,
      page: page,
      limit: limit,
      query: query,
      startDate: startDate,
      endDate: endDate,
    );

    try {
      final response = await remote.fetchHistory(
        type: type,
        page: page,
        limit: limit,
        query: query,
        startDate: startDate,
        endDate: endDate,
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        await local.cacheHistory(cacheKey, decoded);
        return decoded;
      }
      throw StateError('HTTP ${response.statusCode}');
    } catch (_) {
      final cached = await local.getCachedHistory(cacheKey);
      if (cached is Map<String, dynamic>) {
        return cached;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getDocumentDetail(String id) async {
    final response = await remote.fetchDocumentDetail(id);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw StateError('HTTP ${response.statusCode}');
  }

  Future<Map<String, dynamic>> invalidateDocument(
    Map<String, dynamic> payload,
  ) async {
    final response = await remote.invalidateDocument(payload);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw StateError('HTTP ${response.statusCode}');
  }

  Future<Map<String, dynamic>> createCreditNote(
    Map<String, dynamic> payload,
  ) async {
    final response = await remote.createCreditNote(payload);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw StateError('HTTP ${response.statusCode}');
  }

  Future<Map<String, dynamic>> createReturn(
    Map<String, dynamic> payload,
  ) async {
    final response = await remote.createReturn(payload);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw StateError('HTTP ${response.statusCode}');
  }

  Future<Map<String, dynamic>> fetchPublicVerification(Uri uri) {
    return remote.fetchPublicVerification(uri);
  }
}
