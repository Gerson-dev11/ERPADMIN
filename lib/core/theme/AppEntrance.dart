import 'package:flutter/material.dart';

class AppEntrance extends StatefulWidget {
  const AppEntrance({super.key, required this.claim, required this.child});

  final bool Function() claim;
  final Widget child;

  @override
  State<AppEntrance> createState() => _AppEntranceState();
}

class _AppEntranceState extends State<AppEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    value: 1,
  );
  late final Animation<double> _progress = _controller.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );
  late final Animation<double> _opacity = _progress.drive(
    Tween<double>(begin: 0.42, end: 1),
  );
  late final Animation<Offset> _position = _progress.drive(
    Tween<Offset>(begin: const Offset(0, 0.028), end: Offset.zero),
  );
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_ready) {
      _ready = true;
      if (widget.claim() && !reduceMotion) _controller.forward(from: 0);
    } else if (reduceMotion && _controller.isAnimating) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    child: SlideTransition(position: _position, child: widget.child),
  );
}
