import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_api.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_ui.dart';

/// Módulos visibles en la app cliente (`frontend`), mapeados a permisos del backend.
enum MegaadminModuleAccess {
  sales(
    label: 'Punto de venta',
    subtitle: 'Facturación rápida y cobros',
    icon: Icons.point_of_sale_rounded,
    perms: ['facturas.emitir'],
  ),
  inventory(
    label: 'Inventario',
    subtitle: 'Ver, crear y editar productos',
    icon: Icons.inventory_2_outlined,
    perms: ['productos.leer', 'productos.escribir'],
  ),
  clients(
    label: 'Clientes',
    subtitle: 'Ver, crear, editar y eliminar',
    icon: Icons.people_outline_rounded,
    perms: ['clientes.leer', 'clientes.escribir', 'clientes.eliminar'],
  ),
  history(
    label: 'Resumen y Facturación',
    subtitle: 'Dashboard, historial, anular y NC',
    icon: Icons.receipt_long_outlined,
    perms: ['historial.leer', 'facturas.anular', 'notas-credito.emitir'],
  ),
  stats(
    label: 'Estadísticas',
    subtitle: 'Métricas y reportes tributarios',
    icon: Icons.bar_chart_rounded,
    perms: ['estadisticas.leer'],
  ),
  users(
    label: 'Usuarios y roles',
    subtitle: 'Crear, editar permisos y eliminar cuentas',
    icon: Icons.manage_accounts_outlined,
    perms: ['usuarios.gestionar'],
  ),
  settings(
    label: 'Configuración',
    subtitle: 'Unidades de medida y categorías',
    icon: Icons.tune_rounded,
    perms: ['configuracion.gestionar'],
  );

  const MegaadminModuleAccess({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.perms,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final List<String> perms;

  static Set<MegaadminModuleAccess> defaultsForRole(String rol) {
    return switch (rol) {
      'administrador' => MegaadminModuleAccess.values.toSet(),
      'gerente' => {
        MegaadminModuleAccess.history,
        MegaadminModuleAccess.inventory,
        MegaadminModuleAccess.stats,
        MegaadminModuleAccess.settings,
      },
      _ => {MegaadminModuleAccess.sales, MegaadminModuleAccess.clients},
    };
  }

  static Set<MegaadminModuleAccess> fromPermisos(
    String rol,
    Object? rawPermisos,
  ) {
    final permisos = rawPermisos is List
        ? rawPermisos
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];
    if (permisos.contains('*')) return MegaadminModuleAccess.values.toSet();
    if (permisos.isEmpty) return defaultsForRole(rol);
    return MegaadminModuleAccess.values
        .where((m) => m.perms.any(permisos.contains))
        .toSet();
  }

  static List<String> toPermisos(
    String rol,
    Set<MegaadminModuleAccess> modules,
  ) {
    if (rol == 'administrador' &&
        modules.length == MegaadminModuleAccess.values.length) {
      return const ['*'];
    }
    return [for (final m in modules) ...m.perms];
  }
}

/// Diálogo reutilizable para crear o editar un usuario de un tenant,
/// incluyendo su contraseña (sin conocer la anterior) y los módulos permitidos.
class MegaadminUserFormDialog extends StatefulWidget {
  const MegaadminUserFormDialog({
    super.key,
    required this.empresas,
    this.initialEmpresaId,
    this.lockEmpresa = false,
    this.existingUser,
    this.establecimientos,
  });

  final List<Map<String, dynamic>> empresas;
  final int? initialEmpresaId;
  final bool lockEmpresa;
  final Map<String, dynamic>? existingUser;
  final List<Map<String, dynamic>>? establecimientos;

  @override
  State<MegaadminUserFormDialog> createState() =>
      _MegaadminUserFormDialogState();
}

class _MegaadminUserFormDialogState extends State<MegaadminUserFormDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  final _clave = TextEditingController();
  bool _showClave = false;
  int? _empresaId;
  int? _puestoId;
  List<Map<String, dynamic>> _establecimientos = [];
  bool _loadingEstablecimientos = false;
  late String _rol;
  late bool _activo;
  late Set<MegaadminModuleAccess> _modules;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existingUser != null;
  bool get _isProtegido => widget.existingUser?['protegido'] == true;

  @override
  void initState() {
    super.initState();
    final user = widget.existingUser;
    _nombre = TextEditingController(text: (user?['nombre'] ?? '').toString());
    _rol = (user?['rol'] ?? 'vendedor').toString();
    _activo = user?['activo'] != false;

    final rawPermisos = user?['permisos'];
    final permisos = (rawPermisos as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    _modules = _isEdit
        ? MegaadminModuleAccess.fromPermisos(_rol, permisos)
        : MegaadminModuleAccess.defaultsForRole(_rol);

    final ids = widget.empresas
        .map((e) => int.tryParse(e['id'].toString()))
        .whereType<int>()
        .toList();
    final userEmpId = int.tryParse(user?['empresa_id']?.toString() ?? '');
    final candidate = userEmpId ?? widget.initialEmpresaId;
    _empresaId = candidate != null && (ids.isEmpty || ids.contains(candidate))
        ? candidate
        : (ids.isNotEmpty ? ids.first : null);

    final rawPuestoIds = (user?['puestoIds'] as List<dynamic>? ?? [])
        .map((e) => int.tryParse(e.toString()))
        .whereType<int>()
        .toList();
    _puestoId = user == null
        ? null
        : (rawPuestoIds.isNotEmpty ? rawPuestoIds.first : null);
    if (_isEdit && _puestoId == null) {
      _modules.remove(MegaadminModuleAccess.sales);
    }
    _establecimientos = List<Map<String, dynamic>>.from(
      widget.establecimientos ?? const [],
    );
    if (_establecimientos.isEmpty && _empresaId != null) {
      _loadEstablecimientos(_empresaId!);
    } else {
      if (!_isEdit) _ensureDefaultPuesto();
    }
  }

  void _ensureDefaultPuesto() {
    if (_isEdit && _puestoId == null) {
      _modules.remove(MegaadminModuleAccess.sales);
      return;
    }
    if (_establecimientos.isEmpty) {
      _modules.remove(MegaadminModuleAccess.sales);
      return;
    }
    final ids = _establecimientos
        .map((e) => int.tryParse(e['puestoId'].toString()))
        .whereType<int>()
        .toList();
    if (_puestoId == null || !ids.contains(_puestoId)) {
      final principal = _establecimientos
          .where((e) => e['principal'] == true)
          .firstOrNull;
      _puestoId = int.tryParse(
        (principal ?? _establecimientos.first)['puestoId'].toString(),
      );
    }
  }

  Future<void> _loadEstablecimientos(int empresaId) async {
    setState(() => _loadingEstablecimientos = true);
    try {
      final data =
          await readApiResponse(
                apiClient.get(
                  megaadminUri('empresas/$empresaId/establecimientos'),
                  headers: ApiConstants.defaultHeaders,
                ),
              )
              as List;
      if (!mounted || _empresaId != empresaId) return;
      setState(() {
        _establecimientos = data
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _ensureDefaultPuesto();
        _loadingEstablecimientos = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingEstablecimientos = false);
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_empresaId == null) {
      setState(() => _error = 'Selecciona una empresa.');
      return;
    }
    if (!_form.currentState!.validate()) return;
    if (_puestoId == null && _modules.contains(MegaadminModuleAccess.sales)) {
      setState(
        () => _error =
            'Asigna un punto de venta antes de habilitar el módulo Punto de venta.',
      );
      return;
    }
    if (_modules.isEmpty) {
      setState(() => _error = 'Selecciona al menos un módulo permitido.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final permisos = MegaadminModuleAccess.toPermisos(_rol, _modules);
      if (_isEdit) {
        final userId = widget.existingUser!['id'];
        final body = <String, dynamic>{
          'nombre': _nombre.text.trim(),
          if (!_isProtegido) 'rol': _rol,
          if (!_isProtegido) 'activo': _activo,
          'permisos': permisos,
          'puestoIds': _puestoId == null ? <int>[] : [_puestoId],
          if (_clave.text.isNotEmpty) 'clave': _clave.text,
        };
        await readApiResponse(
          apiClient.patch(
            megaadminUri('empresas/$_empresaId/usuarios/$userId'),
            headers: ApiConstants.defaultHeaders,
            body: jsonEncode(body),
          ),
        );
      } else {
        await readApiResponse(
          apiClient.post(
            megaadminUri('empresas/$_empresaId/usuarios'),
            headers: ApiConstants.defaultHeaders,
            body: jsonEncode({
              'nombre': _nombre.text.trim(),
              'rol': _rol,
              'clave': _clave.text,
              'permisos': permisos,
              'puestoIds': _puestoId == null ? <int>[] : [_puestoId],
            }),
          ),
        );
      }
      if (mounted) {
        Navigator.pop(context, (empresaId: _empresaId!, saved: true));
      }
    } catch (error) {
      if (mounted) setState(() => _error = megaadminError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final labelStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: p.textMuted,
    );

    final leftCol = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MegaadminModalSectionTitle('Datos de la cuenta'),
        const SizedBox(height: 12),
        if (!widget.lockEmpresa && !_isEdit && widget.empresas.isNotEmpty) ...[
          Text('Empresa', style: labelStyle),
          const SizedBox(height: 5),
          DropdownButtonFormField<int>(
            initialValue: _empresaId,
            isExpanded: true,
            items: [
              for (final empresa in widget.empresas)
                DropdownMenuItem<int>(
                  value: int.tryParse(empresa['id'].toString()),
                  child: Text(
                    empresa['nombre'].toString(),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _saving
                ? null
                : (value) {
                    setState(() {
                      _empresaId = value;
                      _puestoId = null;
                      _establecimientos = [];
                    });
                    if (value != null) _loadEstablecimientos(value);
                  },
          ),
          const SizedBox(height: 12),
        ],
        Text('Usuario', style: labelStyle),
        const SizedBox(height: 5),
        TextFormField(
          controller: _nombre,
          enabled: !_saving,
          maxLength: 120,
          decoration: const InputDecoration(
            hintText: 'Nombre de usuario',
            counterText: '',
          ),
          validator: (value) => (value ?? '').trim().length < 2
              ? 'Mínimo 2 caracteres.'
              : null,
        ),
        const SizedBox(height: 12),
        Text('Rol', style: labelStyle),
        const SizedBox(height: 5),
        DropdownButtonFormField<String>(
          initialValue: _rol,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'vendedor', child: Text('Vendedor')),
            DropdownMenuItem(value: 'gerente', child: Text('Gerente')),
            DropdownMenuItem(
              value: 'administrador',
              child: Text('Administrador'),
            ),
          ],
          onChanged: _saving || _isProtegido
              ? null
              : (value) {
                  final next = value ?? 'vendedor';
                  setState(() {
                    _rol = next;
                    if (!_isEdit) {
                      _modules = MegaadminModuleAccess.defaultsForRole(next);
                      if (_puestoId == null) {
                        _modules.remove(MegaadminModuleAccess.sales);
                      }
                    }
                  });
                },
        ),
        const SizedBox(height: 12),
        Text('Punto de venta asignado', style: labelStyle),
        const SizedBox(height: 5),
        if (_loadingEstablecimientos)
          Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.baseBg,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: p.border),
            ),
            child: const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        else
          DropdownButtonFormField<int>(
            initialValue: _establecimientos.any(
              (e) => int.tryParse(e['puestoId'].toString()) == _puestoId,
            )
                ? _puestoId
                : -1,
            isExpanded: true,
            style: TextStyle(fontSize: 12.5, color: p.textPrimary),
            items: [
              const DropdownMenuItem<int>(
                value: -1,
                child: Text(
                  'Sin punto de venta asignado',
                  maxLines: 1,
                ),
              ),
              for (final est in _establecimientos)
                DropdownMenuItem<int>(
                  value: int.tryParse(est['puestoId'].toString()),
                  child: Text(
                    '${est['codigoSucursal']} - ${est['nombreSucursal']} · ${est['codigoPunto']} (${est['nombrePunto']})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
            ],
            onChanged: _saving
                ? null
                : (value) => setState(() {
                    _puestoId = value == -1 ? null : value;
                    if (_puestoId == null) {
                      _modules.remove(MegaadminModuleAccess.sales);
                    }
                  }),
          ),
        const SizedBox(height: 12),
        Text(
          _isEdit ? 'Nueva contraseña (opcional)' : 'Contraseña',
          style: labelStyle,
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: _clave,
          enabled: !_saving,
          obscureText: !_showClave,
          maxLength: 128,
          decoration: InputDecoration(
            hintText: _isEdit
                ? 'Deja vacío para mantener la actual'
                : 'Mínimo 8 caracteres',
            counterText: '',
            suffixIcon: IconButton(
              tooltip: _showClave ? 'Ocultar' : 'Mostrar',
              icon: Icon(
                _showClave
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: p.textMuted,
              ),
              onPressed: () => setState(() => _showClave = !_showClave),
            ),
          ),
          validator: (value) {
            final text = value ?? '';
            if (!_isEdit && text.length < 8) return 'Mínimo 8 caracteres.';
            if (_isEdit && text.isNotEmpty && text.length < 8) {
              return 'Mínimo 8 caracteres.';
            }
            return null;
          },
        ),
        if (_isEdit && !_isProtegido) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: p.baseBg,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: p.border),
            ),
            child: SwitchListTile.adaptive(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Usuario activo',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              value: _activo,
              onChanged: _saving ? null : (v) => setState(() => _activo = v),
            ),
          ),
        ],
      ],
    );

    final rightCol = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MegaadminModalSectionTitle('Módulos permitidos en la app'),
        const SizedBox(height: 4),
        Text(
          'Controla qué vistas tiene habilitadas este usuario al iniciar sesión.',
          style: TextStyle(fontSize: 11.5, color: p.textMuted),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < MegaadminModuleAccess.values.length; i++) ...[
          if (i > 0) Divider(height: 1, color: p.border),
          Builder(
            builder: (_) {
              final m = MegaadminModuleAccess.values[i];
              final isSalesBlocked =
                  m == MegaadminModuleAccess.sales && _puestoId == null;
              final checked = !isSalesBlocked && _modules.contains(m);
              return InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: _saving || isSalesBlocked
                    ? null
                    : () => setState(() {
                        if (checked) {
                          _modules.remove(m);
                        } else {
                          _modules.add(m);
                        }
                      }),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        m.icon,
                        size: 17,
                        color: isSalesBlocked
                            ? p.textMuted.withValues(alpha: 0.45)
                            : p.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.label,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: isSalesBlocked
                                    ? p.textMuted
                                    : p.textPrimary,
                              ),
                            ),
                            Text(
                              m.subtitle,
                              style: TextStyle(
                                fontSize: 11,
                                color: isSalesBlocked
                                    ? p.textMuted.withValues(alpha: 0.7)
                                    : p.textMuted,
                              ),
                            ),
                            if (isSalesBlocked) ...[
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 12,
                                    color: p.amber,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Asigna un punto de venta para habilitar este módulo',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                        color: p.amber,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Checkbox(
                        value: checked,
                        activeColor: p.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        onChanged: _saving || isSalesBlocked
                            ? null
                            : (v) => setState(() {
                                if (v == true) {
                                  _modules.add(m);
                                } else {
                                  _modules.remove(m);
                                }
                              }),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );

    return MegaadminModalShell(
      title: _isEdit ? 'Editar usuario' : 'Crear usuario',
      subtitle: _isEdit
          ? 'Administra rol, módulos visibles en la app y contraseña'
          : 'Agrega una cuenta y define qué módulos puede ver en la app',
      icon: _isEdit
          ? Icons.manage_accounts_outlined
          : Icons.person_add_alt_1_rounded,
      badge: _isEdit && _nombre.text.trim().isNotEmpty
          ? MegaadminModalTag(label: _nombre.text.trim(), color: p.textMuted)
          : null,
      maxWidth: 860,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 620) {
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 42, child: leftCol),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: VerticalDivider(width: 1, color: p.border),
                        ),
                        Expanded(flex: 58, child: rightCol),
                      ],
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    leftCol,
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Divider(height: 1, color: p.border),
                    ),
                    rightCol,
                  ],
                );
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: p.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: p.red.withValues(alpha: 0.35)),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(fontSize: 12, color: p.red),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        MegaadminModalButton(
          label: 'Cancelar',
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        MegaadminModalButton(
          label: _saving
              ? (_isEdit ? 'Guardando…' : 'Creando…')
              : (_isEdit ? 'Guardar cambios' : 'Crear cuenta'),
          primary: true,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}

/// Diálogo rápido para cambiar la contraseña de un usuario sin conocer la actual.
class MegaadminChangePasswordDialog extends StatefulWidget {
  const MegaadminChangePasswordDialog({
    super.key,
    required this.empresaId,
    required this.userId,
    required this.userName,
  });

  final int empresaId;
  final int userId;
  final String userName;

  @override
  State<MegaadminChangePasswordDialog> createState() =>
      _MegaadminChangePasswordDialogState();
}

class _MegaadminChangePasswordDialogState
    extends State<MegaadminChangePasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _clave = TextEditingController();
  bool _show = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await readApiResponse(
        apiClient.patch(
          megaadminUri(
            'empresas/${widget.empresaId}/usuarios/${widget.userId}',
          ),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'clave': _clave.text}),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = megaadminError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return MegaadminModalShell(
      title: 'Cambiar contraseña',
      subtitle: 'No requiere contraseña actual',
      badge: MegaadminModalTag(label: widget.userName, color: p.textMuted),
      icon: Icons.lock_reset_rounded,
      maxWidth: 440,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nueva contraseña',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: p.textMuted,
              ),
            ),
            const SizedBox(height: 5),
            TextFormField(
              controller: _clave,
              enabled: !_saving,
              obscureText: !_show,
              maxLength: 128,
              decoration: InputDecoration(
                hintText: 'Mínimo 8 caracteres',
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: _show ? 'Ocultar' : 'Mostrar',
                  icon: Icon(
                    _show
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: p.textMuted,
                  ),
                  onPressed: () => setState(() => _show = !_show),
                ),
              ),
              validator: (v) =>
                  (v ?? '').length < 8 ? 'Mínimo 8 caracteres.' : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(fontSize: 12, color: p.red)),
            ],
          ],
        ),
      ),
      actions: [
        MegaadminModalButton(
          label: 'Cancelar',
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        MegaadminModalButton(
          label: _saving ? 'Guardando…' : 'Actualizar clave',
          primary: true,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}
