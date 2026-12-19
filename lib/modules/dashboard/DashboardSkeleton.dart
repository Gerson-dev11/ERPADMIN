import 'package:flutter/material.dart';

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final border = theme.colorScheme.outlineVariant;

    return Semantics(
      label: 'Cargando ventas',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          final isMedium = constraints.maxWidth >= 560;
          return Column(
            children: [
              if (isWide)
                Row(
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      Expanded(
                        child: _SkeletonBlock(
                          height: 88,
                          surface: surface,
                          border: border,
                        ),
                      ),
                    ],
                  ],
                )
              else if (isMedium)
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _SkeletonBlock(
                            height: 88,
                            surface: surface,
                            border: border,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SkeletonBlock(
                            height: 88,
                            surface: surface,
                            border: border,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _SkeletonBlock(
                            height: 88,
                            surface: surface,
                            border: border,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SkeletonBlock(
                            height: 88,
                            surface: surface,
                            border: border,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      _SkeletonBlock(
                        height: 88,
                        surface: surface,
                        border: border,
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: 16),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _SkeletonBlock(
                        height: 310,
                        surface: surface,
                        border: border,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 4,
                      child: _SkeletonBlock(
                        height: 310,
                        surface: surface,
                        border: border,
                      ),
                    ),
                  ],
                )
              else ...[
                _SkeletonBlock(height: 300, surface: surface, border: border),
                const SizedBox(height: 14),
                _SkeletonBlock(height: 240, surface: surface, border: border),
              ],
              const SizedBox(height: 16),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _SkeletonBlock(
                        height: 220,
                        surface: surface,
                        border: border,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 4,
                      child: _SkeletonBlock(
                        height: 220,
                        surface: surface,
                        border: border,
                      ),
                    ),
                  ],
                )
              else ...[
                _SkeletonBlock(height: 200, surface: surface, border: border),
                const SizedBox(height: 14),
                _SkeletonBlock(height: 180, surface: surface, border: border),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.height,
    required this.surface,
    required this.border,
  });

  final double height;
  final Color surface;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: border.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }
}
