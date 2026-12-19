import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:frenzos/core/constants/ApiConstants.dart';

class StoredSession {
  const StoredSession(this.token, {this.megaadmin = false});

  final String token;
  final bool megaadmin;
}

class SessionStorage {
  const SessionStorage();

  static const _channel = MethodChannel('sandri/session');
  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<StoredSession?> read() async {
    if (!supported) return null;
    final data = await _channel.invokeMethod<String>('read');
    if (data == null) return null;
    final stored = jsonDecode(data);
    if (stored is Map && stored['server'] == ApiConstants.baseUrl) {
      final token = stored['token'];
      if (token is String && token.isNotEmpty) {
        return StoredSession(token, megaadmin: stored['megaadmin'] == true);
      }
    }
    return null;
  }

  Future<void> write(String token, {bool megaadmin = false}) async {
    if (supported) {
      await _channel.invokeMethod<void>(
        'write',
        jsonEncode({
          'server': ApiConstants.baseUrl,
          'token': token,
          if (megaadmin) 'megaadmin': true,
        }),
      );
    }
  }

  Future<void> clear() async {
    if (supported) await _channel.invokeMethod<void>('clear');
  }
}
