import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:frenzos/core/database/DataBaseHelper.dart';

/// Servicio de caché local en SQLite para respuestas GET.
/// Permite carga instantánea desde disco y sincronización en segundo plano
/// respetando la bandera `cambio` (true/false) del backend.
class ApiCacheService {
  ApiCacheService._();
  static final ApiCacheService instance = ApiCacheService._();

  Future<String?> getCachedBody(String key) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query(
        'api_cache',
        columns: ['payload'],
        where: 'cache_key = ?',
        whereArgs: [key],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return rows.first['payload'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedBody(String key, String body) async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.insert(
        'api_cache',
        {
          'cache_key': key,
          'payload': body,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {
      // Ignorar errores de escritura en caché para no interrumpir la UI
    }
  }

  Future<void> clearCache([String? keyPrefix]) async {
    try {
      final db = await DatabaseHelper.instance.database;
      if (keyPrefix == null) {
        await db.delete('api_cache');
      } else {
        await db.delete(
          'api_cache',
          where: 'cache_key LIKE ?',
          whereArgs: ['$keyPrefix%'],
        );
      }
    } catch (_) {}
  }

  /// Verifica si la respuesta JSON del backend indica `cambio: false`.
  bool hasNoChangeFlag(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded.containsKey('cambio')) {
        return decoded['cambio'] == false;
      }
    } catch (_) {}
    return false;
  }

  /// Flujo local-first + sincronización en segundo plano:
  /// 1. Carga datos locales si existen y llama a [onLocal].
  /// 2. Ejecuta [fetchRemote] en segundo plano.
  /// 3. Si el backend responde `cambio: false` y ya había caché, no actualiza.
  /// 4. Si hay cambios (o no había caché), guarda en SQLite y llama a [onRemote].
  Future<void> syncGet({
    required String cacheKey,
    required void Function(String body) onLocal,
    required Future<String?> Function() fetchRemote,
    required void Function(String body) onRemote,
  }) async {
    final cached = await getCachedBody(cacheKey);
    if (cached != null && cached.isNotEmpty) {
      onLocal(cached);
    }

    final remoteBody = await fetchRemote();
    if (remoteBody == null || remoteBody.isEmpty) return;

    if (cached != null && hasNoChangeFlag(remoteBody)) {
      return;
    }

    if (cached == remoteBody) {
      return;
    }

    await saveCachedBody(cacheKey, remoteBody);
    onRemote(remoteBody);
  }
}
