import 'package:frenzos/core/constants/ApiConstants.dart';

import 'tenant_storage_io.dart'
    if (dart.library.js_interop) 'tenant_storage_web.dart'
    as impl;

class BoundTenant {
  const BoundTenant({required this.empresaId, required this.empresaNombre});

  final int empresaId;
  final String empresaNombre;
}

class TenantStorage {
  const TenantStorage();

  Future<BoundTenant?> read() async {
    final data = await impl.readTenantJson();
    if (data == null || data['server'] != ApiConstants.baseUrl) return null;
    final id = int.tryParse(data['empresaId']?.toString() ?? '');
    final nombre = data['empresaNombre']?.toString();
    if (id == null || id <= 0 || nombre == null || nombre.isEmpty) return null;
    return BoundTenant(empresaId: id, empresaNombre: nombre);
  }

  Future<void> write(BoundTenant tenant) async {
    await impl.writeTenantJson({
      'server': ApiConstants.baseUrl,
      'empresaId': tenant.empresaId,
      'empresaNombre': tenant.empresaNombre,
    });
  }
}
