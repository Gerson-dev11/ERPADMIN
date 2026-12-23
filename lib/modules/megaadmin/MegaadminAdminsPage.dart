import 'dart:async';
import 'dart:convert';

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

class MegaadminAdminsPage extends StatefulWidget {
  const MegaadminAdminsPage({super.key, this.active = true});

  final bool active;

  @override
  State<MegaadminAdminsPage> createState() => _MegaadminAdminsPageState();
}

class _MegaadminAdminsPageState extends State<MegaadminAdminsPage> {
  final _number = NumberFormat.decimalPattern('en_US');
  final _dateFormat = DateFormat('dd/MM/yyyy');
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  String _activo = '';
  int _page = 1;
  static const int _limit = 25;
  int _requestId = 0;
  bool _loading = true;
  bool _hasLoaded = false;
  String? _error;
  List<Map<String, dynamic>> _rows = [];
  int _total = 0;
  int _totalPages = 0;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    unawaited(_fetch());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    final request = ++_requestId;
    try {
      final result = await megaadminGetList('admins', {
        'search': _searchCtrl.text.trim(),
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

  Future<void> _crearAdmin() async {
    final created = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _MegaadminFormDialog(),
    );
    if (!mounted || created == null) return;
    ToastService.showSuccess(context, 'Mega Admin creado correctamente.');
    _reload();
  }

  Future<void> _editarAdmin(Map<String, dynamic> admin) async {
    final auth = context.read<AuthController>();
    final isSelf =
        int.tryParse((admin['id'] ?? '').toString()) == auth.user?.id;
    final updated = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MegaadminFormDialog(existing: admin, isSelf: isSelf),
    );
    if (!mounted || updated == null) return;
    if (isSelf) {
      final newName = (updated['nombre'] ?? '').toString();
      if (newName.isNotEmpty) auth.updateCurrentUserName(newName);
    }
    ToastService.showSuccess(context, 'Mega Admin actualizado.');
    _reload();
  }

  Future<void> _cambiarCredenciales(Map<String, dynamic> admin) async {
    final auth = context.read<AuthController>();
    final adminId = int.tryParse((admin['id'] ?? '').toString());
    if (adminId == null) return;
    final isSelf = adminId == auth.user?.id;
    final updated = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MegaadminCredentialsDialog(
        adminId: adminId,
        currentName: (admin['nombre'] ?? '').toString(),
      ),
    );
    if (!mounted || updated == null) return;
    if (isSelf) {
      final newName = (updated['nombre'] ?? '').toString();
      if (newName.isNotEmpty) auth.updateCurrentUserName(newName);
    }
    ToastService.showSuccess(
      context,
      'Usuario y contraseña actualizados.',
    );
    _reload();
  }

  Future<void> _eliminarAdmin(Map<String, dynamic> admin) async {
    final adminId = int.tryParse((admin['id'] ?? '').toString());
    if (adminId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => MegaadminConfirmDialog(
        title: 'Eliminar Mega Admin',
        subtitle: (admin['nombre'] ?? '').toString(),
        message:
            '¿Eliminar la cuenta global "${admin['nombre']}"? Perderá acceso inmediato al panel administrativo.',
        icon: Icons.delete_outline_rounded,
        confirmLabel: 'Eliminar',
        danger: true,
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await readApiResponse(
        apiClient.delete(
          megaadminUri('admins/$adminId'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted) return;
      ToastService.showSuccess(context, 'Mega Admin eliminado.');
      _reload();
    } catch (e) {
      if (mounted) ToastService.showError(context, megaadminError(e));
    }
  }

  String _formatDate(dynamic raw) {
    final parsed = DateTime.tryParse(raw?.toString() ?? '');
    if (parsed == null) return '—';
    return _dateFormat.format(parsed.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final pages = _totalPages <= 0 ? 1 : _totalPages;
    final countLabel = !_hasLoaded && _loading ? null : _number.format(_total);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MegaadminPageHeader(
          title: 'Mega Admins',
          count: countLabel,
          subtitle: 'Cuentas globales con acceso al panel admin',
          actions: [
            MegaadminOutlinedButton(
              label: 'Actualizar',
              icon: Icons.refresh_rounded,
              onPressed: _loading ? null : _reload,
            ),
            MegaadminPrimaryButton(
              label: 'Crear Mega Admin',
              icon: Icons.add_rounded,
              onPressed: _crearAdmin,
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
                  hint: 'Buscar por usuario de acceso...',
                  width: 260,
                  onChanged: _onSearchChanged,
                  onClear: () => _onSearchChanged(''),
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
              summary:
                  'Mostrando ${_number.format(_total)} cuentas · Página $_currentPage de $pages',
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

  Widget _buildSkeleton(MegaadminPalette p) {
    return MegaadminTableShell(
      minWidth: 720,
      header: const Row(
        children: [
          Expanded(
            flex: 32,
            child: MegaadminTableHeaderText('USUARIO DE INICIO'),
          ),
          SizedBox(width: 12),
          Expanded(flex: 18, child: MegaadminTableHeaderText('ROL')),
          SizedBox(width: 12),
          Expanded(flex: 18, child: MegaadminTableHeaderText('CREADO')),
          SizedBox(width: 12),
          Expanded(flex: 16, child: MegaadminTableHeaderText('ESTADO')),
          SizedBox(width: 12),
          SizedBox(
            width: 108,
            child: MegaadminTableHeaderText('ACCIONES', align: TextAlign.right),
          ),
        ],
      ),
      body: StaggeredSkeletonList(
        itemCount: 4,
        spacing: 0,
        separator: Divider(height: 1, color: p.border),
        itemBuilder: (_, index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                flex: 32,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: index.isEven ? 148 : 118, height: 13),
                    const SizedBox(height: 5),
                    const SkeletonBone(width: 56, height: 10),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 18,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 84, height: 22, borderRadius: 6),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 18,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 88, height: 13),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 16,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 68, height: 22, borderRadius: 99),
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 108,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SkeletonBone(width: 82, height: 24, borderRadius: 6),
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
    final currentUserId = context.watch<AuthController>().user?.id;

    if (!_hasLoaded && _loading) {
      return _buildSkeleton(p);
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
              ? _buildSkeleton(p)
              : _rows.isEmpty
                  ? MegaadminPanelSurface(
                      child: Center(
                        child: Text(
                          'Sin cuentas Mega Admin para los filtros seleccionados.',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  : MegaadminTableShell(
                      minWidth: 720,
                      header: const Row(
                        children: [
                          Expanded(
                            flex: 32,
                            child: MegaadminTableHeaderText('USUARIO DE INICIO'),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            flex: 18,
                            child: MegaadminTableHeaderText('ROL'),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            flex: 18,
                            child: MegaadminTableHeaderText('CREADO'),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            flex: 16,
                            child: MegaadminTableHeaderText('ESTADO'),
                          ),
                          SizedBox(width: 12),
                          SizedBox(
                            width: 108,
                            child: MegaadminTableHeaderText(
                              'ACCIONES',
                              align: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                      body: ListView.builder(
                        itemCount: _rows.length,
                        itemBuilder: (context, index) {
                          final admin = _rows[index];
                          final id = int.tryParse((admin['id'] ?? '').toString());
                          final isSelf = id != null && id == currentUserId;
                          return _MegaadminRow(
                            admin: admin,
                            isSelf: isSelf,
                            createdLabel: _formatDate(admin['creado_en']),
                            showDivider: index < _rows.length - 1,
                            onEdit: () => _editarAdmin(admin),
                            onChangeCredentials: () =>
                                _cambiarCredenciales(admin),
                            onDelete:
                                isSelf ? null : () => _eliminarAdmin(admin),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class _MegaadminRow extends StatelessWidget {
  const _MegaadminRow({
    required this.admin,
    required this.isSelf,
    required this.createdLabel,
    required this.showDivider,
    required this.onEdit,
    required this.onChangeCredentials,
    this.onDelete,
  });

  final Map<String, dynamic> admin;
  final bool isSelf;
  final String createdLabel;
  final bool showDivider;
  final VoidCallback onEdit;
  final VoidCallback onChangeCredentials;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final name = (admin['nombre'] ?? '').toString();
    final activo = admin['activo'] == true;

    return MegaadminHoverRow(
      showDivider: showDivider,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 32,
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
                    if (isSelf)
                      MegaadminPillBadge(
                        label: 'Sesión actual',
                        color: p.sky,
                        outlinedOnly: true,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'ID ${admin['id'] ?? '—'}',
                  style: p.tabularStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 18,
            child: Align(
              alignment: Alignment.centerLeft,
              child: MegaadminPillBadge(label: 'Mega Admin', color: p.indigo),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 18,
            child: Text(
              createdLabel,
              style: p.tabularStyle(fontSize: 12, color: p.textPrimary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 16,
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
            width: 108,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                MegaadminIconAction(
                  icon: Icons.lock_reset_rounded,
                  tooltip: 'Cambiar usuario y contraseña',
                  onPressed: onChangeCredentials,
                ),
                MegaadminIconAction(
                  icon: Icons.tune_rounded,
                  tooltip: 'Editar cuenta',
                  onPressed: onEdit,
                ),
                if (onDelete != null)
                  MegaadminIconAction(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Eliminar Mega Admin',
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

class _MegaadminFormDialog extends StatefulWidget {
  const _MegaadminFormDialog({this.existing, this.isSelf = false});

  final Map<String, dynamic>? existing;
  final bool isSelf;

  @override
  State<_MegaadminFormDialog> createState() => _MegaadminFormDialogState();
}

class _MegaadminFormDialogState extends State<_MegaadminFormDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  final _clave = TextEditingController();
  final _confirmarClave = TextEditingController();
  late bool _activo;
  bool _showClave = false;
  bool _showConfirmar = false;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(
      text: (widget.existing?['nombre'] ?? '').toString(),
    );
    _activo = widget.existing?['activo'] != false;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _clave.dispose();
    _confirmarClave.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final cleanName = _nombre.text.trim();
      final payload = <String, dynamic>{'nombre': cleanName};
      if (_clave.text.isNotEmpty) {
        payload['clave'] = _clave.text;
      }
      if (_isEdit && !widget.isSelf) {
        payload['activo'] = _activo;
      }

      final response = _isEdit
          ? await readApiResponse(
              apiClient.patch(
                megaadminUri('admins/${widget.existing!['id']}'),
                headers: ApiConstants.defaultHeaders,
                body: jsonEncode(payload),
              ),
            )
          : await readApiResponse(
              apiClient.post(
                megaadminUri('admins'),
                headers: ApiConstants.defaultHeaders,
                body: jsonEncode(payload),
              ),
            );
      if (!mounted) return;
      final data = response is Map
          ? Map<String, dynamic>.from(response)
          : <String, dynamic>{'nombre': cleanName};
      Navigator.pop(context, data);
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

    return MegaadminModalShell(
      title: _isEdit ? 'Editar Mega Admin' : 'Nuevo Mega Admin',
      subtitle: _isEdit
          ? 'Actualiza el usuario de inicio de sesión o la contraseña'
          : 'Crea una cuenta global con acceso total al panel admin',
      icon: Icons.admin_panel_settings_outlined,
      maxWidth: 480,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nombre de inicio de sesión', style: labelStyle),
            const SizedBox(height: 5),
            TextFormField(
              controller: _nombre,
              enabled: !_saving,
              maxLength: 120,
              decoration: const InputDecoration(
                hintText: 'Ej. ADMIN.PRINCIPAL',
                counterText: '',
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.length < 2) return 'Mínimo 2 caracteres.';
                return null;
              },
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
            const SizedBox(height: 12),
            Text('Confirmar contraseña', style: labelStyle),
            const SizedBox(height: 5),
            TextFormField(
              controller: _confirmarClave,
              enabled: !_saving,
              obscureText: !_showConfirmar,
              maxLength: 128,
              decoration: InputDecoration(
                hintText: _isEdit
                    ? 'Repite solo si cambiaste la contraseña'
                    : 'Repite la contraseña',
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: _showConfirmar ? 'Ocultar' : 'Mostrar',
                  icon: Icon(
                    _showConfirmar
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: p.textMuted,
                  ),
                  onPressed: () =>
                      setState(() => _showConfirmar = !_showConfirmar),
                ),
              ),
              validator: (value) {
                final confirm = value ?? '';
                if (_clave.text.isEmpty && confirm.isEmpty && _isEdit) {
                  return null;
                }
                if (confirm != _clave.text) {
                  return 'Las contraseñas no coinciden.';
                }
                return null;
              },
            ),
            if (_isEdit && !widget.isSelf) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.baseBg,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: p.border),
                ),
                child: SwitchListTile.adaptive(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Cuenta activa',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  value: _activo,
                  onChanged:
                      _saving ? null : (v) => setState(() => _activo = v),
                ),
              ),
            ],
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
              : (_isEdit ? 'Guardar cambios' : 'Crear Mega Admin'),
          primary: true,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}

class _MegaadminCredentialsDialog extends StatefulWidget {
  const _MegaadminCredentialsDialog({
    required this.adminId,
    required this.currentName,
  });

  final int adminId;
  final String currentName;

  @override
  State<_MegaadminCredentialsDialog> createState() =>
      _MegaadminCredentialsDialogState();
}

class _MegaadminCredentialsDialogState
    extends State<_MegaadminCredentialsDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  final _clave = TextEditingController();
  final _confirmar = TextEditingController();
  bool _showClave = false;
  bool _showConfirmar = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _nombre.dispose();
    _clave.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final cleanName = _nombre.text.trim();
    final nameChanged = cleanName != widget.currentName.trim();
    final passChanged = _clave.text.isNotEmpty;
    if (!nameChanged && !passChanged) {
      setState(() => _error = 'Cambia el nombre de usuario o la contraseña.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final payload = <String, dynamic>{};
      if (nameChanged) payload['nombre'] = cleanName;
      if (passChanged) payload['clave'] = _clave.text;

      final response = await readApiResponse(
        apiClient.patch(
          megaadminUri('admins/${widget.adminId}'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode(payload),
        ),
      );
      if (!mounted) return;
      final data = response is Map
          ? Map<String, dynamic>.from(response)
          : <String, dynamic>{'nombre': cleanName};
      Navigator.pop(context, data);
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

    return MegaadminModalShell(
      title: 'Cambiar usuario y contraseña',
      subtitle: 'Credenciales de acceso al panel Mega Admin',
      badge: MegaadminModalTag(label: widget.currentName, color: p.textMuted),
      icon: Icons.lock_reset_rounded,
      maxWidth: 480,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nombre de inicio de sesión', style: labelStyle),
            const SizedBox(height: 5),
            TextFormField(
              controller: _nombre,
              enabled: !_saving,
              maxLength: 120,
              decoration: const InputDecoration(
                hintText: 'Nombre de usuario',
                counterText: '',
              ),
              validator: (v) =>
                  (v ?? '').trim().length < 2 ? 'Mínimo 2 caracteres.' : null,
            ),
            const SizedBox(height: 12),
            Text('Nueva contraseña', style: labelStyle),
            const SizedBox(height: 5),
            TextFormField(
              controller: _clave,
              enabled: !_saving,
              obscureText: !_showClave,
              maxLength: 128,
              decoration: InputDecoration(
                hintText: 'Deja vacío para mantener la actual',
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
              validator: (v) {
                final text = v ?? '';
                if (text.isNotEmpty && text.length < 8) {
                  return 'Mínimo 8 caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Text('Confirmar contraseña', style: labelStyle),
            const SizedBox(height: 5),
            TextFormField(
              controller: _confirmar,
              enabled: !_saving,
              obscureText: !_showConfirmar,
              maxLength: 128,
              decoration: InputDecoration(
                hintText: 'Repite la nueva contraseña',
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: _showConfirmar ? 'Ocultar' : 'Mostrar',
                  icon: Icon(
                    _showConfirmar
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: p.textMuted,
                  ),
                  onPressed: () =>
                      setState(() => _showConfirmar = !_showConfirmar),
                ),
              ),
              validator: (v) {
                if (_clave.text.isEmpty && (v ?? '').isEmpty) return null;
                if ((v ?? '') != _clave.text) {
                  return 'Las contraseñas no coinciden.';
                }
                return null;
              },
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
          label: _saving ? 'Guardando…' : 'Guardar cambios',
          primary: true,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}
