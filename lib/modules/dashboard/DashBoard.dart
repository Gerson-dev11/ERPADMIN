import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/services/update_service.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/core/theme/theme_controller.dart';
import 'package:frenzos/modules/admin/AdminPages.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/auth/SandriMark.dart';
import 'package:frenzos/modules/clientes/Clientes.dart';
import 'package:frenzos/modules/dashboard/Dasboard.dart';
import 'package:frenzos/modules/inventario/View/Inventario.dart';
import 'package:frenzos/modules/punto_de_venta/Views/VentasView.dart';
import 'package:frenzos/modules/historial/billing_history.dart';
import 'package:frenzos/modules/megaadmin/MegaadminPanelPage.dart';
import 'package:frenzos/modules/megaadmin/MegaadminVentasPage.dart';
import 'package:frenzos/modules/megaadmin/MegaadminUsersPage.dart';
import 'package:frenzos/modules/megaadmin/MegaadminEmpresasPage.dart';
import 'package:frenzos/modules/megaadmin/MegaadminAdminsPage.dart';

enum _Section {
  dashboard('Resumen general', 'Vista general y actividad del negocio', Icons.home_rounded),
  sales('Punto de venta', 'Facturación rápida y cobros en caja', Icons.point_of_sale_rounded),
  inventory('Inventario', 'Control de existencias y precios', Icons.inventory_2_outlined),
  clients('Clientes', 'Directorio y cuentas registradas', Icons.people_outline_rounded),
  history('Facturación', 'Documentos tributarios y recibos', Icons.receipt_long_outlined),
  stats('Estadísticas', 'Métricas de rendimiento y ventas', Icons.bar_chart_rounded),
  users('Usuarios', 'Roles y permisos del personal', Icons.settings_outlined),
  empresas('Empresas', 'Configuración de empresas, DTEs y credenciales', Icons.apartment_rounded),
  megaadmins('Mega Admins', 'Cuentas globales de administración', Icons.admin_panel_settings_outlined);

  const _Section(this.title, this.subtitle, this.icon);
  final String title;
  final String subtitle;
  final IconData icon;
}

class DashBoardMain extends StatefulWidget {
  const DashBoardMain({super.key, required this.user});

  final BusinessUser user;

  @override
  State<DashBoardMain> createState() => _DashBoardMainState();
}

class _DashBoardMainState extends State<DashBoardMain> {
  late _Section _selected = widget.user.canReadHistory
      ? _Section.dashboard
      : _Section.sales;
  bool _collapsed = false;
  final _visited = <_Section>{};
  final _newInvoices = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        UpdateService.checkForUpdates(context);
      }
    });
  }

  Widget _buildScreenFor(_Section section, BusinessUser user) {
    final active = section == _selected;
    if (user.isMegaAdmin) {
      return switch (section) {
        _Section.dashboard => MegaadminPanelPage(active: active),
        _Section.history => MegaadminVentasPage(active: active),
        _Section.users => MegaadminUsersPage(active: active),
        _Section.empresas => MegaadminEmpresasPage(active: active),
        _Section.megaadmins => MegaadminAdminsPage(active: active),
        _ => const SizedBox.shrink(),
      };
    }
    return switch (section) {
      _Section.dashboard => DashboardModule(active: active),
      _Section.sales => VentasScreen(
          active: active,
          onFacturaEmitida: user.canReadHistory ? _newInvoices.add : null,
          onIrAHistorial: user.canReadHistory
              ? () => setState(() => _selected = _Section.history)
              : null,
        ),
      _Section.inventory => InventorySearchTab(
          readOnly: !user.can('productos.escribir'),
          active: active,
        ),
      _Section.clients => ClientesSearchTab(
          canDelete: user.can('clientes.eliminar'),
          active: active,
        ),
      _Section.history => HaciendaMain(
          readOnly: !(user.can('facturas.anular') ||
              user.can('notas-credito.emitir')),
          active: active,
          newInvoices: _newInvoices,
          onInvoicesShown: _newInvoices.removeAll,
        ),
      _Section.stats => const AdminStatsPage(),
      _Section.users => const AdminUsersPage(),
      _Section.empresas => const SizedBox.shrink(),
      _Section.megaadmins => const SizedBox.shrink(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final extended = wide && !_collapsed;
    final user = widget.user;
    final themeController = context.watch<ThemeController>();
    final palette = themeController.current;

    final List<_Section> sections;
    if (user.isMegaAdmin) {
      sections = const [
        _Section.dashboard,
        _Section.history,
        _Section.users,
        _Section.empresas,
        _Section.megaadmins,
      ];
    } else if (user.hasFullAccess) {
      sections = _Section.values
          .where((s) => s != _Section.empresas && s != _Section.megaadmins)
          .toList();
    } else if (user.permisos.isNotEmpty) {
      sections = [
        if (user.can('historial.leer')) _Section.dashboard,
        if (user.can('facturas.emitir')) _Section.sales,
        if (user.can('productos.leer')) _Section.inventory,
        if (user.can('clientes.leer')) _Section.clients,
        if (user.can('historial.leer')) _Section.history,
        if (user.can('estadisticas.leer')) _Section.stats,
        if (user.can('usuarios.gestionar')) _Section.users,
      ];
    } else {
      sections = switch (user.role) {
        AccountRole.megaadmin => const [
          _Section.dashboard,
          _Section.history,
          _Section.users,
          _Section.empresas,
          _Section.megaadmins,
        ],
        AccountRole.administrador => _Section.values
            .where((s) => s != _Section.empresas && s != _Section.megaadmins)
            .toList(),
        AccountRole.gerente => const [
          _Section.dashboard,
          _Section.inventory,
          _Section.history,
          _Section.stats,
        ],
        AccountRole.vendedor => const [_Section.sales, _Section.clients],
      };
    }

    if (sections.isNotEmpty && !sections.contains(_selected)) {
      _selected = sections.first;
    }

    _visited.add(_selected);

    final themeData = themeController.buildThemeData(baseTheme);

    return AnimatedTheme(
      data: themeData,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutQuart,
      child: Scaffold(
        backgroundColor: palette.sidebarBg,
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              _CloudlyStyleSidebar(
                extended: extended,
                wide: wide,
                palette: palette,
                currentTheme: palette,
                onThemeChanged: (preset) =>
                    context.read<ThemeController>().setPreset(preset),
                user: user,
                sections: sections,
                selected: _selected,
                onToggleCollapse: () => setState(() => _collapsed = !_collapsed),
                onSelect: (section) => setState(() => _selected = section),
                onSignOut: context.read<AuthController>().signOut,
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    0,
                    wide ? 12 : 6,
                    wide ? 12 : 0,
                    wide ? 12 : 0,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutQuart,
                    decoration: BoxDecoration(
                      color: palette.workspaceBg,
                      borderRadius: wide
                          ? BorderRadius.circular(28)
                          : const BorderRadius.only(
                              topLeft: Radius.circular(28),
                            ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        if (!user.isMegaAdmin)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              wide ? 32 : 16,
                              wide ? 22 : 16,
                              wide ? 32 : 16,
                              12,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _selected == _Section.dashboard
                                            ? 'Hola, ${user.name.split(' ').first}'
                                            : _selected.title,
                                        style: themeData.textTheme.headlineSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.6,
                                          color: palette.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        _selected.subtitle,
                                        style: themeData.textTheme.bodySmall
                                            ?.copyWith(
                                          color: palette.textSecondary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (wide)
                                  CircleAvatar(
                                    radius: 17,
                                    backgroundColor:
                                        palette.activeTabStart.withValues(
                                      alpha: 0.14,
                                    ),
                                    child: Text(
                                      user.name.isNotEmpty
                                          ? user.name[0].toUpperCase()
                                          : 'U',
                                      style: TextStyle(
                                        color: palette.activeTabStart,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              wide ? 28 : 12,
                              user.isMegaAdmin ? (wide ? 22 : 14) : 4,
                              wide ? 28 : 12,
                              wide ? 20 : 12,
                            ),
                            child: IndexedStack(
                              index: sections.indexOf(_selected),
                              children: [
                                for (final section in sections)
                                  AnimatedOpacity(
                                    key: ValueKey(section),
                                    opacity: section == _selected ? 1.0 : 0.0,
                                    duration: const Duration(milliseconds: 160),
                                    curve: Curves.easeOutCubic,
                                    child: _visited.contains(section)
                                        ? _buildScreenFor(section, user)
                                        : const SizedBox.shrink(),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CloudlyStyleSidebar extends StatelessWidget {
  const _CloudlyStyleSidebar({
    required this.extended,
    required this.wide,
    required this.palette,
    required this.currentTheme,
    required this.onThemeChanged,
    required this.user,
    required this.sections,
    required this.selected,
    required this.onToggleCollapse,
    required this.onSelect,
    required this.onSignOut,
  });

  final bool extended;
  final bool wide;
  final AppThemePreset palette;
  final AppThemePreset currentTheme;
  final ValueChanged<AppThemePreset> onThemeChanged;
  final BusinessUser user;
  final List<_Section> sections;
  final _Section selected;
  final VoidCallback onToggleCollapse;
  final ValueChanged<_Section> onSelect;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final rawIndex = sections.indexOf(selected);
    final selectedIndex = rawIndex < 0 ? 0 : rawIndex;
    const itemExtent =
        SandriLayout.sidebarItemHeight +
        SandriLayout.sidebarItemVerticalPadding * 2;

    return AnimatedContainer(
      duration: reduceMotion
          ? Duration.zero
          : SandriLayout.sidebarCollapseDuration,
      curve: Curves.easeOutQuart,
      width: extended
          ? SandriLayout.sidebarExpandedWidth
          : SandriLayout.sidebarCollapsedWidth,
      color: palette.sidebarBg,
      child: Column(
        crossAxisAlignment:
            extended ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              extended ? 20 : 12,
              24,
              extended ? 14 : 12,
              22,
            ),
            child: Row(
              mainAxisAlignment: extended
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Builder(
                    builder: (context) {
                      final auth = context.watch<AuthController>();
                      final megaadmin = auth.isMegaadmin;
                      final empresa = auth.empresa;
                      final nombre = megaadmin
                          ? 'Mega Admin'
                          : (empresa?['nombre']?.toString() ?? 'Empresa');
                      final imagen = megaadmin
                          ? ''
                          : (empresa?['imagen']?.toString().trim() ?? '');
                      final letra = nombre.isNotEmpty ? nombre[0].toUpperCase() : 'E';
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (imagen.startsWith('data:image/') || imagen.startsWith('http://') || imagen.startsWith('https://'))
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image(
                                image: imagen.startsWith('data:image/')
                                    ? MemoryImage(base64Decode(imagen.split(',').last))
                                    : NetworkImage(imagen),
                                width: 36,
                                height: 36,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => SandriMark(size: 36, letter: letra),
                              ),
                            )
                          else
                            SandriMark(size: 36, letter: letra),
                          if (extended) ...[
                            const SizedBox(width: 10),
                            Flexible(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Flexible(
                                    child: Text(
                                      nombre,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '®',
                                    style: TextStyle(
                                      color: palette.accentHighlight,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                if (wide && extended)
                  _FluidIconButton(
                    tooltip: 'Contraer menú',
                    icon: Icons.menu_open_rounded,
                    color: Colors.white.withValues(alpha: 0.75),
                    hoverBg: Colors.white.withValues(alpha: 0.1),
                    onTap: onToggleCollapse,
                  ),
              ],
            ),
          ),
          if (user.isMegaAdmin)
            _MegaadminEmpresaSelector(
              extended: extended,
              palette: palette,
            ),
          if (wide && !extended)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _FluidIconButton(
                tooltip: 'Expandir menú',
                icon: Icons.menu_rounded,
                color: Colors.white.withValues(alpha: 0.75),
                hoverBg: Colors.white.withValues(alpha: 0.1),
                onTap: onToggleCollapse,
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: reduceMotion
                        ? Duration.zero
                        : SandriLayout.sidebarIndicatorDuration,
                    curve: Curves.easeOutCubic,
                    top:
                        selectedIndex * itemExtent +
                        SandriLayout.sidebarItemVerticalPadding,
                    left: extended ? 14 : 8,
                    right: 0,
                    height: SandriLayout.sidebarItemHeight,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.workspaceBg,
                          borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(
                              SandriLayout.sidebarActiveRadius,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final section in sections)
                        _FullWidthRightToLeftNavItem(
                          section: section,
                          palette: palette,
                          isSelected: selected == section,
                          extended: extended,
                          onTap: () => onSelect(section),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          _AppVersionBadge(
            extended: extended,
            palette: palette,
            onCheckUpdates: () =>
                UpdateService.checkForUpdates(context, manual: true),
          ),
          _ExpandableUserCard(
            user: user,
            extended: extended,
            palette: palette,
            currentTheme: currentTheme,
            onThemeChanged: onThemeChanged,
            onSignOut: onSignOut,
          ),
        ],
      ),
    );
  }
}

class _FullWidthRightToLeftNavItem extends StatefulWidget {
  const _FullWidthRightToLeftNavItem({
    required this.section,
    required this.palette,
    required this.isSelected,
    required this.extended,
    required this.onTap,
  });

  final _Section section;
  final AppThemePreset palette;
  final bool isSelected;
  final bool extended;
  final VoidCallback onTap;

  @override
  State<_FullWidthRightToLeftNavItem> createState() =>
      _FullWidthRightToLeftNavItemState();
}

class _FullWidthRightToLeftNavItemState
    extends State<_FullWidthRightToLeftNavItem> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = widget.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : SandriLayout.sidebarIndicatorDuration;

    final activeFg = palette.brightness == Brightness.dark
        ? palette.accentHighlight
        : SandriLayout.brandPrimary;
    final inactiveFg = _hovered
        ? Colors.white
        : SandriLayout.sidebarInactiveText;
    final targetFg = widget.isSelected ? activeFg : inactiveFg;

    final item = Padding(
      padding: const EdgeInsets.symmetric(
        vertical: SandriLayout.sidebarItemVerticalPadding,
      ),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) {
            setState(() => _pressed = false);
            widget.onTap();
          },
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: _pressed && !reduceMotion ? 0.98 : 1.0,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            child: SizedBox(
              height: SandriLayout.sidebarItemHeight,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      margin: EdgeInsets.only(left: widget.extended ? 14 : 8),
                      decoration: BoxDecoration(
                        color: !widget.isSelected && _hovered
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.transparent,
                        borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(
                            SandriLayout.sidebarActiveRadius,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: widget.extended ? 24 : 0,
                      ),
                      child: TweenAnimationBuilder<Color?>(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        tween: ColorTween(end: targetFg),
                        builder: (context, fgColor, _) {
                          final color = fgColor ?? targetFg;
                          return Row(
                            mainAxisAlignment: widget.extended
                                ? MainAxisAlignment.start
                                : MainAxisAlignment.center,
                            children: [
                              Icon(
                                widget.section.icon,
                                size: 20,
                                color: color,
                              ),
                              if (widget.extended) ...[
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    widget.section.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge!.copyWith(
                                      color: color,
                                      fontWeight: widget.isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (!widget.extended) {
      return Tooltip(
        message: widget.section.title,
        preferBelow: false,
        child: item,
      );
    }

    return item;
  }
}

class _AppVersionBadge extends StatefulWidget {
  const _AppVersionBadge({
    required this.extended,
    required this.palette,
    required this.onCheckUpdates,
  });

  final bool extended;
  final AppThemePreset palette;
  final VoidCallback onCheckUpdates;

  @override
  State<_AppVersionBadge> createState() => _AppVersionBadgeState();
}

class _AppVersionBadgeState extends State<_AppVersionBadge> {
  late final Future<String> _versionFuture = UpdateService.getCurrentVersion();
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return FutureBuilder<String>(
      future: _versionFuture,
      builder: (context, snapshot) {
        final version = snapshot.data ?? '1.0.0';
        return Padding(
          padding: EdgeInsets.fromLTRB(
            widget.extended ? 16 : 10,
            0,
            widget.extended ? 16 : 10,
            6,
          ),
          child: Tooltip(
            message: 'Versión actual v$version · Clic para buscar actualización',
            child: MouseRegion(
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: InkWell(
                onTap: widget.onCheckUpdates,
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.extended ? 12 : 6,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _hovered
                        ? Colors.white.withValues(alpha: 0.10)
                        : Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: widget.extended
                        ? MainAxisAlignment.spaceBetween
                        : MainAxisAlignment.center,
                    children: [
                      if (widget.extended) ...[
                        Expanded(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 14,
                                color: palette.accentHighlight,
                              ),
                              const SizedBox(width: 8),
                              const Flexible(
                                child: Text(
                                  'Versión actual',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'v$version',
                          style: TextStyle(
                            color: palette.accentHighlight,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ] else
                        Flexible(
                          child: Text(
                            'v$version',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.accentHighlight,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ExpandableUserCard extends StatefulWidget {
  const _ExpandableUserCard({
    required this.user,
    required this.extended,
    required this.palette,
    required this.currentTheme,
    required this.onThemeChanged,
    required this.onSignOut,
  });

  final BusinessUser user;
  final bool extended;
  final AppThemePreset palette;
  final AppThemePreset currentTheme;
  final ValueChanged<AppThemePreset> onThemeChanged;
  final VoidCallback onSignOut;

  @override
  State<_ExpandableUserCard> createState() => _ExpandableUserCardState();
}

class _ExpandableUserCardState extends State<_ExpandableUserCard> {
  bool _expanded = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = widget.palette;
    final user = widget.user;

    if (!widget.extended) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 18),
        child: PopupMenuButton<String>(
          tooltip: 'Perfil y temas (${user.name})',
          offset: const Offset(66, -180),
          color: palette.sidebarCardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
          ),
          onSelected: (value) {
            if (value == 'logout') {
              widget.onSignOut();
            } else if (value.startsWith('theme:')) {
              final name = value.substring(6);
              final chosen = AppThemePreset.values.firstWhere(
                (t) => t.name == name,
                orElse: () => widget.currentTheme,
              );
              widget.onThemeChanged(chosen);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    user.role.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.accentHighlight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            for (final preset in AppThemePreset.values)
              PopupMenuItem<String>(
                value: 'theme:${preset.name}',
                child: Row(
                  children: [
                    Icon(
                      preset.icon,
                      size: 16,
                      color: preset == widget.currentTheme
                          ? palette.accentHighlight
                          : Colors.white.withValues(alpha: 0.75),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        preset.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: preset == widget.currentTheme
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (preset == widget.currentTheme)
                      Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: palette.accentHighlight,
                      ),
                  ],
                ),
              ),
            const PopupMenuDivider(),
            PopupMenuItem<String>(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout_rounded,
                      size: 17, color: palette.dangerColor),
                  const SizedBox(width: 10),
                  Text(
                    'Cerrar sesión',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
          child: CircleAvatar(
            radius: 21,
            backgroundColor: palette.sidebarCardBg,
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
              style: TextStyle(
                color: palette.accentHighlight,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onExit: (_) => setState(() {
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) {
            setState(() {
              _pressed = false;
              _expanded = !_expanded;
            });
          },
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: _pressed ? 0.98 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.sidebarCardBg.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              palette.activeTabEnd,
                              palette.activeTabStart,
                            ],
                          ),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : 'U',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              user.role.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: palette.accentHighlight,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutQuart,
                        child: Icon(
                          Icons.keyboard_arrow_up_rounded,
                          color: Colors.white.withValues(alpha: 0.8),
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeInOutCubicEmphasized,
                    alignment: Alignment.topCenter,
                    child: _expanded
                        ? Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Divider(
                                  height: 1,
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                                const SizedBox(height: 10),
                                _UserDetailRow(
                                  icon: Icons.badge_outlined,
                                  label: 'Rol',
                                  value: user.role.label,
                                ),
                                const SizedBox(height: 6),
                                _UserDetailRow(
                                  icon: Icons.verified_user_outlined,
                                  label: 'Acceso',
                                  value: user.isAdmin
                                      ? 'Administrador'
                                      : 'Operativo',
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Tema visual (${widget.currentTheme.label})',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    for (final preset
                                        in AppThemePreset.values)
                                      _ThemeSwatchButton(
                                        preset: preset,
                                        isSelected:
                                            preset == widget.currentTheme,
                                        onTap: () =>
                                            widget.onThemeChanged(preset),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                _FluidPillLogoutButton(
                                  palette: palette,
                                  onTap: widget.onSignOut,
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            ),
          ),
        ),
      );
  }
}

class _ThemeSwatchButton extends StatefulWidget {
  const _ThemeSwatchButton({
    required this.preset,
    required this.isSelected,
    required this.onTap,
  });

  final AppThemePreset preset;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_ThemeSwatchButton> createState() => _ThemeSwatchButtonState();
}

class _ThemeSwatchButtonState extends State<_ThemeSwatchButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final preset = widget.preset;

    return Tooltip(
      message: preset.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: widget.isSelected ? 1.15 : (_hovered ? 1.08 : 1.0),
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    preset.activeTabStart,
                    preset.sidebarBg,
                  ],
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.25),
                  width: widget.isSelected ? 2.2 : 1.2,
                ),
                boxShadow: widget.isSelected
                    ? [
                        BoxShadow(
                          color: preset.activeTabEnd.withValues(alpha: 0.6),
                          blurRadius: 8,
                        ),
                      ]
                    : const [],
              ),
              child: widget.isSelected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _UserDetailRow extends StatelessWidget {
  const _UserDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.65)),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.65),
              ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}

class _FluidPillLogoutButton extends StatefulWidget {
  const _FluidPillLogoutButton({
    required this.palette,
    required this.onTap,
  });

  final AppThemePreset palette;
  final VoidCallback onTap;

  @override
  State<_FluidPillLogoutButton> createState() => _FluidPillLogoutButtonState();
}

class _FluidPillLogoutButtonState extends State<_FluidPillLogoutButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutQuart,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 14),
            decoration: BoxDecoration(
              color: _hovered ? widget.palette.dangerColor : Colors.white,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    'Cerrar sesión',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: _hovered ? Colors.white : widget.palette.sidebarBg,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.logout_rounded,
                  size: 15,
                  color:
                      _hovered ? Colors.white : widget.palette.dangerColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FluidIconButton extends StatefulWidget {
  const _FluidIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.hoverBg,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final Color hoverBg;
  final VoidCallback onTap;

  @override
  State<_FluidIconButton> createState() => _FluidIconButtonState();
}

class _FluidIconButtonState extends State<_FluidIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) {
            setState(() => _pressed = false);
            widget.onTap();
          },
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: _pressed ? 0.92 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutQuart,
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _hovered ? widget.hoverBg : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(widget.icon, size: 18, color: widget.color),
            ),
          ),
        ),
      ),
    );
  }
}

class _MegaadminEmpresaSelector extends StatelessWidget {
  const _MegaadminEmpresaSelector({
    required this.extended,
    required this.palette,
  });

  final bool extended;
  final AppThemePreset palette;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final empresas = auth.megaadminEmpresas;
    final selectedId = auth.megaadminEmpresaId;
    String currentName = 'Todas las empresas';
    if (selectedId != null) {
      for (final empresa in empresas) {
        if (int.tryParse(empresa['id'].toString()) == selectedId) {
          currentName = empresa['nombre']?.toString() ?? 'Empresa $selectedId';
          break;
        }
      }
    }

    final items = <PopupMenuItem<int>>[
      const PopupMenuItem<int>(
        value: -1,
        child: Text('Todas las empresas'),
      ),
      for (final empresa in empresas)
        if (int.tryParse(empresa['id'].toString()) != null)
          PopupMenuItem<int>(
            value: int.parse(empresa['id'].toString()),
            child: Text(empresa['nombre'].toString()),
          ),
    ];

    void onSelected(int value) {
      auth.selectMegaadminEmpresa(value < 0 ? null : value);
    }

    if (!extended) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: PopupMenuButton<int>(
          tooltip: 'Empresa activa: $currentName',
          onSelected: onSelected,
          itemBuilder: (_) => items,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.apartment_rounded,
              size: 18,
              color: palette.accentHighlight,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: PopupMenuButton<int>(
        tooltip: 'Cambiar empresa activa',
        onSelected: onSelected,
        itemBuilder: (_) => items,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.apartment_rounded,
                size: 16,
                color: palette.accentHighlight,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Empresa activa',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      currentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.expand_more_rounded,
                size: 18,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
