import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared high-density visual tokens for the 4 Megaadmin screens.
///
/// In dark mode, uses the exact slate palette requested (#0c1017 / #111722 /
/// #1f2633 / #e6edf3 / #8b949e). In light mode, derives from the active
/// [ThemeData.colorScheme] so all presets stay readable and consistent.
class MegaadminPalette {
  const MegaadminPalette({
    required this.isDark,
    required this.baseBg,
    required this.surface,
    required this.surfaceHeader,
    required this.surfaceMuted,
    required this.rowHover,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.emerald,
    required this.sky,
    required this.amber,
    required this.red,
    required this.indigo,
  });

  final bool isDark;
  final Color baseBg;
  final Color surface;
  final Color surfaceHeader;
  final Color surfaceMuted;
  final Color rowHover;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color primary;
  final Color onPrimary;
  final Color emerald;
  final Color sky;
  final Color amber;
  final Color red;
  final Color indigo;

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];
  static const List<String> monoFallback = [
    'ui-monospace',
    'SFMono-Regular',
    'Menlo',
    'Monaco',
    'Consolas',
    'Liberation Mono',
    'monospace',
  ];

  static MegaadminPalette of(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    if (isDark) {
      return MegaadminPalette(
        isDark: true,
        baseBg: const Color(0xFF0C1017),
        surface: const Color(0xFF111722),
        surfaceHeader: const Color(0xFF0E141E),
        surfaceMuted: const Color(0xFF161D2B),
        rowHover: const Color(0xFF161E2E),
        border: const Color(0xFF1F2633),
        textPrimary: const Color(0xFFE6EDF3),
        textMuted: const Color(0xFF8B949E),
        primary: const Color(0xFF2F81F7),
        onPrimary: colors.onPrimary,
        emerald: const Color(0xFF3FB950),
        sky: const Color(0xFF58A6FF),
        amber: const Color(0xFFD29922),
        red: const Color(0xFFF85149),
        indigo: const Color(0xFF818CF8),
      );
    }
    return MegaadminPalette(
      isDark: false,
      baseBg: colors.surfaceContainerLow,
      surface: colors.surface,
      surfaceHeader: colors.surfaceContainerLow,
      surfaceMuted: colors.surfaceContainerHigh,
      rowHover: colors.surfaceContainerLow,
      border: colors.outlineVariant,
      textPrimary: colors.onSurface,
      textMuted: colors.onSurfaceVariant,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      emerald: const Color(0xFF059669),
      sky: const Color(0xFF0284C7),
      amber: const Color(0xFFD97706),
      red: colors.error,
      indigo: const Color(0xFF4F46E5),
    );
  }

  TextStyle monoStyle({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: 'monospace',
    fontFamilyFallback: monoFallback,
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? textPrimary,
    letterSpacing: letterSpacing,
    fontFeatures: tabular,
  );

  TextStyle tabularStyle({
    double fontSize = 12.5,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double? letterSpacing,
  }) => TextStyle(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? textPrimary,
    letterSpacing: letterSpacing,
    fontFeatures: tabular,
  );
}

class MegaadminPageHeader extends StatelessWidget {
  const MegaadminPageHeader({
    super.key,
    required this.title,
    this.count,
    required this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? count;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    '($count)',
                    style: p.tabularStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12.5, color: p.textMuted),
            ),
          ],
        ),
        if (actions.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: actions,
          ),
      ],
    );
  }
}

class MegaadminOutlinedButton extends StatelessWidget {
  const MegaadminOutlinedButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.trailingIcon,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final enabled = onPressed != null;
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(6),
        hoverColor: p.rowHover,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 6 : 7.5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: compact ? 14 : 15,
                  color: enabled ? p.textPrimary : p.textMuted,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11.5 : 12.5,
                    fontWeight: FontWeight.w500,
                    color: enabled ? p.textPrimary : p.textMuted,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(
                  trailingIcon,
                  size: compact ? 13 : 14,
                  color: enabled ? p.textMuted : p.textMuted.withValues(alpha: 0.5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class MegaadminPrimaryButton extends StatelessWidget {
  const MegaadminPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final enabled = onPressed != null;
    return Material(
      color: enabled ? p.primary : p.primary.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: p.onPrimary),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.onPrimary,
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

class MegaadminPanelSurface extends StatelessWidget {
  const MegaadminPanelSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 8,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class MegaadminDotBadge extends StatelessWidget {
  const MegaadminDotBadge({
    super.key,
    required this.label,
    required this.color,
    this.filled = true,
  });

  final String label;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? color.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MegaadminPillBadge extends StatelessWidget {
  const MegaadminPillBadge({
    super.key,
    required this.label,
    required this.color,
    this.outlinedOnly = false,
  });

  final String label;
  final Color color;
  final bool outlinedOnly;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: outlinedOnly ? Colors.transparent : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: color,
          height: 1.15,
        ),
      ),
    );
  }
}

class MegaadminSearchInput extends StatelessWidget {
  const MegaadminSearchInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.onClear,
    this.width = 270,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return SizedBox(
      width: width,
      height: 34,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            controller: controller,
            onChanged: onChanged,
            style: TextStyle(fontSize: 12.5, color: p.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(fontSize: 12, color: p.textMuted),
              isDense: true,
              filled: true,
              fillColor: p.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              prefixIcon: Icon(Icons.search_rounded, size: 16, color: p.textMuted),
              prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              suffixIcon: value.text.isEmpty
                  ? null
                  : InkWell(
                      onTap: () {
                        controller.clear();
                        if (onClear != null) {
                          onClear!();
                        } else {
                          onChanged('');
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Icon(Icons.close_rounded, size: 14, color: p.textMuted),
                    ),
              suffixIconConstraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: p.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: p.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: p.primary, width: 1.2),
              ),
            ),
          );
        },
      ),
    );
  }
}

class MegaadminFilterDropdown<T> extends StatelessWidget {
  const MegaadminFilterDropdown({
    super.key,
    required this.prefix,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String prefix;
  final T value;
  final List<({T value, String label})> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final selected = items.where((e) => e.value == value).firstOrNull;
    final currentLabel = selected?.label ?? items.first.label;

    return PopupMenuButton<T>(
      initialValue: value,
      tooltip: '$prefix: $currentLabel',
      color: p.surface,
      elevation: 4,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: p.border),
      ),
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final item in items)
          PopupMenuItem<T>(
            value: item.value,
            height: 34,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: item.value == value ? FontWeight.w600 : FontWeight.w400,
                      color: item.value == value ? p.textPrimary : p.textMuted,
                    ),
                  ),
                ),
                if (item.value == value)
                  Icon(Icons.check_rounded, size: 15, color: p.primary),
              ],
            ),
          ),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$prefix: ',
              style: TextStyle(fontSize: 12, color: p.textMuted),
            ),
            Flexible(
              child: Text(
                currentLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}

class MegaadminDateRangeButton extends StatelessWidget {
  const MegaadminDateRangeButton({
    super.key,
    required this.label,
    required this.hasValue,
    required this.onPickDesde,
    required this.onPickHasta,
    required this.onClear,
  });

  final String label;
  final bool hasValue;
  final VoidCallback onPickDesde;
  final VoidCallback onPickHasta;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return PopupMenuButton<String>(
      tooltip: 'Filtrar por rango de fechas',
      color: p.surface,
      elevation: 4,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: p.border),
      ),
      onSelected: (action) {
        switch (action) {
          case 'desde':
            onPickDesde();
          case 'hasta':
            onPickHasta();
          case 'clear':
            onClear();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'desde',
          height: 34,
          child: Text('Seleccionar fecha desde', style: TextStyle(fontSize: 12.5, color: p.textPrimary)),
        ),
        PopupMenuItem(
          value: 'hasta',
          height: 34,
          child: Text('Seleccionar fecha hasta', style: TextStyle(fontSize: 12.5, color: p.textPrimary)),
        ),
        if (hasValue)
          PopupMenuItem(
            value: 'clear',
            height: 34,
            child: Text('Limpiar fechas', style: TextStyle(fontSize: 12.5, color: p.red)),
          ),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: hasValue ? p.primary.withValues(alpha: 0.1) : p.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: hasValue ? p.primary.withValues(alpha: 0.45) : p.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 13.5,
              color: hasValue ? p.primary : p.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: p.tabularStyle(
                  fontSize: 12,
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.w500,
                  color: hasValue ? p.primary : p.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MegaadminPaginationBar extends StatelessWidget {
  const MegaadminPaginationBar({
    super.key,
    required this.summary,
    required this.page,
    required this.totalPages,
    required this.loading,
    required this.onPrev,
    required this.onNext,
  });

  final String summary;
  final int page;
  final int totalPages;
  final bool loading;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final pages = totalPages <= 0 ? 1 : totalPages;
    final canPrev = !loading && page > 1;
    final canNext = !loading && page < pages;

    Widget navBtn(IconData icon, String tooltip, VoidCallback? onTap) => Tooltip(
      message: tooltip,
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: p.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          hoverColor: p.rowHover,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 16,
              color: onTap != null ? p.textPrimary : p.textMuted.withValues(alpha: 0.45),
            ),
          ),
        ),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            summary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: p.tabularStyle(fontSize: 12, color: p.textMuted),
          ),
        ),
        const SizedBox(width: 8),
        navBtn(Icons.chevron_left_rounded, 'Página anterior', canPrev ? onPrev : null),
        const SizedBox(width: 4),
        navBtn(Icons.chevron_right_rounded, 'Página siguiente', canNext ? onNext : null),
      ],
    );
  }
}

class MegaadminTableHeaderText extends StatelessWidget {
  const MegaadminTableHeaderText(
    this.text, {
    super.key,
    this.align = TextAlign.left,
  });

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return Text(
      text,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.55,
        color: p.textMuted,
      ),
    );
  }
}

class MegaadminIconAction extends StatelessWidget {
  const MegaadminIconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(5),
        hoverColor: p.rowHover,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 16, color: color ?? p.textMuted),
        ),
      ),
    );
  }
}

class MegaadminHoverRow extends StatefulWidget {
  const MegaadminHoverRow({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.onTap,
    this.showDivider = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  State<MegaadminHoverRow> createState() => _MegaadminHoverRowState();
}

class _MegaadminHoverRowState extends State<MegaadminHoverRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final row = MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: _hovered ? p.rowHover : p.surface,
          border: widget.showDivider
              ? Border(bottom: BorderSide(color: p.border))
              : null,
        ),
        child: widget.child,
      ),
    );
    if (widget.onTap == null) return row;
    return GestureDetector(onTap: widget.onTap, child: row);
  }
}

class MegaadminTableShell extends StatelessWidget {
  const MegaadminTableShell({
    super.key,
    required this.minWidth,
    required this.header,
    required this.body,
  });

  final double minWidth;
  final Widget header;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return MegaadminPanelSurface(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth > minWidth ? constraints.maxWidth : minWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.surfaceHeader,
                      border: Border(bottom: BorderSide(color: p.border)),
                    ),
                    child: header,
                  ),
                  if (constraints.hasBoundedHeight) Expanded(child: body) else body,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// =============================================================================
// SISTEMA VISUAL DE MODALES DE ALTA DENSIDAD (Linear / Stripe / Vercel)
// =============================================================================

/// Tema de inputs/dropdowns oscuros de alta densidad (#0c1017 + 1px #1f2633).
ThemeData megaadminModalInputTheme(BuildContext context, MegaadminPalette p) {
  final base = Theme.of(context);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(7),
    borderSide: BorderSide(color: p.border),
  );
  return base.copyWith(
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: p.baseBg,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      labelStyle: TextStyle(fontSize: 12, color: p.textMuted),
      floatingLabelStyle: TextStyle(fontSize: 11.5, color: p.textMuted),
      hintStyle: TextStyle(fontSize: 12.5, color: p.textMuted.withValues(alpha: 0.72)),
      border: border,
      enabledBorder: border,
      disabledBorder: border.copyWith(
        borderSide: BorderSide(color: p.border.withValues(alpha: 0.55)),
      ),
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: p.primary, width: 1.25),
      ),
      errorBorder: border.copyWith(
        borderSide: BorderSide(color: p.red),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: p.red, width: 1.25),
      ),
    ),
    checkboxTheme: base.checkboxTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      side: BorderSide(color: p.border, width: 1.4),
    ),
    dividerColor: p.border,
  );
}

class MegaadminModalSectionTitle extends StatelessWidget {
  const MegaadminModalSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: p.textMuted,
      ),
    );
  }
}

class MegaadminModalTag extends StatelessWidget {
  const MegaadminModalTag({
    super.key,
    required this.label,
    required this.color,
    this.dot = false,
    this.filled = false,
  });

  final String label;
  final Color color;
  final bool dot;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: filled ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              color: color,
              fontFeatures: MegaadminPalette.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

class MegaadminCopyIconButton extends StatefulWidget {
  const MegaadminCopyIconButton({
    super.key,
    required this.value,
    this.tooltip = 'Copiar',
    this.size = 13.5,
  });

  final String value;
  final String tooltip;
  final double size;

  @override
  State<MegaadminCopyIconButton> createState() =>
      _MegaadminCopyIconButtonState();
}

class _MegaadminCopyIconButtonState extends State<MegaadminCopyIconButton> {
  bool _copied = false;

  Future<void> _copy() async {
    if (widget.value.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    setState(() => _copied = true);
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return Tooltip(
      message: _copied ? 'Copiado' : widget.tooltip,
      child: InkWell(
        onTap: widget.value.trim().isEmpty ? null : _copy,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Icon(
            _copied ? Icons.check_rounded : Icons.copy_rounded,
            size: widget.size,
            color: _copied ? p.emerald : p.textMuted,
          ),
        ),
      ),
    );
  }
}

class MegaadminModalButton extends StatelessWidget {
  const MegaadminModalButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.trailingIcon,
    this.primary = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool primary;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final enabled = onPressed != null;
    final bg = danger
        ? (enabled ? p.red : p.red.withValues(alpha: 0.45))
        : primary
            ? (enabled ? p.primary : p.primary.withValues(alpha: 0.45))
            : p.surface;
    final fg = (primary || danger)
        ? p.onPrimary
        : (enabled ? p.textPrimary : p.textMuted);

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(7),
        side: (primary || danger)
            ? BorderSide.none
            : BorderSide(color: p.border),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(7),
        hoverColor: (primary || danger) ? null : p.rowHover,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8.5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 6),
                Icon(trailingIcon, size: 15, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class MegaadminModalShell extends StatelessWidget {
  const MegaadminModalShell({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.icon,
    this.iconColor,
    this.badge,
    this.tabBar,
    required this.body,
    this.footerLeading,
    this.actions = const [],
    this.maxWidth = 760,
    this.maxHeightFactor = 0.88,
    this.busy = false,
    this.scrollable = true,
    this.bodyPadding = const EdgeInsets.all(20),
    this.onClose,
  });

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final IconData? icon;
  final Color? iconColor;
  final Widget? badge;
  final Widget? tabBar;
  final Widget body;
  final Widget? footerLeading;
  final List<Widget> actions;
  final double maxWidth;
  final double maxHeightFactor;
  final bool busy;
  final bool scrollable;
  final EdgeInsetsGeometry bodyPadding;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final mq = MediaQuery.of(context);
    final effectiveAccent = iconColor ?? p.primary;
    final closeAction = busy
        ? null
        : (onClose ?? () => Navigator.of(context).maybePop());

    return Dialog(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: megaadminModalInputTheme(context, p),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: mq.size.height * maxHeightFactor,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: effectiveAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: effectiveAccent.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Icon(icon, size: 18, color: effectiveAccent),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  color: p.textPrimary,
                                ),
                              ),
                              if (badge != null) badge!,
                            ],
                          ),
                          if (subtitleWidget != null) ...[
                            const SizedBox(height: 3),
                            subtitleWidget!,
                          ] else if (subtitle != null &&
                              subtitle!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Cerrar',
                      visualDensity: VisualDensity.compact,
                      onPressed: closeAction,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (busy)
                LinearProgressIndicator(
                  minHeight: 2,
                  backgroundColor: p.baseBg,
                  color: p.primary,
                )
              else
                Divider(height: 1, thickness: 1, color: p.border),
              if (tabBar != null) ...[
                tabBar!,
                Divider(height: 1, thickness: 1, color: p.border),
              ],
              // Body
              Flexible(
                child: scrollable
                    ? SingleChildScrollView(
                        padding: bodyPadding,
                        child: body,
                      )
                    : Padding(
                        padding: bodyPadding,
                        child: body,
                      ),
              ),
              if (actions.isNotEmpty || footerLeading != null) ...[
                Divider(height: 1, thickness: 1, color: p.border),
                Container(
                  color: p.surfaceHeader,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (footerLeading != null) ...[
                        Expanded(child: footerLeading!),
                        const SizedBox(width: 12),
                      ],
                      Flexible(
                        flex: footerLeading != null ? 0 : 1,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          children: actions,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class MegaadminConfirmDialog extends StatelessWidget {
  const MegaadminConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.subtitle,
    this.confirmLabel = 'Confirmar',
    this.cancelLabel = 'Cancelar',
    this.icon = Icons.warning_amber_rounded,
    this.danger = false,
  });

  final String title;
  final String message;
  final String? subtitle;
  final String confirmLabel;
  final String cancelLabel;
  final IconData icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final accent = danger ? p.red : p.primary;
    return MegaadminModalShell(
      title: title,
      subtitle: subtitle,
      icon: icon,
      iconColor: accent,
      maxWidth: 460,
      body: Text(
        message,
        style: TextStyle(fontSize: 13, height: 1.45, color: p.textPrimary),
      ),
      actions: [
        MegaadminModalButton(
          label: cancelLabel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        MegaadminModalButton(
          label: confirmLabel,
          primary: !danger,
          danger: danger,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
