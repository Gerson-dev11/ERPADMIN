import 'package:flutter/material.dart';

class FiscalDialog extends StatelessWidget {
  const FiscalDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.body,
    this.subtitle,
    this.footer,
    double? maxWidth,
    double width = 560,
    this.closeLabel = 'Cerrar',
    this.onClose,
    this.canClose = true,
    this.headerTrailing,
    this.iconColor,
    this.iconBgColor,
    this.centeredHeader = false,
  }) : maxWidth = maxWidth ?? width;

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget body;
  final Widget? footer;
  final double maxWidth;
  final String closeLabel;
  final VoidCallback? onClose;
  final bool canClose;
  final Widget? headerTrailing;
  final Color? iconColor;
  final Color? iconBgColor;
  final bool centeredHeader;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final colors = Theme.of(context).colorScheme;
    final contents = FiscalPane(
      title: title,
      subtitle: subtitle,
      icon: icon,
      iconColor: iconColor,
      iconBgColor: iconBgColor,
      centeredHeader: centeredHeader,
      body: body,
      footer: footer,
      closeLabel: closeLabel,
      close: canClose ? (onClose ?? () => Navigator.of(context).pop()) : null,
      headerTrailing: headerTrailing,
    );

    if (size.width < 600) {
      return _FiscalDialogEntrance(
        child: Dialog.fullscreen(
          backgroundColor: colors.surface,
          child: SafeArea(child: contents),
        ),
      );
    }

    return _FiscalDialogEntrance(
      child: Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: size.height * 0.88,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.7),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: contents,
          ),
        ),
      ),
    );
  }
}

class _FiscalDialogEntrance extends StatefulWidget {
  const _FiscalDialogEntrance({required this.child});

  final Widget child;

  @override
  State<_FiscalDialogEntrance> createState() => _FiscalDialogEntranceState();
}

class _FiscalDialogEntranceState extends State<_FiscalDialogEntrance>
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
        child: ScaleTransition(scale: _scale, child: widget.child),
      ),
    );
  }
}

class FiscalPane extends StatelessWidget {
  const FiscalPane({
    super.key,
    required this.title,
    required this.icon,
    required this.body,
    required this.close,
    required this.closeLabel,
    this.subtitle,
    this.footer,
    this.headerTrailing,
    this.iconColor,
    this.iconBgColor,
    this.centeredHeader = false,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget body;
  final Widget? footer;
  final Widget? headerTrailing;
  final String closeLabel;
  final VoidCallback? close;
  final Color? iconColor;
  final Color? iconBgColor;
  final bool centeredHeader;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final effectiveIconColor = iconColor ?? colors.primary;
    final effectiveBgColor =
        iconBgColor ?? colors.primary.withValues(alpha: 0.12);

    return ColoredBox(
      color: colors.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (centeredHeader)
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 20, 8),
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: effectiveBgColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            icon,
                            size: 20,
                            color: effectiveIconColor,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (subtitle case final caption?) ...[
                          const SizedBox(height: 4),
                          Text(
                            caption,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      tooltip: closeLabel,
                      onPressed: close,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 22, 20, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: effectiveBgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      size: 19,
                      color: effectiveIconColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                              letterSpacing: -0.25,
                            ),
                          ),
                          if (subtitle case final caption?) ...[
                            const SizedBox(height: 3),
                            Text(
                              caption,
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (headerTrailing case final trailing?)
                    trailing
                  else
                    IconButton(
                      tooltip: closeLabel,
                      onPressed: close,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          Flexible(child: body),
          if (footer case final actions?)
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 12, 28, 22),
              child: actions,
            ),
        ],
      ),
    );
  }
}

class FiscalActions extends StatelessWidget {
  const FiscalActions({
    super.key,
    required this.cancel,
    required this.confirm,
    required this.label,
    this.destructive = false,
    this.warning = false,
    this.expandButtons = false,
    this.loading = false,
    this.loadingLabel,
  });

  final VoidCallback cancel;
  final VoidCallback? confirm;
  final String label;
  final bool destructive;
  final bool warning;
  final bool expandButtons;
  final bool loading;
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    final primaryBg = destructive
        ? colors.error
        : warning
            ? const Color(0xFFD97706)
            : colors.primary;
    final primaryFg = destructive ? colors.onError : colors.onPrimary;

    final cancelBtn = OutlinedButton(
      onPressed: loading ? null : cancel,
      style: OutlinedButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        side: BorderSide(color: colors.outlineVariant),
        elevation: 0,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: shape,
        textStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: const Text('Cancelar'),
    );

    final confirmBtn = FilledButton(
      onPressed: loading ? null : confirm,
      style: FilledButton.styleFrom(
        backgroundColor: primaryBg,
        foregroundColor: warning ? Colors.white : primaryFg,
        elevation: 0,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: shape,
        textStyle: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: loading
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: warning ? Colors.white : primaryFg,
                  ),
                ),
                const SizedBox(width: 8),
                Text(loadingLabel ?? 'Enviando...'),
              ],
            )
          : Text(label),
    );

    if (expandButtons) {
      return Row(
        children: [
          Expanded(child: cancelBtn),
          const SizedBox(width: 10),
          Expanded(child: confirmBtn),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.end,
      runAlignment: WrapAlignment.end,
      spacing: 10,
      runSpacing: 8,
      children: [cancelBtn, confirmBtn],
    );
  }
}

class FiscalErrorBanner extends StatelessWidget {
  const FiscalErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.errorContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              size: 16,
              color: colors.error,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                color: colors.onErrorContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showFiscalSuccessDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? detail,
}) {
  final colors = Theme.of(context).colorScheme;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => FiscalDialog(
      title: title,
      subtitle: detail,
      icon: Icons.check_circle_outline_rounded,
      iconColor: const Color(0xFF15803D),
      iconBgColor: const Color(0xFF15803D).withValues(alpha: 0.14),
      width: 440,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
        child: Text(
          message,
          style: TextStyle(
            fontSize: 14,
            height: 1.45,
            color: colors.onSurfaceVariant,
          ),
        ),
      ),
      footer: Align(
        alignment: Alignment.centerRight,
        child: FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF15803D),
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Aceptar'),
        ),
      ),
    ),
  );
}
