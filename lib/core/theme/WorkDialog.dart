import 'package:flutter/material.dart';

import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';

enum WorkDialogSize {
  /// Confirmaciones destructivas o formularios rápidos.
  compact(440),

  /// Formularios individuales y edición estándar.
  medium(580),

  /// Diálogos estándar existentes.
  standard(SandriLayout.dialogWidth),

  /// Hojas de cálculo y registro masivo (máximo 1440 px).
  wide(1440);

  const WorkDialogSize(this.maxWidth);
  final double maxWidth;
}

class WorkDialog extends StatelessWidget {
  const WorkDialog({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.icon,
    this.closeLabel = 'Cerrar',
    this.actions = const [],
    this.busy = false,
    this.width,
    this.size = WorkDialogSize.standard,
    this.destructive = false,
    this.scrollBody = true,
    this.onClose,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final IconData? icon;
  final String closeLabel;
  final List<Widget> actions;
  final bool busy;
  final double? width;
  final WorkDialogSize size;
  final bool destructive;
  final bool scrollBody;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final effectiveWidth = width ?? size.maxWidth;
    final expanded =
        effectiveWidth >= 600 && MediaQuery.sizeOf(context).width < 560;
    final iconBg = destructive
        ? colors.error.withValues(alpha: 0.12)
        : colors.primaryContainer;
    final iconFg = destructive ? colors.error : colors.onPrimaryContainer;
    final content = scrollBody
        ? SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: body,
          )
        : body;
    final contents = Column(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: colors.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                if (icon case final leading?) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: Icon(
                        leading,
                        color: iconFg,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle case final sub?)
                          Text(
                            sub,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: closeLabel,
                  visualDensity: VisualDensity.compact,
                  onPressed: busy
                      ? null
                      : onClose ?? () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        if (expanded) Expanded(child: content) else Flexible(child: content),
        if (actions.isNotEmpty) ...[
          const Divider(height: 1),
          Material(
            color: colors.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: AppSpacing.sm,
                overflowSpacing: AppSpacing.sm,
                children: actions,
              ),
            ),
          ),
        ],
      ],
    );

    return PopScope(
      canPop: !busy,
      child: _AnimatedDialogEntrance(
        child: expanded
            ? Dialog.fullscreen(
                backgroundColor: colors.surface,
                child: SafeArea(child: contents),
              )
            : Dialog(
                backgroundColor: colors.surface,
                surfaceTintColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  color: colors.surface,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: effectiveWidth),
                    child: SizedBox(width: effectiveWidth, child: contents),
                  ),
                ),
              ),
      ),
    );
  }
}

class ConfirmActionDialog extends StatelessWidget {
  const ConfirmActionDialog({
    super.key,
    required this.title,
    required this.message,
    required this.action,
    this.destructive = false,
  });

  final String title;
  final String message;
  final String action;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _AnimatedDialogEntrance(
      child: AlertDialog(
        scrollable: true,
        icon: Icon(
          destructive ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
          color: destructive ? colors.error : colors.primary,
        ),
        title: Text(title),
        content: Text(message),
        actions: [
          OutlinedButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  )
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

class _AnimatedDialogEntrance extends StatefulWidget {
  const _AnimatedDialogEntrance({required this.child});

  final Widget child;

  @override
  State<_AnimatedDialogEntrance> createState() =>
      _AnimatedDialogEntranceState();
}

class _AnimatedDialogEntranceState extends State<_AnimatedDialogEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _scale = Tween<double>(begin: 0.96, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.025),
      end: Offset.zero,
    ).animate(curved);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(
          scale: _scale,
          child: widget.child,
        ),
      ),
    );
  }
}
