import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/core/widgets/sandri_segmented_control.dart';
import 'package:frenzos/modules/auth/AuthController.dart';

Uri _admin(String path) => Uri.parse('${ApiConstants.baseUrl}/admin/$path');

String _errorMessage(Object? error) => error is ApiException
    ? error.message
    : 'No pudimos completar la solicitud. Intenta nuevamente.';

// =============================================================================
// 1. GESTIÓN DE USUARIOS — LAYOUT DE ESCRITORIO (SIDEBAR DE RESUMEN + TABLA DENSA)
// =============================================================================

enum _ModuleAccess {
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
    perms: ['clientes.leer', 'clientes.eliminar'],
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
  );

  const _ModuleAccess({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.perms,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final List<String> perms;

  static Set<_ModuleAccess> defaultsForRole(AccountRole role) {
    return switch (role) {
      AccountRole.megaadmin => _ModuleAccess.values.toSet(),
      AccountRole.administrador => _ModuleAccess.values.toSet(),
      AccountRole.gerente => {
        _ModuleAccess.history,
        _ModuleAccess.inventory,
        _ModuleAccess.stats,
      },
      AccountRole.vendedor => {
        _ModuleAccess.sales,
        _ModuleAccess.clients,
      },
    };
  }

  static Set<_ModuleAccess> fromUser(BusinessUser user) {
    if (user.permisos.contains('*')) return _ModuleAccess.values.toSet();
    if (user.permisos.isEmpty) return defaultsForRole(user.role);
    return _ModuleAccess.values
        .where((m) => m.perms.any(user.permisos.contains))
        .toSet();
  }

  static List<String> toPermisos(
    AccountRole role,
    Set<_ModuleAccess> modules,
  ) {
    if (role == AccountRole.administrador &&
        modules.length == _ModuleAccess.values.length) {
      return const ['*'];
    }
    return [for (final m in modules) ...m.perms];
  }
}

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  late Future<List<BusinessUser>> _users = _fetch();
  final _searchCtrl = TextEditingController();
  int? _changing;
  String _filter = 'TODOS'; // TODOS | ACTIVOS | INACTIVOS

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<List<BusinessUser>> _fetch() async {
    final data =
        await readApiResponse(
              apiClient.get(
                _admin('users'),
                headers: ApiConstants.defaultHeaders,
              ),
            )
            as List;
    return data.map((item) => BusinessUser.fromJson(item as Map)).toList();
  }

  void _reload() {
    final pending = _fetch();
    setState(() {
      _users = pending;
    });
  }

  Future<void> _create() async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _CreateUserDialog(),
    );
    if (!mounted || created != true) return;
    _reload();
    ToastService.showSuccess(context, 'Cuenta creada correctamente.');
  }

  Future<void> _editPermissions(
    BusinessUser user, {
    required bool isLastAdmin,
  }) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _EditUserPermissionsDialog(user: user, isLastAdmin: isLastAdmin),
    );
    if (!mounted || updated != true) return;
    _reload();
    ToastService.showSuccess(
      context,
      'Permisos de ${user.name} actualizados.',
    );
  }

  Future<void> _changePassword(BusinessUser user) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChangeUserPasswordDialog(user: user),
    );
    if (!mounted || updated != true) return;
    ToastService.showSuccess(
      context,
      'Contraseña de ${user.name} actualizada.',
    );
  }

  Future<void> _toggle(
    BusinessUser user, {
    required bool isLastAdmin,
  }) async {
    final active = !user.active;
    if (!active && isLastAdmin) {
      ToastService.showError(
        context,
        'Debe quedar al menos un administrador activo en la aplicación.',
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _UserAccessConfirmDialog(user: user, activate: active),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _changing = user.id);
    try {
      await readApiResponse(
        apiClient.patch(
          _admin('users/${user.id}'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'activo': active}),
        ),
      );
      if (!mounted) return;
      if (!active && context.read<AuthController>().user?.id == user.id) {
        await context.read<AuthController>().signOut();
        return;
      }
      _reload();
      ToastService.showSuccess(
        context,
        active ? 'Cuenta reactivada.' : 'Cuenta desactivada.',
      );
    } catch (error) {
      if (mounted) {
        ToastService.showError(context, _errorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _changing = null);
    }
  }

  Future<void> _deleteUser(
    BusinessUser user, {
    required bool isLastAdmin,
  }) async {
    if (isLastAdmin) {
      ToastService.showError(
        context,
        'Debe quedar al menos un administrador en la aplicación.',
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteUserConfirmDialog(user: user),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _changing = user.id);
    try {
      await readApiResponse(
        apiClient.delete(
          _admin('users/${user.id}'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted) return;
      _reload();
      ToastService.showSuccess(
        context,
        'Cuenta de ${user.name} eliminada.',
      );
    } catch (error) {
      if (mounted) {
        ToastService.showError(context, _errorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _changing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currentUser = context.watch<AuthController>().user;
    final currentId = currentUser?.id;
    final isAdmin = currentUser?.role == AccountRole.administrador;

    return FutureBuilder<List<BusinessUser>>(
      future: _users,
      builder: (context, snapshot) {
        final users = snapshot.data ?? [];
        final activeCount = users.where((user) => user.active).length;
        final inactiveCount = users.length - activeCount;
        final query = _searchCtrl.text.trim().toLowerCase();
        final visible = users.where((user) {
          final matchesStatus = switch (_filter) {
            'ACTIVOS' => user.active,
            'INACTIVOS' => !user.active,
            _ => true,
          };
          return matchesStatus &&
              (user.name.toLowerCase().contains(query) ||
                  user.role.label.toLowerCase().contains(query));
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Administración de cuentas y roles de acceso',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _create,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.person_add_outlined, size: 18),
                  label: const Text('Crear usuario'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: WorkSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Wrap(
                        spacing: 24,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _UserSummaryStat(
                            icon: Icons.groups_outlined,
                            color: colors.primary,
                            count: users.length,
                            label: 'Usuarios',
                          ),
                          _UserSummaryStat(
                            icon: Icons.check_circle_outline_rounded,
                            color: const Color(0xFF087A55),
                            count: activeCount,
                            label: 'Activos',
                          ),
                          _UserSummaryStat(
                            icon: Icons.block_rounded,
                            color: inactiveCount > 0
                                ? colors.error
                                : colors.onSurfaceVariant,
                            count: inactiveCount,
                            label: 'Inactivos',
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: colors.outlineVariant.withValues(alpha: 0.6),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: WorkSearchField(
                                  controller: _searchCtrl,
                                  hint: 'Buscar por nombre o rol...',
                                  onChanged: (_) => setState(() {}),
                                  onClear: () => setState(_searchCtrl.clear),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Tooltip(
                                message: 'Recargar lista',
                                child: SizedBox(
                                  width: 38,
                                  height: 38,
                                  child: OutlinedButton(
                                    onPressed: _reload,
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      side: BorderSide(
                                        color: colors.outlineVariant.withValues(
                                          alpha: 0.75,
                                        ),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.refresh_rounded,
                                      size: 18,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 320,
                              child: SandriSegmentedControl<String>(
                                filledSelection: false,
                                options: const [
                                  SandriSegmentOption(
                                    value: 'TODOS',
                                    label: 'Todos',
                                  ),
                                  SandriSegmentOption(
                                    value: 'ACTIVOS',
                                    label: 'Activos',
                                  ),
                                  SandriSegmentOption(
                                    value: 'INACTIVOS',
                                    label: 'Inactivos',
                                  ),
                                ],
                                selected: _filter,
                                onChanged: (v) => setState(() => _filter = v),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          if (snapshot.connectionState !=
                              ConnectionState.done) {
                            final compact =
                                constraints.maxWidth < SandriLayout.table;
                            return StaggeredSkeletonList(
                              itemCount: 6,
                              spacing: 0,
                              separator: Divider(
                                height: 1,
                                color: colors.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                              header: compact
                                  ? null
                                  : Container(
                                      color: colors.surfaceContainerLow,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 11,
                                      ),
                                      child: const Row(
                                        children: [
                                          Expanded(
                                            flex: 4,
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: SkeletonBone(
                                                width: 64,
                                                height: 10,
                                                borderRadius: 4,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: SkeletonBone(
                                                width: 84,
                                                height: 10,
                                                borderRadius: 4,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: SkeletonBone(
                                                width: 56,
                                                height: 10,
                                                borderRadius: 4,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 184,
                                            child: Align(
                                              alignment: Alignment.centerRight,
                                              child: SkeletonBone(
                                                width: 110,
                                                height: 10,
                                                borderRadius: 4,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                              itemBuilder: (_, index) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 13,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 4,
                                      child: Row(
                                        children: [
                                          const SkeletonBone(
                                            width: 34,
                                            height: 34,
                                            borderRadius: 17,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                SkeletonBone(
                                                  width: index.isEven
                                                      ? 150
                                                      : 125,
                                                  height: 13,
                                                  borderRadius: 4,
                                                ),
                                                const SizedBox(height: 5),
                                                const SkeletonBone(
                                                  width: 96,
                                                  height: 10,
                                                  borderRadius: 4,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!compact) ...[
                                      const Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: SkeletonBone(
                                            width: 82,
                                            height: 22,
                                            borderRadius: 999,
                                          ),
                                        ),
                                      ),
                                      const Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: SkeletonBone(
                                            width: 66,
                                            height: 22,
                                            borderRadius: 999,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(
                                        width: 184,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            SkeletonBone(
                                              width: 68,
                                              height: 26,
                                              borderRadius: 8,
                                            ),
                                            SizedBox(width: 6),
                                            SkeletonBone(
                                              width: 28,
                                              height: 28,
                                              borderRadius: 8,
                                            ),
                                            SizedBox(width: 6),
                                            SkeletonBone(
                                              width: 28,
                                              height: 28,
                                              borderRadius: 8,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ] else
                                      const SkeletonBone(
                                        width: 74,
                                        height: 24,
                                        borderRadius: 999,
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }
                          if (snapshot.hasError) {
                            return _LoadError(
                              error: snapshot.error,
                              retry: _reload,
                            );
                          }
                          if (visible.isEmpty) {
                            return Center(
                              child: Text(
                                'Sin usuarios que coincidan con el filtro.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            );
                          }
                          final compact =
                              constraints.maxWidth < SandriLayout.table;
                          final headerStyle = theme.textTheme.labelSmall
                              ?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                fontSize: 10.5,
                              );
                          return Column(
                            children: [
                              if (!compact)
                                Container(
                                  color: colors.surfaceContainerLow,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: Text(
                                          'USUARIO',
                                          style: headerStyle,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'ROL ASIGNADO',
                                          style: headerStyle,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'ESTADO',
                                          style: headerStyle,
                                        ),
                                      ),
                                      SizedBox(
                                        width: 184,
                                        child: Text(
                                          'PERMISOS / ACCESO',
                                          textAlign: TextAlign.end,
                                          style: headerStyle,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Expanded(
                                child: ListView.separated(
                                  itemCount: visible.length,
                                  separatorBuilder: (_, _) => Divider(
                                    height: 1,
                                    color: colors.outlineVariant.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                  itemBuilder: (context, index) {
                                    final adminCount = users
                                        .where(
                                          (u) =>
                                              u.role ==
                                              AccountRole.administrador,
                                        )
                                        .length;
                                    final activeAdminCount = users
                                        .where(
                                          (u) =>
                                              u.role ==
                                                  AccountRole.administrador &&
                                              u.active,
                                        )
                                        .length;
                                    final user = visible[index];
                                    final current = user.id == currentId;
                                    final isLastAdmin =
                                        user.role ==
                                            AccountRole.administrador &&
                                        (adminCount <= 1 ||
                                            (user.active &&
                                                activeAdminCount <= 1));
                                    if (!compact) {
                                      return _DesktopUserRow(
                                        user: user,
                                        isCurrent: current,
                                        isLastAdmin: isLastAdmin,
                                        isChanging: _changing == user.id,
                                        isBusy: _changing != null,
                                        onEditPermissions: () =>
                                            _editPermissions(
                                              user,
                                              isLastAdmin: isLastAdmin,
                                            ),
                                        onChangePassword: isAdmin
                                            ? () => _changePassword(user)
                                            : null,
                                        onToggle: () => _toggle(
                                          user,
                                          isLastAdmin: isLastAdmin,
                                        ),
                                        onDelete: () => _deleteUser(
                                          user,
                                          isLastAdmin: isLastAdmin,
                                        ),
                                      );
                                    }
                                    return ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 4,
                                          ),
                                      title: Text(
                                        user.name,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      subtitle: Text(
                                        '${user.role.label}${current ? ' · Sesión actual' : ''}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (isAdmin)
                                            IconButton(
                                              tooltip: 'Cambiar contraseña',
                                              onPressed: _changing != null
                                                  ? null
                                                  : () => _changePassword(user),
                                              icon: const Icon(
                                                Icons.key_rounded,
                                                size: 18,
                                              ),
                                            ),
                                          IconButton(
                                            tooltip: 'Editar permisos',
                                            onPressed:
                                                current || _changing != null
                                                ? null
                                                : () => _editPermissions(
                                                    user,
                                                    isLastAdmin: isLastAdmin,
                                                  ),
                                            icon: const Icon(
                                              Icons.tune_rounded,
                                              size: 18,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: current
                                                ? 'Sesión actual protegida'
                                                : isLastAdmin
                                                ? 'Debe quedar al menos 1 administrador'
                                                : 'Eliminar cuenta',
                                            onPressed:
                                                current ||
                                                    isLastAdmin ||
                                                    _changing != null
                                                ? null
                                                : () => _deleteUser(
                                                    user,
                                                    isLastAdmin: isLastAdmin,
                                                  ),
                                            icon: Icon(
                                              Icons.delete_outline_rounded,
                                              size: 18,
                                              color:
                                                  current ||
                                                      isLastAdmin ||
                                                      _changing != null
                                                  ? null
                                                  : colors.error,
                                            ),
                                          ),
                                          _SandriAccessSwitch(
                                            value: user.active,
                                            enabled:
                                                !current &&
                                                !(user.active && isLastAdmin) &&
                                                _changing == null,
                                            onChanged: () => _toggle(
                                              user,
                                              isLastAdmin: isLastAdmin,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: colors.outlineVariant.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Mostrando ${visible.length} de ${users.length} ${users.length == 1 ? 'usuario' : 'usuarios'}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _UserSummaryStat extends StatelessWidget {
  const _UserSummaryStat({
    required this.icon,
    required this.color,
    required this.count,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 6),
        Text(
          '$count',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _DesktopUserRow extends StatefulWidget {
  const _DesktopUserRow({
    required this.user,
    required this.isCurrent,
    required this.isLastAdmin,
    required this.isChanging,
    required this.isBusy,
    required this.onEditPermissions,
    this.onChangePassword,
    required this.onToggle,
    required this.onDelete,
  });

  final BusinessUser user;
  final bool isCurrent;
  final bool isLastAdmin;
  final bool isChanging;
  final bool isBusy;
  final VoidCallback onEditPermissions;
  final VoidCallback? onChangePassword;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  State<_DesktopUserRow> createState() => _DesktopUserRowState();
}

class _DesktopUserRowState extends State<_DesktopUserRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final user = widget.user;

    final roleColor = user.isAdmin
        ? colorScheme.primary
        : (user.role == AccountRole.gerente
              ? const Color(0xFF6366F1)
              : const Color(0xFF087A55));

    final statusColor = user.active
        ? (isDark ? const Color(0xFF34D399) : const Color(0xFF087A55))
        : colorScheme.error;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        color: _hovered
            ? colorScheme.surfaceContainerLow.withValues(alpha: 0.7)
            : Colors.transparent,
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: roleColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: roleColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: user.active
                                ? colorScheme.onSurface
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (widget.isCurrent)
                          Text(
                            'Sesión actual',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: AppStatusBadge(
                  label: user.role.label,
                  color: roleColor,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    user.active ? 'Activo' : 'Inactivo',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 216,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (widget.onChangePassword != null)
                    Tooltip(
                      message: 'Cambiar contraseña de ${user.name}',
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.isBusy ? null : widget.onChangePassword,
                        icon: const Icon(Icons.key_rounded, size: 18),
                      ),
                    ),
                  Tooltip(
                    message: widget.isCurrent
                        ? 'Sesión actual protegida'
                        : 'Editar módulos y permisos de ${user.name}',
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: widget.isBusy || widget.isCurrent
                          ? null
                          : widget.onEditPermissions,
                      icon: const Icon(Icons.tune_rounded, size: 18),
                    ),
                  ),
                  Tooltip(
                    message: widget.isCurrent
                        ? 'Sesión actual protegida'
                        : widget.isLastAdmin
                        ? 'Debe quedar al menos 1 administrador'
                        : 'Eliminar cuenta de ${user.name}',
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed:
                          widget.isBusy ||
                              widget.isCurrent ||
                              widget.isLastAdmin
                          ? null
                          : widget.onDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color:
                            widget.isBusy ||
                                widget.isCurrent ||
                                widget.isLastAdmin
                            ? null
                            : colorScheme.error,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  widget.isChanging
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Tooltip(
                          message: widget.isCurrent
                              ? 'Sesión actual protegida'
                              : (user.active && widget.isLastAdmin)
                              ? 'Debe quedar al menos 1 administrador activo'
                              : 'Activar o desactivar cuenta de ${user.name}',
                          child: _SandriAccessSwitch(
                            value: user.active,
                            enabled:
                                !widget.isBusy &&
                                !widget.isCurrent &&
                                !(user.active && widget.isLastAdmin),
                            onChanged: widget.onToggle,
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SandriAccessSwitch extends StatefulWidget {
  const _SandriAccessSwitch({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  State<_SandriAccessSwitch> createState() => _SandriAccessSwitchState();
}

class _SandriAccessSwitchState extends State<_SandriAccessSwitch> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final trackColor = !widget.enabled
        ? colors.outlineVariant.withValues(alpha: 0.45)
        : (widget.value
              ? colors.primary
              : (_hovered
                    ? colors.outline
                    : colors.outlineVariant));

    return FocusableActionDetector(
      enabled: widget.enabled,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      mouseCursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.enabled ? widget.onChanged : null,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          width: 42,
          height: 24,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(999),
            border: _focused
                ? Border.all(color: colors.primary, width: 2)
                : null,
          ),
          child: AnimatedAlign(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            alignment: widget.value
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UserAccessConfirmDialog extends StatelessWidget {
  const _UserAccessConfirmDialog({
    required this.user,
    required this.activate,
  });

  final BusinessUser user;
  final bool activate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = activate ? const Color(0xFF087A55) : colors.error;

    return WorkDialog(
      width: 420,
      title: activate ? 'Reactivar cuenta' : 'Desactivar cuenta',
      subtitle: 'Control de acceso al sistema',
      icon: activate ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        user.role.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AppStatusBadge(
                  label: activate ? 'Reactivación' : 'Desactivación',
                  color: accent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            activate
                ? '${user.name} podrá volver a iniciar sesión inmediatamente.'
                : '${user.name} perderá el acceso y sus sesiones activas se cerrarán.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(activate ? 'Reactivar' : 'Desactivar'),
        ),
      ],
    );
  }
}

class _DeleteUserConfirmDialog extends StatelessWidget {
  const _DeleteUserConfirmDialog({required this.user});

  final BusinessUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return WorkDialog(
      width: 420,
      title: 'Eliminar cuenta',
      subtitle: 'Acción permanente e irreversible',
      icon: Icons.delete_outline_rounded,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.errorContainer.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        user.role.label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AppStatusBadge(label: 'Eliminar', color: colors.error),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Se eliminará permanentemente la cuenta de ${user.name}. Esta acción no se puede deshacer.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Eliminar usuario'),
        ),
      ],
    );
  }
}

class _CreateUserDialog extends StatefulWidget {
  const _CreateUserDialog();

  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _password = TextEditingController();
  AccountRole _role = AccountRole.vendedor;
  late Set<_ModuleAccess> _modules = _ModuleAccess.defaultsForRole(
    AccountRole.vendedor,
  );
  bool _visible = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_modules.isEmpty) {
      setState(() => _error = 'Selecciona al menos un módulo de acceso.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await readApiResponse(
        apiClient.post(
          _admin('users'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'nombre': _name.text.trim(),
            'rol': _role.name,
            'clave': _password.text,
            'permisos': _ModuleAccess.toPermisos(_role, _modules),
          }),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return WorkDialog(
      title: 'Nueva cuenta de acceso',
      subtitle: 'Configura el usuario, rol y contraseña segura',
      icon: Icons.person_add_outlined,
      width: 500,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nombre de usuario',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _name,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              maxLength: 80,
              decoration: const InputDecoration(
                hintText: 'Ej. CARLOS MENDOZA',
                counterText: '',
              ),
              validator: (value) => (value ?? '').trim().length < 2
                  ? 'Mínimo 2 caracteres.'
                  : null,
            ),
            const SizedBox(height: 14),
            Text(
              'Rol asignado',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final (i, role) in AccountRole.values
                    .where((r) => r != AccountRole.megaadmin)
                    .indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _RoleChoiceChip(
                      role: role,
                      selected: _role == role,
                      enabled: !_saving,
                      onTap: () => setState(() {
                        _role = role;
                        _modules = _ModuleAccess.defaultsForRole(_role);
                      }),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            _ModuleAccessSelector(
              role: _role,
              selected: _modules,
              enabled: !_saving,
              onToggle: (module) => setState(() {
                if (_modules.contains(module)) {
                  _modules = {..._modules}..remove(module);
                } else {
                  _modules = {..._modules, module};
                }
              }),
            ),
            const SizedBox(height: 14),
            Text(
              'Contraseña',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _password,
              builder: (context, val, _) {
                final len = val.text.length;
                final ok = len >= 12;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _password,
                      enabled: !_saving,
                      obscureText: !_visible,
                      autocorrect: false,
                      enableSuggestions: false,
                      maxLength: 128,
                      decoration: InputDecoration(
                        hintText: 'Mínimo 12 caracteres',
                        counterText: '',
                        suffixIcon: IconButton(
                          tooltip: _visible
                              ? 'Ocultar contraseña'
                              : 'Mostrar contraseña',
                          onPressed: _saving
                              ? null
                              : () => setState(() => _visible = !_visible),
                          icon: Icon(
                            _visible
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => (value ?? '').length < 12
                          ? 'Mínimo 12 caracteres.'
                          : null,
                      onFieldSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          ok
                              ? Icons.check_circle_rounded
                              : Icons.info_outline_rounded,
                          size: 14,
                          color: ok
                              ? const Color(0xFF087A55)
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$len / 12 caracteres mínimos',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: ok
                                ? const Color(0xFF087A55)
                                : colors.onSurfaceVariant,
                            fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            if (_error case final error?) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(error, style: TextStyle(color: colors.error)),
              ),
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

class _EditUserPermissionsDialog extends StatefulWidget {
  const _EditUserPermissionsDialog({
    required this.user,
    this.isLastAdmin = false,
  });

  final BusinessUser user;
  final bool isLastAdmin;

  @override
  State<_EditUserPermissionsDialog> createState() =>
      _EditUserPermissionsDialogState();
}

class _EditUserPermissionsDialogState
    extends State<_EditUserPermissionsDialog> {
  late AccountRole _role = widget.user.role;
  late Set<_ModuleAccess> _modules = _ModuleAccess.fromUser(widget.user);
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving) return;
    if (_modules.isEmpty) {
      setState(() => _error = 'Selecciona al menos un módulo de acceso.');
      return;
    }
    if (widget.isLastAdmin && _role != AccountRole.administrador) {
      setState(
        () => _error = 'Debe quedar al menos un administrador en la aplicación.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await readApiResponse(
        apiClient.patch(
          _admin('users/${widget.user.id}'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'rol': _role.name,
            'permisos': _ModuleAccess.toPermisos(_role, _modules),
          }),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return WorkDialog(
      title: 'Permisos de ${widget.user.name}',
      subtitle: 'Asigna el rol y los módulos con acceso completo a sus acciones',
      icon: Icons.tune_rounded,
      width: 500,
      busy: _saving,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Rol asignado',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (i, role) in AccountRole.values
                  .where((r) => r != AccountRole.megaadmin)
                  .indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _RoleChoiceChip(
                    role: role,
                    selected: _role == role,
                    enabled:
                        !_saving &&
                        !(widget.isLastAdmin &&
                            role != AccountRole.administrador),
                    onTap: () => setState(() {
                      _role = role;
                    }),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          _ModuleAccessSelector(
            role: _role,
            selected: _modules,
            enabled: !_saving,
            onToggle: (module) => setState(() {
              if (_modules.contains(module)) {
                _modules = {..._modules}..remove(module);
              } else {
                _modules = {..._modules, module};
              }
            }),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              child: Text(error, style: TextStyle(color: colors.error)),
            ),
          ],
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Guardando…' : 'Guardar permisos'),
        ),
      ],
    );
  }
}

class _ChangeUserPasswordDialog extends StatefulWidget {
  const _ChangeUserPasswordDialog({required this.user});

  final BusinessUser user;

  @override
  State<_ChangeUserPasswordDialog> createState() =>
      _ChangeUserPasswordDialogState();
}

class _ChangeUserPasswordDialogState extends State<_ChangeUserPasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _visible = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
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
          _admin('users/${widget.user.id}'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'clave': _password.text}),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return WorkDialog(
      title: 'Cambiar contraseña',
      subtitle: 'Asigna una nueva contraseña para ${widget.user.name}',
      icon: Icons.key_rounded,
      width: 440,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Nueva contraseña',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _password,
              builder: (context, val, _) {
                final len = val.text.length;
                final ok = len >= 8;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _password,
                      enabled: !_saving,
                      obscureText: !_visible,
                      autocorrect: false,
                      enableSuggestions: false,
                      maxLength: 128,
                      decoration: InputDecoration(
                        hintText: 'Mínimo 8 caracteres',
                        counterText: '',
                        suffixIcon: IconButton(
                          tooltip: _visible
                              ? 'Ocultar contraseña'
                              : 'Mostrar contraseña',
                          onPressed: _saving
                              ? null
                              : () => setState(() => _visible = !_visible),
                          icon: Icon(
                            _visible
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (value) => (value ?? '').length < 8
                          ? 'Mínimo 8 caracteres.'
                          : null,
                      onFieldSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          ok
                              ? Icons.check_circle_rounded
                              : Icons.info_outline_rounded,
                          size: 14,
                          color: ok
                              ? const Color(0xFF087A55)
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$len / 8 caracteres mínimos',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: ok
                                ? const Color(0xFF087A55)
                                : colors.onSurfaceVariant,
                            fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            if (_error case final error?) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(error, style: TextStyle(color: colors.error)),
              ),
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
          child: Text(_saving ? 'Guardando…' : 'Actualizar contraseña'),
        ),
      ],
    );
  }
}

class _ModuleAccessSelector extends StatelessWidget {
  const _ModuleAccessSelector({
    required this.role,
    required this.selected,
    required this.enabled,
    required this.onToggle,
  });

  final AccountRole role;
  final Set<_ModuleAccess> selected;
  final bool enabled;
  final ValueChanged<_ModuleAccess> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final allAdmin =
        role == AccountRole.administrador &&
        selected.length == _ModuleAccess.values.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Módulos y acciones permitidas',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              allAdmin
                  ? 'Acceso total (*)'
                  : '${selected.length} de ${_ModuleAccess.values.length} activos',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final module in _ModuleAccess.values) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: InkWell(
              onTap: !enabled ? null : () => onToggle(module),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected.contains(module)
                      ? colors.primary.withValues(alpha: 0.08)
                      : colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected.contains(module)
                        ? colors.primary.withValues(alpha: 0.5)
                        : colors.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      module.icon,
                      size: 18,
                      color: selected.contains(module)
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            module.label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.onSurface,
                            ),
                          ),
                          Text(
                            module.subtitle,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected.contains(module)
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: selected.contains(module)
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RoleChoiceChip extends StatelessWidget {
  const _RoleChoiceChip({
    required this.role,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final AccountRole role;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = switch (role) {
      AccountRole.megaadmin => colors.tertiary,
      AccountRole.administrador => colors.primary,
      AccountRole.gerente => const Color(0xFF6366F1),
      AccountRole.vendedor => const Color(0xFF087A55),
    };

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.1) : colors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? accent
                : colors.outlineVariant.withValues(alpha: 0.75),
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Text(
          role.label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected ? accent : colors.onSurface,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 2. ESTADÍSTICAS MENSUALES — DASHBOARD ANALÍTICO DESKTOP (4 KPIs + SPLIT TABLE/CHART)
// =============================================================================

class AdminStatsPage extends StatefulWidget {
  const AdminStatsPage({super.key});

  @override
  State<AdminStatsPage> createState() => _AdminStatsPageState();
}

class _AdminStatsPageState extends State<AdminStatsPage> {
  final _today = DateTime.now().toUtc().subtract(const Duration(hours: 6));
  final _currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
  final _number = NumberFormat.decimalPattern('en_US');
  late DateTime _month = DateTime(_today.year, _today.month);
  late Future<List> _data = _fetch();

  Future<List> _fetch() async {
    final uri = _admin(
      'stats',
    ).replace(queryParameters: {'mes': DateFormat('yyyy-MM').format(_month)});
    final result =
        await readApiResponse(
              apiClient.get(uri, headers: ApiConstants.defaultHeaders),
            )
            as List;
    return result.cast();
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _data = _fetch();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canMoveForward = _month.isBefore(DateTime(_today.year, _today.month));
    const descriptions = {
      '01': 'Consumidor final',
      '03': 'Crédito fiscal',
      '05': 'Nota de crédito',
      '18': 'Retorno',
    };

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final monthText = DateFormat.yMMMM(
      Localizations.localeOf(context).languageCode,
    ).format(_month);
    final formattedMonth = monthText.isNotEmpty
        ? '${monthText[0].toUpperCase()}${monthText.substring(1)}'
        : monthText;

    Color colorForType(String type) => switch (type) {
      '01' => colors.primary,
      '03' => const Color(0xFF0D9488),
      '05' => const Color(0xFFD97706),
      '18' => const Color(0xFFE11D48),
      _ => colors.secondary,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Consolidado tributario y rendimiento financiero',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.75),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Mes anterior',
                    visualDensity: VisualDensity.compact,
                    onPressed: _month.isAfter(DateTime(2000))
                        ? () => _changeMonth(-1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      formattedMonth,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Mes siguiente',
                    visualDensity: VisualDensity.compact,
                    onPressed: canMoveForward ? () => _changeMonth(1) : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: FutureBuilder<List>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _LoadError(
                  error: snapshot.error,
                  retry: () => _changeMonth(0),
                );
              }
              if (!snapshot.hasData) {
                return SkeletonShimmer(
                  child: ListView(
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: SkeletonCardShell(
                              index: 0,
                              wrapShimmer: false,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SkeletonBone(width: 110, height: 12),
                                  SizedBox(height: 10),
                                  SkeletonBone(width: 140, height: 24),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: SkeletonCardShell(
                              index: 1,
                              wrapShimmer: false,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SkeletonBone(width: 110, height: 12),
                                  SizedBox(height: 10),
                                  SkeletonBone(width: 96, height: 24),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SkeletonCardShell(
                        index: 2,
                        wrapShimmer: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SkeletonBone(width: 180, height: 15),
                                SkeletonBone(
                                  width: 84,
                                  height: 22,
                                  borderRadius: 999,
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 170,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (var i = 0; i < 4; i++) ...[
                                    if (i > 0) const SizedBox(width: 24),
                                    Expanded(
                                      child: FractionallySizedBox(
                                        heightFactor:
                                            const [0.85, 0.62, 0.34, 0.24][i],
                                        alignment: Alignment.bottomCenter,
                                        child: const SkeletonBone(
                                          height: double.infinity,
                                          borderRadius: 8,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }

              final rawByType = <String, ({int count, double amount})>{};
              for (final row in snapshot.data!) {
                final type = row['tipo'].toString();
                final count = int.tryParse(row['documentos'].toString()) ?? 0;
                final amount = double.tryParse(row['importe'].toString()) ?? 0.0;
                rawByType[type] = (count: count, amount: amount);
              }

              const orderedTypes = ['01', '03', '05', '18'];
              final allTypes = <String>{
                ...orderedTypes,
                ...rawByType.keys,
              }.toList();

              final entries = [
                for (final type in allTypes)
                  (
                    type: type,
                    count: rawByType[type]?.count ?? 0,
                    amount: rawByType[type]?.amount ?? 0.0,
                    adjustment: type == '05' || type == '18',
                  ),
              ];

              double gross = 0;
              double adjustments = 0;
              double highest = 0;
              int documentCount = 0;
              double dte01Amount = 0;
              double dte03Amount = 0;

              for (final entry in entries) {
                if (entry.adjustment) {
                  adjustments += entry.amount.abs();
                } else {
                  gross += entry.amount;
                  documentCount += entry.count;
                  if (entry.type == '01') dte01Amount += mathMaxZero(entry.amount);
                  if (entry.type == '03') dte03Amount += mathMaxZero(entry.amount);
                }
                if (entry.amount.abs() > highest) highest = entry.amount.abs();
              }

              final netSales = gross - adjustments;
              final avgTicket = documentCount == 0 ? 0.0 : gross / documentCount;

              final metrics = [
                (
                  'Venta neta',
                  _currency.format(netSales),
                  Icons.account_balance_wallet_outlined,
                ),
                (
                  'Venta bruta',
                  _currency.format(gross),
                  Icons.trending_up_rounded,
                ),
                (
                  'Ajustes',
                  _currency.format(adjustments == 0 ? 0.0 : -adjustments),
                  Icons.assignment_return_outlined,
                ),
                (
                  'Ticket promedio',
                  _currency.format(avgTicket),
                  Icons.receipt_long_outlined,
                ),
              ];

              return ListView(
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final count = constraints.maxWidth >= 780
                          ? 4
                          : constraints.maxWidth >= 380
                          ? 2
                          : 1;
                      final width =
                          (constraints.maxWidth - (count - 1) * 12) / count;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final (index, metric) in metrics.indexed)
                            SizedBox(
                              width: width,
                              child: _StatTile(
                                label: metric.$1,
                                amount: metric.$2,
                                icon: metric.$3,
                                prominent: index == 0,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 860;
                      final barsCard = WorkSurface(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Importe por comprobante',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Consolidado del período seleccionado',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            for (var i = 0; i < entries.length; i++) ...[
                              if (i > 0) const SizedBox(height: 14),
                              _StatsBarRow(
                                label:
                                    '${descriptions[entries[i].type] ?? 'Comprobante'}  DTE-${entries[i].type}',
                                countLabel:
                                    '${_number.format(entries[i].count)} documentos',
                                formattedAmount: _currency.format(
                                  entries[i].adjustment
                                      ? -entries[i].amount.abs()
                                      : entries[i].amount,
                                ),
                                ratio: highest == 0
                                    ? 0
                                    : (entries[i].amount.abs() / highest)
                                        .clamp(0.0, 1.0),
                                color: colorForType(entries[i].type),
                                reduceMotion: reduceMotion,
                              ),
                            ],
                          ],
                        ),
                      );

                      final donutCard = WorkSurface(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Distribución de ingresos',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Facturas y créditos fiscales',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 176,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  PieChart(
                                    PieChartData(
                                      centerSpaceRadius: 54,
                                      sectionsSpace: 2,
                                      startDegreeOffset: -90,
                                      sections:
                                          (dte01Amount <= 0 && dte03Amount <= 0)
                                          ? [
                                              PieChartSectionData(
                                                value: 1,
                                                color: colors.outlineVariant
                                                    .withValues(alpha: 0.45),
                                                radius: 20,
                                                showTitle: false,
                                              ),
                                            ]
                                          : [
                                              if (dte01Amount > 0)
                                                PieChartSectionData(
                                                  value: dte01Amount,
                                                  color: colors.primary,
                                                  radius: 22,
                                                  showTitle: false,
                                                ),
                                              if (dte03Amount > 0)
                                                PieChartSectionData(
                                                  value: dte03Amount,
                                                  color: const Color(
                                                    0xFF0D9488,
                                                  ),
                                                  radius: 22,
                                                  showTitle: false,
                                                ),
                                            ],
                                    ),
                                    duration: reduceMotion
                                        ? Duration.zero
                                        : const Duration(milliseconds: 500),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Venta bruta',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                      ),
                                      Text(
                                        _currency.format(gross),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            _DonutLegendRow(
                              color: colors.primary,
                              label: 'Consumidor final',
                              value: _currency.format(dte01Amount),
                            ),
                            const SizedBox(height: 6),
                            _DonutLegendRow(
                              color: const Color(0xFF0D9488),
                              label: 'Crédito fiscal',
                              value: _currency.format(dte03Amount),
                            ),
                          ],
                        ),
                      );

                      if (isWide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: barsCard),
                            const SizedBox(width: 14),
                            Expanded(flex: 4, child: donutCard),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          barsCard,
                          const SizedBox(height: 14),
                          donutCard,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  WorkSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Desglose tributario',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Detalle por tipo de documento',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          color: colors.surfaceContainerLow,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: Text(
                                  'TIPO',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'DOCUMENTOS',
                                  textAlign: TextAlign.right,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  'IMPORTE',
                                  textAlign: TextAlign.right,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (final entry in entries) ...[
                          Divider(
                            height: 1,
                            color: colors.outlineVariant.withValues(alpha: 0.45),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Text(
                                    'DTE-${entry.type} · ${descriptions[entry.type] ?? 'Comprobante'}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    _number.format(entry.count),
                                    textAlign: TextAlign.right,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    _currency.format(
                                      entry.adjustment
                                          ? -entry.amount.abs()
                                          : entry.amount,
                                    ),
                                    textAlign: TextAlign.right,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: entry.adjustment && entry.amount > 0
                                          ? const Color(0xFFE11D48)
                                          : colors.onSurface,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  static double mathMaxZero(double value) => value < 0 ? 0.0 : value;
}

class _StatsBarRow extends StatelessWidget {
  const _StatsBarRow({
    required this.label,
    required this.countLabel,
    required this.formattedAmount,
    required this.ratio,
    required this.color,
    required this.reduceMotion,
  });

  final String label;
  final String countLabel;
  final String formattedAmount;
  final double ratio;
  final Color color;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Tooltip(
      message: '$label\n$formattedAmount · $countLabel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
              ),
              Text(
                formattedAmount,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              width: double.infinity,
              color: colors.surfaceContainerHighest.withValues(alpha: 0.65),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: ratio),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value,
                  child: Container(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            countLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutLegendRow extends StatelessWidget {
  const _DonutLegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurface,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.amount,
    required this.icon,
    required this.prominent,
  });

  final String label;
  final String amount;
  final IconData icon;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ink = prominent ? colors.onPrimary : colors.onSurface;
    final subInk = prominent
        ? colors.onPrimary.withValues(alpha: 0.85)
        : colors.onSurfaceVariant;
    return Material(
      color: prominent ? colors.primary : colors.surface,
      shape: SandriLayout.panelShape.copyWith(
        side: BorderSide(
          color: prominent
              ? colors.primary
              : colors.outlineVariant.withValues(alpha: 0.75),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: subInk,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              amount,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: ink,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error, required this.retry});

  final Object? error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _errorMessage(error),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(onPressed: retry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
