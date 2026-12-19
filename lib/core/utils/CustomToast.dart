import 'dart:async';
import 'package:flutter/material.dart';

class ToastService {
  static Timer? _timer;
  static OverlayEntry? _overlayEntry;
  static VoidCallback? _dismissCurrent;

  static void showSuccess(BuildContext context, String message) {
    _show(context, message, isError: false, isInfo: false);
  }

  static void showError(BuildContext context, String message) {
    _show(context, message, isError: true, isInfo: false);
  }

  static void showInfo(BuildContext context, String message) {
    _show(context, message, isError: false, isInfo: true);
  }

  static void _show(
    BuildContext context,
    String message, {
    required bool isError,
    required bool isInfo,
  }) {
    _removeToastImmediate();

    final duration = Duration(milliseconds: isError ? 4200 : 2800);
    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: 14.0,
        left: 16.0,
        right: 16.0,
        child: SafeArea(
          child: Center(
            child: Material(
              type: MaterialType.transparency,
              child: TopToastWidget(
                message: message,
                isError: isError,
                isInfo: isInfo,
                onRegisterDismiss: (dismissFn) {
                  if (_overlayEntry == entry) {
                    _dismissCurrent = dismissFn;
                  }
                },
                onHoverChanged: (hovering) {
                  if (_overlayEntry != entry) return;
                  if (hovering) {
                    _timer?.cancel();
                    _timer = null;
                  } else {
                    _scheduleAutoDismiss(entry, const Duration(milliseconds: 1800));
                  }
                },
                onDismissComplete: () {
                  if (_overlayEntry == entry) {
                    _removeToastImmediate();
                  }
                },
              ),
            ),
          ),
        ),
      ),
    );

    _overlayEntry = entry;
    try {
      Overlay.of(context, rootOverlay: true).insert(entry);
      _scheduleAutoDismiss(entry, duration);
    } catch (e) {
      _overlayEntry = null;
      _dismissCurrent = null;
      debugPrint("Error mostrando Toast: $e");
    }
  }

  static void _scheduleAutoDismiss(OverlayEntry entry, Duration duration) {
    _timer?.cancel();
    _timer = Timer(duration, () {
      if (_overlayEntry == entry) {
        if (_dismissCurrent != null) {
          _dismissCurrent!();
        } else {
          _removeToastImmediate();
        }
      }
    });
  }

  static void _removeToastImmediate() {
    _timer?.cancel();
    _timer = null;
    _dismissCurrent = null;
    try {
      if (_overlayEntry?.mounted ?? false) {
        _overlayEntry?.remove();
      }
    } catch (_) {}
    _overlayEntry = null;
  }
}

class TopToastWidget extends StatefulWidget {
  final String message;
  final bool isError;
  final bool isInfo;
  final ValueChanged<VoidCallback>? onRegisterDismiss;
  final ValueChanged<bool>? onHoverChanged;
  final VoidCallback onDismissComplete;

  const TopToastWidget({
    super.key,
    required this.message,
    required this.isError,
    required this.isInfo,
    this.onRegisterDismiss,
    this.onHoverChanged,
    required this.onDismissComplete,
  });

  @override
  State<TopToastWidget> createState() => _TopToastWidgetState();
}

class _TopToastWidgetState extends State<TopToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _offset;
  bool _dismissing = false;

  static const Color _successColor = Color(0xFF059669);
  static const Color _errorColor = Color(0xFFDC2626);
  static const Color _infoColor = Color(0xFF1D4ED8);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 160),
    );

    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(curved);
    _offset = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(curved);

    widget.onRegisterDismiss?.call(_dismiss);
    _controller.forward();
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    await _controller.reverse();
    if (mounted) {
      widget.onDismissComplete();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color color = widget.isError
        ? _errorColor
        : widget.isInfo
            ? _infoColor
            : _successColor;

    final IconData icon = widget.isError
        ? Icons.error_outline_rounded
        : widget.isInfo
            ? Icons.info_outline_rounded
            : Icons.check_circle_outline_rounded;

    return MouseRegion(
      onEnter: (_) => widget.onHoverChanged?.call(true),
      onExit: (_) => widget.onHoverChanged?.call(false),
      child: SlideTransition(
        position: _offset,
        child: FadeTransition(
          opacity: _opacity,
          child: ScaleTransition(
            scale: _scale,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: Colors.white, size: 18),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      widget.message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        height: 1.25,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: _dismiss,
                    borderRadius: BorderRadius.circular(6),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 15,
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
  }
}
