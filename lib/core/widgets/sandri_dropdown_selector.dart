import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';

class SandriDropdownOption<T> {
  const SandriDropdownOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Selector desplegable personalizado de Bazar Sandri con menú anclado
/// al ancho exacto del campo activador, apertura adaptativa (arriba/abajo),
/// chevron animado y navegación por teclado.
class SandriDropdownSelector<T> extends StatefulWidget {
  const SandriDropdownSelector({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    this.focusNode,
    this.overline,
    this.leadingIcon,
    this.height = 46,
    this.radius = SandriLayout.radius,
    this.enabled = true,
  });

  final List<SandriDropdownOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onSelected;
  final FocusNode? focusNode;
  final String? overline;
  final IconData? leadingIcon;
  final double height;
  final double radius;
  final bool enabled;

  @override
  State<SandriDropdownSelector<T>> createState() =>
      _SandriDropdownSelectorState<T>();
}

class _SandriDropdownSelectorState<T> extends State<SandriDropdownSelector<T>>
    with SingleTickerProviderStateMixin {
  final OverlayPortalController _overlayController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  FocusNode? _internalFocusNode;
  late final AnimationController _animController;

  bool _isOpen = false;
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;
  double _triggerWidth = 220;
  bool _openAbove = false;
  int _highlightedIndex = 0;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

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
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (!widget.enabled) return;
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
      final menuHeight = math.min(widget.options.length * 42.0 + 12.0, 260.0);
      final spaceBelow = screenHeight - (offset.dy + size.height);
      _triggerWidth = size.width;
      _openAbove = spaceBelow < menuHeight + 12 && offset.dy > menuHeight + 12;
    }
    final selectedIdx = widget.options.indexWhere(
      (o) => o.value == widget.selectedValue,
    );
    _highlightedIndex = selectedIdx < 0 ? 0 : selectedIdx;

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

  void _selectOption(SandriDropdownOption<T> option) {
    _closeMenu();
    widget.onSelected(option.value);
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
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _highlightedIndex = (_highlightedIndex + 1) % widget.options.length;
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _highlightedIndex =
            (_highlightedIndex - 1 + widget.options.length) %
            widget.options.length;
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      if (_highlightedIndex >= 0 && _highlightedIndex < widget.options.length) {
        _selectOption(widget.options[_highlightedIndex]);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final selected = widget.options.firstWhere(
      (o) => o.value == widget.selectedValue,
      orElse: () => widget.options.first,
    );

    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: (overlayContext) {
        final menuHeight = math.min(widget.options.length * 42.0 + 12.0, 260.0);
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
                  ? Alignment.topLeft
                  : Alignment.bottomLeft,
              followerAnchor: _openAbove
                  ? Alignment.bottomLeft
                  : Alignment.topLeft,
              offset: Offset(0, _openAbove ? -6 : 6),
              child: SizedBox(
                width: _triggerWidth,
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _animController,
                    curve: Curves.easeOutCubic,
                  ),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.97, end: 1.0).animate(
                      CurvedAnimation(
                        parent: _animController,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    alignment: _openAbove
                        ? Alignment.bottomCenter
                        : Alignment.topCenter,
                    child: Material(
                      color: colors.surface,
                      surfaceTintColor: Colors.transparent,
                      elevation: 6,
                      shadowColor: colors.shadow.withValues(alpha: 0.16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: colors.outlineVariant.withValues(alpha: 0.75),
                        ),
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: menuHeight),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(5),
                          shrinkWrap: true,
                          itemCount: widget.options.length,
                          itemBuilder: (context, index) {
                            final opt = widget.options[index];
                            final isSelected =
                                opt.value == widget.selectedValue;
                            final isHighlighted = index == _highlightedIndex;
                            return _DropdownOptionTile<T>(
                              option: opt,
                              isSelected: isSelected,
                              isHighlighted: isHighlighted,
                              onTap: () => _selectOption(opt),
                            );
                          },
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
        child: Focus(
          focusNode: _focusNode,
          onKeyEvent: _handleKeyEvent,
          child: FocusableActionDetector(
            enabled: widget.enabled,
            onShowHoverHighlight: (v) => setState(() => _hovered = v),
            onShowFocusHighlight: (v) => setState(() => _focused = v),
            mouseCursor: widget.enabled
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
          child: GestureDetector(
            onTapDown: widget.enabled
                ? (_) => setState(() => _pressed = true)
                : null,
            onTapUp: widget.enabled
                ? (_) => setState(() => _pressed = false)
                : null,
            onTapCancel: widget.enabled
                ? () => setState(() => _pressed = false)
                : null,
            onTap: _toggleMenu,
            child: AnimatedScale(
              scale: _pressed ? 0.99 : 1.0,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 90),
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                height: widget.height,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: !widget.enabled
                      ? colors.surfaceContainerLow.withValues(alpha: 0.5)
                      : (_hovered || _isOpen
                            ? colors.surfaceContainerHighest.withValues(
                                alpha: 0.55,
                              )
                            : (isDark
                                  ? colors.surfaceContainerHighest.withValues(
                                      alpha: 0.45,
                                    )
                                  : colors.surfaceContainerLow)),
                  borderRadius: BorderRadius.circular(widget.radius),
                  border: Border.all(
                    color: _isOpen || _focused
                        ? colors.primary
                        : colors.outlineVariant.withValues(alpha: 0.65),
                    width: _isOpen || _focused ? 1.8 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    if (widget.leadingIcon != null || selected.icon != null) ...[
                      Icon(
                        widget.leadingIcon ?? selected.icon,
                        size: 16,
                        color: widget.enabled
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.overline != null)
                            Text(
                              widget.overline!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 8.5,
                                color: _isOpen || _focused
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          Text(
                            selected.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: widget.enabled
                                  ? colors.onSurface
                                  : colors.onSurface.withValues(alpha: 0.45),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isOpen ? 0.5 : 0.0,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: _isOpen
                            ? colors.primary
                            : colors.onSurfaceVariant,
                        size: 18,
                      ),
                    ),
                  ],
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

class _DropdownOptionTile<T> extends StatefulWidget {
  const _DropdownOptionTile({
    required this.option,
    required this.isSelected,
    required this.isHighlighted,
    required this.onTap,
  });

  final SandriDropdownOption<T> option;
  final bool isSelected;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  State<_DropdownOptionTile<T>> createState() => _DropdownOptionTileState<T>();
}

class _DropdownOptionTileState<T> extends State<_DropdownOptionTile<T>> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bg = widget.isSelected
        ? colors.primaryContainer.withValues(alpha: 0.65)
        : (_hovered || widget.isHighlighted
              ? colors.surfaceContainerLow
              : Colors.transparent);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              if (widget.option.icon != null) ...[
                Icon(
                  widget.option.icon,
                  size: 16,
                  color: widget.isSelected
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  widget.option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: widget.isSelected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: widget.isSelected
                        ? colors.primary
                        : colors.onSurface,
                  ),
                ),
              ),
              if (widget.isSelected)
                Icon(Icons.check_rounded, size: 16, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
