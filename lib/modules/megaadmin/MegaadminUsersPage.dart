import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_api.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_ui.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_user_modules.dart';

String _rolLabel(String rol) => switch (rol) {
  'administrador' => 'Administrador',
  'gerente' => 'Gerente',
  'vendedor' => 'Vendedor',
  'megaadmin' => 'Mega Admin',
  _ => rol,
};

class MegaadminUsersPage extends StatefulWidget {
  const MegaadminUsersPage({super.key, this.active = true});

  final bool active;

  @override
  State<MegaadminUsersPage> createState() => _MegaadminUsersPageState();
}

class _MegaadminUsersPageState extends State<MegaadminUsersPage> {
  final _number = NumberFormat.decimalPattern('en_US');
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  String _rol = '';
  String _activo = '';
  int _page = 1;
  static const int _limit = 25;
  int? _empresaId;
  int _requestId = 0;
  bool _ready = false;
  bool _loading = true;
  bool _hasLoaded = false;
  String? _error;
  List<Map<String, dynamic>> _rows = [];
  int _total = 0;
  int _totalPages = 0;
  int _currentPage = 1;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final empresaId = context.watch<AuthController>().megaadminEmpresaId;
    if (!_ready || empresaId != _empresaId) {
      _ready = true;
      _empresaId = empresaId;
      _page = 1;
      _loading = true;
      _error = null;
      _rows = [];
      _hasLoaded = false;
      unawaited(_fetch());
    }
  }

  Future<void> _fetch() async {
    final request = ++_requestId;
    try {
      final result = await megaadminGetList('usuarios', {
        'empresaId': _empresaId,
        'search': _searchCtrl.text.trim(),
        'rol': _rol,
        'activo': _activo,
        'page': _page,
        'limit': _limit,
      });
      if (!mounted || request != _requestId) return;
      setState(() {
        _rows = result.rows;
        _total = result.total;
        _totalPages = result.totalPages;
        _currentPage = result.page;
        _loading = false;
        _hasLoaded = true;
        _error = null;
      });
    } catch (error) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _error = megaadminError(error);
        _loading = false;
        _hasLoaded = true;
      });
    }
  }

  void _reload() {
    setState(() {
      _loading = true;
      _error = null;
    });
    unawaited(_fetch());
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _page = 1;
      _reload();
    });
  }

  void _setRol(String value) {
    if (_rol == value) return;
    setState(() => _rol = value);
    _page = 1;
    _reload();
  }

  void _setActivo(String value) {
    if (_activo == value) return;
    setState(() => _activo = value);
    _page = 1;
    _reload();
  }

  void _goToPage(int page) {
    if (page < 1 || (_totalPages > 0 && page > _totalPages)) return;
    _page = page;
    _reload();
  }

  Future<void> _crearUsuario() async {
    final auth = context.read<AuthController>();
    final result = await showDialog<({int empresaId, bool saved})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MegaadminUserFormDialog(
        empresas: auth.megaadminEmpresas,
        initialEmpresaId:
            auth.megaadminEmpresaId ??
            (auth.megaadminEmpresas.isNotEmpty
                ? int.tryParse(auth.megaadminEmpresas.first['id'].toString())
                : null),
      ),
    );
    if (!mounted || result == null || !result.saved) return;
    ToastService.showSuccess(context, 'Usuario creado correctamente.');
    if (auth.megaadminEmpresaId != null &&
        auth.megaadminEmpresaId != result.empresaId) {
      auth.selectMegaadminEmpresa(result.empresaId);
    } else {
      _reload();
    }
  }

  Future<void> _editarUsuario(Map<String, dynamic> user) async {
    final auth = context.read<AuthController>();
    final result = await showDialog<({int empresaId, bool saved})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MegaadminUserFormDialog(
        empresas: auth.megaadminEmpresas,
        existingUser: user,
      ),
    );
    if (!mounted || result == null || !result.saved) return;
    ToastService.showSuccess(context, 'Usuario actualizado.');
    _reload();
  }

  Future<void> _cambiarClave(Map<String, dynamic> user) async {
    final empId = int.tryParse((user['empresa_id'] ?? '').toString());
    final userId = int.tryParse((user['id'] ?? '').toString());
    if (empId == null || userId == null) return;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MegaadminChangePasswordDialog(
        empresaId: empId,
        userId: userId,
        userName: (user['nombre'] ?? '').toString(),
      ),
    );
    if (!mounted || ok != true) return;
    ToastService.showSuccess(context, 'Contraseña actualizada.');
  }

  Future<void> _eliminarUsuario(Map<String, dynamic> user) async {
    final empId = int.tryParse((user['empresa_id'] ?? '').toString());
    final userId = int.tryParse((user['id'] ?? '').toString());
    if (empId == null || userId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => MegaadminConfirmDialog(
        title: 'Eliminar usuario',
        subtitle: (user['empresa_nombre'] ?? '').toString(),
        message:
            '¿Eliminar a "${user['nombre']}" de ${user['empresa_nombre'] ?? 'la empresa'}? Esta acción no se puede deshacer.',
        icon: Icons.delete_outline_rounded,
        confirmLabel: 'Eliminar',
        danger: true,
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await readApiResponse(
        apiClient.delete(
          megaadminUri('empresas/$empId/usuarios/$userId'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted) return;
      ToastService.showSuccess(context, 'Usuario eliminado.');
      _reload();
    } catch (e) {
      if (mounted) ToastService.showError(context, megaadminError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = _totalPages <= 0 ? 1 : _totalPages;
    final countLabel = !_hasLoaded && _loading ? null : _number.format(_total);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MegaadminPageHeader(
          title: 'Usuarios',
          count: countLabel,
          subtitle: 'Roles y permisos del personal',
          actions: [
            MegaadminOutlinedButton(
              label: 'Actualizar',
              icon: Icons.refresh_rounded,
              onPressed: _loading ? null : _reload,
            ),
            MegaadminPrimaryButton(
              label: 'Crear usuario',
              icon: Icons.add_rounded,
              onPressed: _crearUsuario,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                MegaadminSearchInput(
                  controller: _searchCtrl,
                  hint: 'Buscar usuario por nombre...',
                  width: 260,
                  onChanged: _onSearchChanged,
                  onClear: () => _onSearchChanged(''),
                ),
                MegaadminFilterDropdown<String>(
                  prefix: 'Rol',
                  value: _rol,
                  items: const [
                    (value: '', label: 'Todos'),
                    (value: 'administrador', label: 'Administrador'),
                    (value: 'gerente', label: 'Gerente'),
                    (value: 'vendedor', label: 'Vendedor'),
                  ],
                  onChanged: _setRol,
                ),
                MegaadminFilterDropdown<String>(
                  prefix: 'Estado',
                  value: _activo,
                  items: const [
                    (value: '', label: 'Todos'),
                    (value: 'true', label: 'Activos'),
                    (value: 'false', label: 'Inactivos'),
                  ],
                  onChanged: _setActivo,
                ),
              ],
            ),
            MegaadminPaginationBar(
              summary: 'Mostrando ${_number.format(_total)} usuarios · Página $_currentPage de $pages',
              page: _currentPage,
              totalPages: pages,
              loading: _loading,
              onPrev: () => _goToPage(_currentPage - 1),
              onNext: () => _goToPage(_currentPage + 1),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(child: _buildBody(context)),
      ],
    );
  }

  Widget _buildUsersSkeleton(MegaadminPalette p) {
    return MegaadminTableShell(
      minWidth: 900,
      header: const Row(
        children: [
          Expanded(flex: 19, child: MegaadminTableHeaderText('USUARIO')),
          SizedBox(width: 12),
          Expanded(flex: 24, child: MegaadminTableHeaderText('EMPRESA')),
          SizedBox(width: 12),
          Expanded(flex: 13, child: MegaadminTableHeaderText('ROL')),
          SizedBox(width: 12),
          Expanded(flex: 20, child: MegaadminTableHeaderText('PERMISOS')),
          SizedBox(width: 12),
          Expanded(flex: 12, child: MegaadminTableHeaderText('ESTADO')),
          SizedBox(width: 12),
          SizedBox(
            width: 96,
            child: MegaadminTableHeaderText('ACCIONES', align: TextAlign.right),
          ),
        ],
      ),
      body: StaggeredSkeletonList(
        itemCount: 6,
        spacing: 0,
        separator: Divider(height: 1, color: p.border),
        itemBuilder: (_, index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                flex: 19,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: index.isEven ? 132 : 112, height: 13),
                    const SizedBox(height: 5),
                    const SkeletonBone(width: 64, height: 10),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 24,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 180, height: 13),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 13,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 82, height: 22, borderRadius: 6),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 20,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 140, height: 13),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 12,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 68, height: 22, borderRadius: 99),
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 96,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SkeletonBone(width: 78, height: 24, borderRadius: 6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final p = MegaadminPalette.of(context);
    if (!_hasLoaded && _loading) {
      return _buildUsersSkeleton(p);
    }
    if (_error != null && _rows.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.red, fontSize: 13),
            ),
            const SizedBox(height: 10),
            MegaadminOutlinedButton(label: 'Reintentar', onPressed: _reload),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Text(
            'No se pudo actualizar: $_error',
            style: TextStyle(color: p.red, fontSize: 12),
          ),
          const SizedBox(height: 6),
        ],
        Expanded(
          child: _loading
              ? _buildUsersSkeleton(p)
              : _rows.isEmpty
                  ? MegaadminPanelSurface(
                      child: Center(
                        child: Text(
                          'Sin usuarios para los filtros seleccionados.',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  : MegaadminTableShell(
                      minWidth: 900,
                      header: const Row(
                        children: [
                          Expanded(flex: 19, child: MegaadminTableHeaderText('USUARIO')),
                          SizedBox(width: 12),
                          Expanded(flex: 24, child: MegaadminTableHeaderText('EMPRESA')),
                          SizedBox(width: 12),
                          Expanded(flex: 13, child: MegaadminTableHeaderText('ROL')),
                          SizedBox(width: 12),
                          Expanded(flex: 20, child: MegaadminTableHeaderText('PERMISOS')),
                          SizedBox(width: 12),
                          Expanded(flex: 12, child: MegaadminTableHeaderText('ESTADO')),
                          SizedBox(width: 12),
                          SizedBox(
                            width: 96,
                            child: MegaadminTableHeaderText('ACCIONES', align: TextAlign.right),
                          ),
                        ],
                      ),
                      body: ListView.builder(
                        itemCount: _rows.length,
                        itemBuilder: (context, index) {
                          final u = _rows[index];
                          return _UsuarioMegaTableRow(
                            user: u,
                            showDivider: index < _rows.length - 1,
                            onEdit: () => _editarUsuario(u),
                            onChangePassword: () => _cambiarClave(u),
                            onDelete: u['protegido'] == true
                                ? null
                                : () => _eliminarUsuario(u),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class _UsuarioMegaTableRow extends StatelessWidget {
  const _UsuarioMegaTableRow({
    required this.user,
    required this.showDivider,
    required this.onEdit,
    required this.onChangePassword,
    this.onDelete,
  });

  final Map<String, dynamic> user;
  final bool showDivider;
  final VoidCallback onEdit;
  final VoidCallback onChangePassword;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final name = (user['nombre'] ?? '').toString();
    final rol = (user['rol'] ?? '').toString().toLowerCase();
    final activo = user['activo'] == true;
    final empresa = (user['empresa_nombre'] ?? '').toString();
    final protegido = user['protegido'] == true;
    final rawPermisos = user['permisos'];
    final permisos = rawPermisos is List
        ? rawPermisos.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final esAdminFull =
        rol == 'administrador' && (permisos.isEmpty || permisos.contains('*'));
    final permisosSummary = permisos.isEmpty
        ? 'Permisos por rol'
        : '${permisos.take(3).join(', ')}${permisos.length > 3 ? '...' : ''}';

    final rolColor = switch (rol) {
      'administrador' => p.textMuted,
      'vendedor' => p.sky,
      'gerente' => p.indigo,
      _ => p.textMuted,
    };

    return MegaadminHoverRow(
      showDivider: showDivider,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 19,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    if (protegido)
                      MegaadminPillBadge(
                        label: 'Protegido',
                        color: p.textMuted,
                        outlinedOnly: true,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'ID ${user['id'] ?? '—'}',
                  style: p.tabularStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  empresa.isEmpty ? '—' : empresa,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Empresa ${user['empresa_id'] ?? '—'} · ID ${user['id'] ?? '—'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.tabularStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 13,
            child: Align(
              alignment: Alignment.centerLeft,
              child: MegaadminPillBadge(
                label: _rolLabel(rol),
                color: rolColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 20,
            child: esAdminFull
                ? Text(
                    'Todos (*)',
                    style: p.monoStyle(fontSize: 11.5, color: p.textPrimary),
                  )
                : Tooltip(
                    message: permisos.isEmpty ? 'Permisos asignados por rol' : permisos.join('\n'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          permisos.isEmpty ? 'Por rol' : '${permisos.length} ${permisos.length == 1 ? 'permiso' : 'permisos'}',
                          style: p.tabularStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          permisosSummary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.monoStyle(fontSize: 10.5, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 12,
            child: Align(
              alignment: Alignment.centerLeft,
              child: MegaadminDotBadge(
                label: activo ? 'Activo' : 'Inactivo',
                color: activo ? p.emerald : p.red,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                MegaadminIconAction(
                  icon: Icons.tune_rounded,
                  tooltip: 'Editar módulos y cuenta',
                  onPressed: onEdit,
                ),
                MegaadminIconAction(
                  icon: Icons.lock_reset_rounded,
                  tooltip: 'Cambiar contraseña',
                  onPressed: onChangePassword,
                ),
                if (onDelete != null)
                  MegaadminIconAction(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Eliminar usuario',
                    color: p.red.withValues(alpha: 0.85),
                    onPressed: onDelete,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
