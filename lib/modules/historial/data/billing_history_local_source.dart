import 'dart:convert';

import 'package:frenzos/core/database/ApiCacheService.dart';

/// Local data source for billing history queries and caching.
class BillingHistoryLocalSource {
  const BillingHistoryLocalSource();

  /// Returns cached history response for the given cache key, if available.
  Future<Map<String, dynamic>?> getCachedHistory(String key) async {
    final raw = await ApiCacheService.instance.getCachedBody(key);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  /// Stores history response in local cache.
  Future<void> cacheHistory(String key, Map<String, dynamic> data) async {
    await ApiCacheService.instance.saveCachedBody(key, jsonEncode(data));
  }

  /// Builds a deterministic cache key for history queries.
  String buildHistoryCacheKey({
    required String type,
    required int page,
    required int limit,
    required String query,
    String? startDate,
    String? endDate,
  }) {
    return 'history_${type}_p${page}_l${limit}_q${query}_s${startDate ?? ''}_e${endDate ?? ''}';
  }
}
