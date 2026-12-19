import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<File> _file() async {
  final dir = await getApplicationSupportDirectory();
  return File(p.join(dir.path, 'erpsocios_tenant.json'));
}

Future<Map<String, dynamic>?> readTenantJson() async {
  try {
    final file = await _file();
    if (!await file.exists()) return null;
    final raw = await file.readAsString();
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
    final file = await _file();
    await file.writeAsString(jsonEncode(data), flush: true);
  } catch (_) {}
}
