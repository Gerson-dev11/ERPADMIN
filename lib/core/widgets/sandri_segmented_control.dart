import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';

class SandriSegmentOption<T> {
  const SandriSegmentOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Control segmentado personalizado de Bazar Sandri con indicador animado
/// y soporte completo de hover, focus, pressed y disabled.
class SandriSegmentedControl<T> extends StatelessWidget {
  const SandriSegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.filledSelection = false,
    this.enabled = true,
  });

  final List<SandriSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool filledSelection;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final selectedIndex = options.indexWhere((o) => o.value == selected);
    final activeIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final count = options.length;

    return Semantics(
      enabled: enabled,
      child: Container(
        height: 36,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.75),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = count > 0 ? constraints.maxWidth / count : 0.0;
            return Stack(
              children: [
                if (count > 0)
                  AnimatedPositioned(
                    duration: reduceMotion
                        ? Duration.zero
                        : SandriLayout.chartSwitchDuration,
                    curve: Curves.easeOutCubic,
                    left: activeIndex * itemWidth,
                    top: 0,
                    bottom: 0,
                    width: itemWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        color: filledSelection
                            ? colorScheme.primary
                            : colorScheme.surface,
                        borderRadius: BorderRadius.circular(7),
                        boxShadow: filledSelection
                            ? null
                            : [
                                BoxShadow(
                                  color: colorScheme.shadow.withValues(
                                    alpha: 0.06,
                                  ),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                      ),
                    ),
                  ),
                Row(
                  children: [
                    for (final option in options)
                      Expanded(
                        child: _SegmentItem(
                          option: option,
                          isSelected: option.value == selected,
                          filledSelection: filledSelection,
                          enabled: enabled,
                          onTap: () => onChanged(option.value),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SegmentItem<T> extends StatefulWidget {
  const _SegmentItem({
    required this.option,
    required this.isSelected,
    required this.filledSelection,
    required this.enabled,
    required this.onTap,
  });

  final SandriSegmentOption<T> option;
  final bool isSelected;
  final bool filledSelection;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_SegmentItem<T>> createState() => _SegmentItemState<T>();
}

class _SegmentItemState<T> extends State<_SegmentItem<T>> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final Color textColor;
    if (!widget.enabled) {
      textColor = colorScheme.onSurface.withValues(alpha: 0.38);
    } else if (widget.isSelected) {
      textColor = widget.filledSelection
          ? colorScheme.onPrimary
          : colorScheme.primary;
    } else if (_hovered || _focused) {
      textColor = colorScheme.onSurface;
    } else {
      textColor = colorScheme.onSurfaceVariant;
    }

    return FocusableActionDetector(
      enabled: widget.enabled,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      mouseCursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: widget.enabled
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: widget.enabled
            ? () => setState(() => _pressed = false)
            : null,
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: _focused
                  ? Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.7),
                      width: 1.5,
                    )
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.option.icon != null) ...[
                  Icon(widget.option.icon, size: 15, color: textColor),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    widget.option.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: textColor,
                      fontWeight: widget.isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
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
