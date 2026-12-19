import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SandriActionMenuItem {
  const SandriActionMenuItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.onSelected,
    this.enabled = true,
    this.dividerBefore = false,
    this.isDestructive = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onSelected;
  final bool enabled;
  final bool dividerBefore;
  final bool isDestructive;
}

/// Menú contextual personalizado de Bazar Sandri anclado al botón activador,
/// con apertura adaptativa, iconos tonales y soporte completo de teclado.
class SandriActionMenu extends StatefulWidget {
  const SandriActionMenu({
    super.key,
    required this.items,
    this.headerLabel = 'ACCIONES DEL DOCUMENTO',
    this.menuWidth = 256,
    this.tooltip = 'Acciones',
    this.enabled = true,
  });

  final List<SandriActionMenuItem> items;
  final String? headerLabel;
  final double menuWidth;
  final String tooltip;
  final bool enabled;

  @override
  State<SandriActionMenu> createState() => _SandriActionMenuState();
}

class _SandriActionMenuState extends State<SandriActionMenu>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _overlayController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  final FocusNode _triggerFocus = FocusNode();
  late final AnimationController _animController;

  bool _isOpen = false;
  bool _hovered = false;
  bool _focused = false;
  bool _openAbove = false;
  int _highlightedIndex = -1;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    _triggerFocus.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (!widget.enabled || widget.items.isEmpty) return;
    if (_isOpen) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  void _openMenu() {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final size = renderBox.size;
      final offset = renderBox.localToGlobal(Offset.zero);
      final screenHeight = MediaQuery.sizeOf(context).height;
      final estimatedHeight = widget.items.length * 44.0 + 48.0;
      final spaceBelow = screenHeight - (offset.dy + size.height);
      _openAbove = spaceBelow < estimatedHeight && offset.dy > estimatedHeight;
    }
    _highlightedIndex = widget.items.indexWhere((i) => i.enabled);
    setState(() => _isOpen = true);
    _overlayController.show();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animController.value = 1.0;
    } else {
      _animController.forward(from: 0);
    }
  }

  void _closeMenu() {
    if (!_isOpen) return;
    _overlayController.hide();
    if (mounted) {
      setState(() => _isOpen = false);
    }
    _animController.reset();
  }

  void _selectItem(SandriActionMenuItem item) {
    if (!item.enabled) return;
    _closeMenu();
    item.onSelected();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!widget.enabled || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (!_isOpen) {
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.space ||
          key == LogicalKeyboardKey.arrowDown) {
        _openMenu();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.escape) {
      _closeMenu();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown && widget.items.isNotEmpty) {
      setState(() {
        _highlightedIndex = (_highlightedIndex + 1) % widget.items.length;
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp && widget.items.isNotEmpty) {
      setState(() {
        _highlightedIndex =
            (_highlightedIndex - 1 + widget.items.length) % widget.items.length;
      });
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) &&
        _highlightedIndex >= 0 &&
        _highlightedIndex < widget.items.length) {
      _selectItem(widget.items[_highlightedIndex]);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final clampedWidth = math.min(
      280.0,
      math.max(240.0, widget.menuWidth),
    );

    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeMenu,
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor: _openAbove
                  ? Alignment.topRight
                  : Alignment.bottomRight,
              followerAnchor: _openAbove
                  ? Alignment.bottomRight
                  : Alignment.topRight,
              offset: Offset(0, _openAbove ? -6 : 6),
              child: SizedBox(
                width: clampedWidth,
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _animController,
                    curve: Curves.easeOutCubic,
                  ),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.96, end: 1.0).animate(
                      CurvedAnimation(
                        parent: _animController,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    alignment: _openAbove
                        ? Alignment.bottomRight
                        : Alignment.topRight,
                    child: Material(
                      color: colors.surface,
                      surfaceTintColor: Colors.transparent,
                      elevation: 8,
                      shadowColor: colors.shadow.withValues(alpha: 0.16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.75),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.headerLabel != null)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  4,
                                  14,
                                  8,
                                ),
                                child: Text(
                                  widget.headerLabel!,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                            for (var i = 0; i < widget.items.length; i++) ...[
                              if (widget.items[i].dividerBefore)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 5,
                                    horizontal: 10,
                                  ),
                                  child: Divider(
                                    height: 1,
                                    color: colors.outlineVariant.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                ),
                              _ActionMenuTile(
                                item: widget.items[i],
                                isHighlighted: i == _highlightedIndex,
                                onTap: () => _selectItem(widget.items[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: CompositedTransformTarget(
        link: _layerLink,
        child: Tooltip(
          message: widget.tooltip,
          child: Focus(
            focusNode: _triggerFocus,
            onKeyEvent: _handleKeyEvent,
            child: FocusableActionDetector(
              enabled: widget.enabled,
              onShowHoverHighlight: (v) => setState(() => _hovered = v),
              onShowFocusHighlight: (v) => setState(() => _focused = v),
              mouseCursor: widget.enabled
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              child: GestureDetector(
                onTap: _toggleMenu,
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 140),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _isOpen
                        ? colors.primaryContainer.withValues(alpha: 0.7)
                        : (_hovered
                              ? colors.surfaceContainerLow
                              : Colors.transparent),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: _isOpen || _focused
                          ? colors.primary
                          : colors.outlineVariant.withValues(
                              alpha: _hovered ? 0.75 : 0.0,
                            ),
                    ),
                  ),
                  child: Icon(
                    Icons.more_horiz_rounded,
                    size: 18,
                    color: _isOpen ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionMenuTile extends StatefulWidget {
  const _ActionMenuTile({
    required this.item,
    required this.isHighlighted,
    required this.onTap,
  });

  final SandriActionMenuItem item;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  State<_ActionMenuTile> createState() => _ActionMenuTileState();
}

class _ActionMenuTileState extends State<_ActionMenuTile> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final item = widget.item;
    final bg = !item.enabled
        ? Colors.transparent
        : (_pressed
              ? item.color.withValues(alpha: 0.14)
              : (_hovered || widget.isHighlighted
                    ? colors.surfaceContainerLow
                    : Colors.transparent));

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: item.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: item.enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: item.enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: item.enabled
            ? () => setState(() => _pressed = false)
            : null,
        onTap: item.enabled ? widget.onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: item.enabled
                        ? item.color.withValues(alpha: 0.12)
                        : colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    item.icon,
                    size: 16,
                    color: item.enabled
                        ? item.color
                        : colors.onSurfaceVariant.withValues(alpha: 0.45),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: !item.enabled
                          ? colors.onSurfaceVariant.withValues(alpha: 0.45)
                          : (item.isDestructive
                                ? item.color
                                : colors.onSurface),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
