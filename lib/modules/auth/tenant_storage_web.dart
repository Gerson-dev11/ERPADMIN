import 'dart:convert';
import 'dart:js_interop';

@JS('window.localStorage')
external _Storage get _localStorage;

extension type _Storage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
}

const _key = 'erpsocios_tenant';

Future<Map<String, dynamic>?> readTenantJson() async {
  try {
    final raw = _localStorage.getItem(_key);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic>
        ? decoded
        : (decoded is Map ? Map<String, dynamic>.from(decoded) : null);
  } catch (_) {
    return null;
  }
}

Future<void> writeTenantJson(Map<String, dynamic> data) async {
  try {
    _localStorage.setItem(_key, jsonEncode(data));
  } catch (_) {}
}
