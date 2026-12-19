import 'package:flutter/material.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';
import 'package:provider/provider.dart';

class PaginationWidget extends StatelessWidget {
  const PaginationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProductoViewModel>();
    final currentPage = viewModel.currentPage;
    final totalPages = viewModel.totalPages;
    final isLoading = viewModel.isLoading;

    if (totalPages <= 1) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _NavArrowButton(
          tooltip: 'Página anterior',
          icon: Icons.chevron_left_rounded,
          isEnabled: currentPage > 1 && !isLoading,
          onTap: () => viewModel.goToPage(currentPage - 1),
        ),
        const SizedBox(width: 6),
        _buildPageNumbers(context, currentPage, totalPages, viewModel, isLoading),
        const SizedBox(width: 6),
        _NavArrowButton(
          tooltip: 'Página siguiente',
          icon: Icons.chevron_right_rounded,
          isEnabled: currentPage < totalPages && !isLoading,
          onTap: () => viewModel.goToPage(currentPage + 1),
        ),
      ],
    );
  }

  Widget _buildPageNumbers(
    BuildContext context,
    int currentPage,
    int totalPages,
    ProductoViewModel viewModel,
    bool isLoading,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final List<Widget> pageNumbers = [];

    int startPage = (currentPage - 2).clamp(1, totalPages);
    int endPage = (currentPage + 2).clamp(1, totalPages);

    if (endPage - startPage < 4) {
      if (startPage == 1) {
        endPage = (startPage + 4).clamp(1, totalPages);
      } else if (endPage == totalPages) {
        startPage = (endPage - 4).clamp(1, totalPages);
      }
    }

    Widget ellipsis() => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '•••',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              letterSpacing: 1.5,
            ),
          ),
        );

    if (startPage > 1) {
      pageNumbers.add(
        _PageNumberPill(
          page: 1,
          isCurrent: false,
          isDisabled: isLoading,
          onTap: () => viewModel.goToPage(1),
        ),
      );
      if (startPage > 2) pageNumbers.add(ellipsis());
    }

    for (int i = startPage; i <= endPage; i++) {
      pageNumbers.add(
        _PageNumberPill(
          page: i,
          isCurrent: i == currentPage,
          isDisabled: isLoading || i == currentPage,
          onTap: () => viewModel.goToPage(i),
        ),
      );
    }

    if (endPage < totalPages) {
      if (endPage < totalPages - 1) pageNumbers.add(ellipsis());
      pageNumbers.add(
        _PageNumberPill(
          page: totalPages,
          isCurrent: false,
          isDisabled: isLoading,
          onTap: () => viewModel.goToPage(totalPages),
        ),
      );
    }

    return Row(mainAxisSize: MainAxisSize.min, children: pageNumbers);
  }
}

class _NavArrowButton extends StatefulWidget {
  const _NavArrowButton({
    required this.tooltip,
    required this.icon,
    required this.isEnabled,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  State<_NavArrowButton> createState() => _NavArrowButtonState();
}

class _NavArrowButtonState extends State<_NavArrowButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = !widget.isEnabled
        ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.35)
        : (_hovered
            ? colorScheme.primary.withValues(alpha: isDark ? 0.26 : 0.16)
            : colorScheme.primary.withValues(alpha: isDark ? 0.18 : 0.1));

    final fgColor = !widget.isEnabled
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.38)
        : colorScheme.primary;

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: widget.isEnabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          onTapDown: widget.isEnabled
              ? (_) => setState(() => _pressed = true)
              : null,
          onTapUp: widget.isEnabled
              ? (_) {
                  setState(() => _pressed = false);
                  widget.onTap();
                }
              : null,
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: _pressed ? 0.92 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: widget.isEnabled
                      ? colorScheme.primary.withValues(alpha: 0.25)
                      : colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Icon(widget.icon, size: 19, color: fgColor),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageNumberPill extends StatefulWidget {
  const _PageNumberPill({
    required this.page,
    required this.isCurrent,
    required this.isDisabled,
    required this.onTap,
  });

  final int page;
  final bool isCurrent;
  final bool isDisabled;
  final VoidCallback onTap;

  @override
  State<_PageNumberPill> createState() => _PageNumberPillState();
}

class _PageNumberPillState extends State<_PageNumberPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bgColor = widget.isCurrent
        ? colorScheme.primary
        : (_hovered && !widget.isDisabled
            ? colorScheme.primary.withValues(alpha: 0.1)
            : Colors.transparent);

    final textColor = widget.isCurrent
        ? colorScheme.onPrimary
        : (_hovered && !widget.isDisabled
            ? colorScheme.primary
            : colorScheme.onSurfaceVariant);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: MouseRegion(
        cursor: widget.isDisabled
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.isDisabled ? null : widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutQuart,
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
              boxShadow: widget.isCurrent
                  ? [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : const [],
            ),
            child: Text(
              '${widget.page}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: textColor,
                fontWeight:
                    widget.isCurrent ? FontWeight.w800 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}