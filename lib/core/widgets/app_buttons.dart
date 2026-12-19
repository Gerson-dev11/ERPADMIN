import 'package:flutter/material.dart';

/// Global primary action button styled with [SandriTheme].
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = loading ? null : onPressed;
    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 16, vertical: 10);

    final child = AnimatedSwitcher(
      duration: const Duration(milliseconds: 160),
      child: loading
          ? const SizedBox(
              key: ValueKey('loading'),
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label, key: ValueKey(label)),
    );

    final button = (icon != null && !loading)
        ? FilledButton.icon(
            onPressed: effectiveOnPressed,
            style: FilledButton.styleFrom(
              padding: padding,
              minimumSize: compact ? const Size(0, 36) : null,
            ),
            icon: Icon(icon, size: 17),
            label: child,
          )
        : FilledButton(
            onPressed: effectiveOnPressed,
            style: FilledButton.styleFrom(
              padding: padding,
              minimumSize: compact ? const Size(0, 36) : null,
            ),
            child: child,
          );

    return _DesktopPressScale(
      enabled: effectiveOnPressed != null,
      child: button,
    );
  }
}

/// Global secondary outlined action button styled with [SandriTheme].
class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 16, vertical: 10);

    final button = icon != null
        ? OutlinedButton.icon(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              padding: padding,
              minimumSize: compact ? const Size(0, 36) : null,
            ),
            icon: Icon(icon, size: 17),
            label: Text(label),
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              padding: padding,
              minimumSize: compact ? const Size(0, 36) : null,
            ),
            child: Text(label),
          );

    return _DesktopPressScale(
      enabled: onPressed != null,
      child: button,
    );
  }
}

class _DesktopPressScale extends StatefulWidget {
  const _DesktopPressScale({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_DesktopPressScale> createState() => _DesktopPressScaleState();
}

class _DesktopPressScaleState extends State<_DesktopPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.enabled
          ? (_) => setState(() => _pressed = true)
          : null,
      onPointerUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed && widget.enabled ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
