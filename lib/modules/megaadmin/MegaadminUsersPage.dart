import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_api.dart';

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
    final result = await showDialog<({int empresaId, bool created})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CrearUsuarioMegaDialog(
        empresas: auth.megaadminEmpresas,
        initialEmpresaId:
            auth.megaadminEmpresaId ??
            (auth.megaadminEmpresas.isNotEmpty
                ? int.tryParse(auth.megaadminEmpresas.first['id'].toString())
                : null),
      ),
    );
    if (!mounted || result == null || !result.created) return;
    ToastService.showSuccess(context, 'Usuario creado correctamente.');
    if (auth.megaadminEmpresaId != null &&
        auth.megaadminEmpresaId != result.empresaId) {
      auth.selectMegaadminEmpresa(result.empresaId);
    } else {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WorkSurface(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: WorkSearchField(
                  controller: _searchCtrl,
                  hint: 'Buscar usuario por nombre',
                  onChanged: _onSearchChanged,
                  onClear: () {
                    _searchCtrl.clear();
                    _onSearchChanged('');
                  },
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  value: _rol,
                  isExpanded: true,
                  isDense: true,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Todos')),
                    DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
                    DropdownMenuItem(value: 'gerente', child: Text('Gerente')),
                    DropdownMenuItem(value: 'vendedor', child: Text('Vendedor')),
                  ],
                  onChanged: (value) => _setRol(value ?? ''),
                ),
              ),
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<String>(
                  value: _activo,
                  isExpanded: true,
                  isDense: true,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Todos')),
                    DropdownMenuItem(value: 'true', child: Text('Activos')),
                    DropdownMenuItem(value: 'false', child: Text('Inactivos')),
                  ],
                  onChanged: (value) => _setActivo(value ?? ''),
                ),
              ),
              IconButton(
                tooltip: 'Actualizar usuarios megaadmin',
                onPressed: _loading ? null : _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
              FilledButton.icon(
                onPressed: _crearUsuario,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Crear usuario'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(child: _buildBody(context)),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (!_hasLoaded && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _rows.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.error),
            ),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: _reload, child: const Text('Reintentar')),
          ],
        ),
      );
    }

    final pages = _totalPages <= 0 ? 1 : _totalPages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Text(
            'No se pudo actualizar: $_error',
            style: TextStyle(color: colors.error, fontSize: 12.5),
          ),
          const SizedBox(height: 6),
        ],
        Wrap(
          spacing: 12,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${_number.format(_total)} usuarios · Página $_currentPage de $pages',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Página anterior',
                  onPressed: _loading || _currentPage <= 1
                      ? null
                      : () => _goToPage(_currentPage - 1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                IconButton(
                  tooltip: 'Página siguiente',
                  onPressed: _loading || _currentPage >= pages
                      ? null
                      : () => _goToPage(_currentPage + 1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _rows.isEmpty
              ? Center(
                  child: Text(
                    'Sin usuarios para los filtros seleccionados.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: _rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) =>
                      _UsuarioMegaRow(user: _rows[index]),
                ),
        ),
      ],
    );
  }
}

class _UsuarioMegaRow extends StatelessWidget {
  const _UsuarioMegaRow({required this.user});

  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = (user['nombre'] ?? '').toString();
    final rol = (user['rol'] ?? '').toString();
    final activo = user['activo'] == true;
    final empresa = (user['empresa_nombre'] ?? '').toString();
    final protegido = user['protegido'] == true;
    final rawPermisos = user['permisos'];
    final permisos = rawPermisos is List
        ? rawPermisos.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final permisosText = permisos.isEmpty
        ? 'Permisos por rol'
        : 'Permisos: ${permisos.take(4).join(', ')}${permisos.length > 4 ? '…' : ''}';

    return WorkSurface(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: colors.primaryContainer,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: TextStyle(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _Badge(
                      label: _rolLabel(rol),
                      color: rol == 'administrador'
                          ? colors.primary
                          : rol == 'gerente'
                          ? const Color(0xFF6366F1)
                          : const Color(0xFF0D9488),
                    ),
                    if (protegido)
                      const _Badge(
                        label: 'Protegido',
                        color: Color(0xFF6B7280),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (empresa.isNotEmpty) empresa,
                    'ID ${user['id']}',
                    if (user['empresa_id'] != null)
                      'Empresa ${user['empresa_id']}',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  permisosText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Badge(
            label: activo ? 'Activo' : 'Inactivo',
            color: activo ? const Color(0xFF087A55) : colors.error,
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CrearUsuarioMegaDialog extends StatefulWidget {
  const _CrearUsuarioMegaDialog({
    required this.empresas,
    required this.initialEmpresaId,
  });

  final List<Map<String, dynamic>> empresas;
  final int? initialEmpresaId;

  @override
  State<_CrearUsuarioMegaDialog> createState() =>
      _CrearUsuarioMegaDialogState();
}

class _CrearUsuarioMegaDialogState extends State<_CrearUsuarioMegaDialog> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _clave = TextEditingController();
  int? _empresaId;
  String _rol = 'vendedor';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ids = widget.empresas
        .map((e) => int.tryParse(e['id'].toString()))
        .whereType<int>()
        .toList();
    _empresaId = widget.initialEmpresaId != null && ids.contains(widget.initialEmpresaId)
        ? widget.initialEmpresaId
        : (ids.isNotEmpty ? ids.first : null);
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
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await readApiResponse(
        apiClient.post(
          megaadminUri('empresas/$_empresaId/usuarios'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'nombre': _nombre.text.trim(),
            'rol': _rol,
            'clave': _clave.text,
          }),
        ),
      );
      if (mounted) Navigator.pop(context, (empresaId: _empresaId!, created: true));
    } catch (error) {
      if (mounted) setState(() => _error = megaadminError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return WorkDialog(
      title: 'Crear usuario',
      subtitle: 'Agrega una cuenta dentro de la empresa seleccionada',
      icon: Icons.person_add_alt_1_rounded,
      width: 480,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<int>(
              value: _empresaId,
              decoration: const InputDecoration(labelText: 'Empresa'),
              items: [
                for (final empresa in widget.empresas)
                  DropdownMenuItem<int>(
                    value: int.tryParse(empresa['id'].toString()),
                    child: Text(empresa['nombre'].toString()),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _empresaId = value),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _nombre,
              enabled: !_saving,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Usuario',
                counterText: '',
              ),
              validator: (value) =>
                  (value ?? '').trim().length < 2 ? 'Mínimo 2 caracteres.' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _clave,
              enabled: !_saving,
              obscureText: true,
              maxLength: 128,
              decoration: const InputDecoration(
                labelText: 'Contraseña',
                hintText: 'Mínimo 8 caracteres',
                counterText: '',
              ),
              validator: (value) =>
                  (value ?? '').length < 8 ? 'Mínimo 8 caracteres.' : null,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _rol,
              decoration: const InputDecoration(labelText: 'Rol'),
              items: const [
                DropdownMenuItem(value: 'vendedor', child: Text('Vendedor')),
                DropdownMenuItem(value: 'gerente', child: Text('Gerente')),
                DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _rol = value ?? 'vendedor'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: colors.error)),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Creando…' : 'Crear cuenta'),
        ),
      ],
    );
  }
}
