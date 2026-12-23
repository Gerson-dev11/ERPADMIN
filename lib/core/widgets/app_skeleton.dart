import 'package:flutter/material.dart';

import 'package:frenzos/core/theme/WorkSurface.dart';

/// Punto de entrada unificado para skeletons reutilizables en toda la app.
///
/// Centraliza el barrido de luz (shimmer), la entrada escalonada de arriba
/// hacia abajo (`Slide` + `Fade`) y los colores adaptados al tema activo.
abstract final class AppSkeleton {
  static const Duration shimmerDuration = Duration(milliseconds: 1400);
  static const Duration staggerItemDuration = Duration(milliseconds: 340);
  static const int staggerStepMs = 45;
  static const int staggerMaxDelayMs = 360;

  static Widget shimmer({required Widget child}) =>
      SkeletonShimmer(child: child);

  static Widget bone({
    double? width,
    double height = 14,
    double borderRadius = 8,
  }) =>
      SkeletonBone(
        width: width,
        height: height,
        borderRadius: borderRadius,
      );

  static Widget stagger({
    required Widget child,
    int index = 0,
    Duration duration = staggerItemDuration,
  }) =>
      SkeletonStaggerItem(
        index: index,
        duration: duration,
        child: child,
      );

  static Widget card({
    required Widget child,
    int index = 0,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    double? borderRadius,
    bool wrapShimmer = true,
  }) =>
      SkeletonCardShell(
        index: index,
        padding: padding,
        borderRadius: borderRadius,
        wrapShimmer: wrapShimmer,
        child: child,
      );

  static Widget list({
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    double spacing = 10,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    Widget? header,
    ScrollPhysics physics = const NeverScrollableScrollPhysics(),
    bool shrinkWrap = false,
  }) =>
      StaggeredSkeletonList(
        itemCount: itemCount,
        itemBuilder: itemBuilder,
        spacing: spacing,
        padding: padding,
        header: header,
        physics: physics,
        shrinkWrap: shrinkWrap,
      );
}

class _SkeletonShimmerScope extends InheritedWidget {
  const _SkeletonShimmerScope({
    required this.animation,
    required super.child,
  });

  final Animation<double> animation;

  static Animation<double>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_SkeletonShimmerScope>()
        ?.animation;
  }

  @override
  bool updateShouldNotify(_SkeletonShimmerScope oldWidget) =>
      animation != oldWidget.animation;
}

/// Envuelve cualquier skeleton para aplicar un barrido de luz diagonal
/// continuo sincronizado **solo sobre cada `SkeletonBone`**, sin lavar
/// fondos de tarjetas, bordes ni divisores.
class SkeletonShimmer extends StatefulWidget {
  const SkeletonShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonShimmer> createState() => _SkeletonShimmerState();
}

class _SkeletonShimmerState extends State<SkeletonShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppSkeleton.shimmerDuration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SkeletonShimmerScope(
      animation: _controller,
      child: widget.child,
    );
  }
}

/// Hueso/bloque base de skeleton adaptado al `ColorScheme` activo.
///
/// Cuando está dentro de un [SkeletonShimmer], aplica directamente el
/// barrido de luz diagonal en su `BoxDecoration` (sin `ShaderMask` sobre
/// el contenedor padre).
class SkeletonBone extends StatelessWidget {
  const SkeletonBone({
    super.key,
    this.width,
    this.height = 14,
    this.borderRadius = 8,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark
        ? Color.lerp(colors.surface, colors.onSurface, 0.10)!
        : Color.lerp(colors.surfaceContainerHighest, colors.outlineVariant, 0.28)!;
    final highlight = isDark
        ? Color.lerp(colors.surface, colors.onSurface, 0.24)!
        : Color.lerp(base, colors.surface, 0.72)!;
    final softEdge = Color.lerp(base, highlight, 0.35)!;
    final radius = BorderRadius.circular(borderRadius);
    final animation = _SkeletonShimmerScope.maybeOf(context);

    if (animation == null) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: base,
          borderRadius: radius,
        ),
      );
    }

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final slide = -1.6 + (animation.value * 3.2);
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment(slide - 0.9, -0.35),
              end: Alignment(slide + 0.9, 0.35),
              colors: [
                base,
                softEdge,
                highlight,
                softEdge,
                base,
              ],
              stops: const [0.0, 0.32, 0.5, 0.68, 1.0],
            ),
          ),
        );
      },
    );
  }
}

/// Entrada escalonada de arriba hacia abajo (`Fade` + `Slide` vertical corto).
///
/// Usa un único `AnimationController` con `Interval` (sin timers) para
/// garantizar cancelación limpia en `dispose()`.
class SkeletonStaggerItem extends StatefulWidget {
  const SkeletonStaggerItem({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = AppSkeleton.staggerItemDuration,
    this.offsetY = 12,
  });

  final Widget child;
  final int index;
  final Duration duration;
  final double offsetY;

  @override
  State<SkeletonStaggerItem> createState() => _SkeletonStaggerItemState();
}

class _SkeletonStaggerItemState extends State<SkeletonStaggerItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    final delayMs = (widget.index * AppSkeleton.staggerStepMs)
        .clamp(0, AppSkeleton.staggerMaxDelayMs);
    final totalMs = widget.duration.inMilliseconds + delayMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delayMs == 0 ? 0.0 : delayMs / totalMs,
        1.0,
        curve: Curves.easeOutCubic,
      ),
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY),
      end: Offset.zero,
    ).animate(curved);
    if (mounted) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(
          offset: _slide.value,
          child: child,
        ),
      ),
    );
  }
}

/// Alias compatible que ahora aplica entrada en cascada (`Fade` + `Slide`).
class SkeletonExpandIn extends StatelessWidget {
  const SkeletonExpandIn({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = AppSkeleton.staggerItemDuration,
  });

  final Widget child;
  final int index;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return SkeletonStaggerItem(
      index: index,
      duration: duration,
      child: child,
    );
  }
}

/// Lista skeleton reutilizable con un único barrido shimmer sincronizado
/// y entrada escalonada de arriba hacia abajo.
class StaggeredSkeletonList extends StatelessWidget {
  const StaggeredSkeletonList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.spacing = 10,
    this.padding = EdgeInsets.zero,
    this.header,
    this.separator,
    this.physics = const NeverScrollableScrollPhysics(),
    this.shrinkWrap = false,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double spacing;
  final EdgeInsetsGeometry padding;
  final Widget? header;
  final Widget? separator;
  final ScrollPhysics physics;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final listWidget = ListView.separated(
      physics: physics,
      shrinkWrap: shrinkWrap,
      padding: header == null ? padding : EdgeInsets.zero,
      itemCount: itemCount,
      separatorBuilder: (_, _) => separator ?? SizedBox(height: spacing),
      itemBuilder: (context, index) => SkeletonStaggerItem(
        index: header == null ? index : index + 1,
        child: itemBuilder(context, index),
      ),
    );

    if (header == null) {
      return SkeletonShimmer(child: listWidget);
    }

    return SkeletonShimmer(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SkeletonStaggerItem(index: 0, child: header!),
            if (shrinkWrap) listWidget else Expanded(child: listWidget),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta contenedor estándar para skeletons con entrada escalonada + shimmer.
class SkeletonCardShell extends StatelessWidget {
  const SkeletonCardShell({
    super.key,
    required this.child,
    this.index = 0,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius,
    this.wrapShimmer = true,
  });

  final Widget child;
  final int index;
  final EdgeInsetsGeometry padding;
  final double? borderRadius;
  final bool wrapShimmer;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final inner = wrapShimmer ? SkeletonShimmer(child: child) : child;
    return SkeletonStaggerItem(
      index: index,
      child: borderRadius == null
          ? WorkSurface(padding: padding, child: inner)
          : Container(
              padding: padding,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(borderRadius!),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.75),
                ),
              ),
              child: inner,
            ),
    );
  }
}

/// Skeleton fiel en proporciones y alineación a las tarjetas de factura DTE.
class SkeletonInvoiceCard extends StatelessWidget {
  const SkeletonInvoiceCard({
    super.key,
    this.index = 0,
    this.wrapShimmer = true,
    this.animate = true,
  });

  final int index;
  final bool wrapShimmer;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final inner = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBone(width: 40, height: 40, borderRadius: 10),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SkeletonBone(
                    width: index.isEven ? 215 : 185,
                    height: 15,
                    borderRadius: 5,
                  ),
                  const SkeletonBone(width: 86, height: 18, borderRadius: 999),
                ],
              ),
              const SizedBox(height: 5),
              SkeletonBone(
                width: index.isEven ? 150 : 128,
                height: 13,
                borderRadius: 5,
              ),
              const SizedBox(height: 5),
              const SkeletonBone(width: 280, height: 11, borderRadius: 5),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SkeletonBone(width: 68, height: 15, borderRadius: 5),
            SizedBox(height: 5),
            SkeletonBone(width: 76, height: 20, borderRadius: 999),
            SizedBox(height: 5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.all(6),
                  child: SkeletonBone(width: 18, height: 18, borderRadius: 5),
                ),
                Padding(
                  padding: EdgeInsets.all(6),
                  child: SkeletonBone(width: 18, height: 18, borderRadius: 5),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    if (!animate) {
      return WorkSurface(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: wrapShimmer ? SkeletonShimmer(child: inner) : inner,
      );
    }

    return SkeletonCardShell(
      index: index,
      wrapShimmer: wrapShimmer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderRadius: 12,
      child: DefaultTextStyle.merge(
        style: TextStyle(color: colors.onSurface),
        child: inner,
      ),
    );
  }
}
