import 'package:flutter/material.dart';

import 'package:frenzos/core/widgets/app_skeleton.dart';

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cargando ventas',
      child: SkeletonShimmer(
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
                        Expanded(child: _DashboardSkeletonCard(height: 88, index: i)),
                      ],
                    ],
                  )
                else if (isMedium)
                  const Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: _DashboardSkeletonCard(height: 88, index: 0)),
                          SizedBox(width: 12),
                          Expanded(child: _DashboardSkeletonCard(height: 88, index: 1)),
                        ],
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _DashboardSkeletonCard(height: 88, index: 2)),
                          SizedBox(width: 12),
                          Expanded(child: _DashboardSkeletonCard(height: 88, index: 3)),
                        ],
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < 4; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _DashboardSkeletonCard(height: 88, index: i),
                      ],
                    ],
                  ),
                const SizedBox(height: 16),
                if (isWide)
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _DashboardSkeletonCard(height: 310, index: 4),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        flex: 4,
                        child: _DashboardSkeletonCard(height: 310, index: 5),
                      ),
                    ],
                  )
                else
                  const Column(
                    children: [
                      _DashboardSkeletonCard(height: 300, index: 4),
                      SizedBox(height: 14),
                      _DashboardSkeletonCard(height: 240, index: 5),
                    ],
                  ),
                const SizedBox(height: 16),
                if (isWide)
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _DashboardSkeletonCard(height: 220, index: 6),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        flex: 4,
                        child: _DashboardSkeletonCard(height: 220, index: 7),
                      ),
                    ],
                  )
                else
                  const Column(
                    children: [
                      _DashboardSkeletonCard(height: 200, index: 6),
                      SizedBox(height: 14),
                      _DashboardSkeletonCard(height: 180, index: 7),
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

class _DashboardSkeletonCard extends StatelessWidget {
  const _DashboardSkeletonCard({
    required this.height,
    required this.index,
  });

  final double height;
  final int index;

  @override
  Widget build(BuildContext context) {
    final isKpi = height <= 100;
    final isChart = height >= 280;
    return SkeletonCardShell(
      index: index,
      wrapShimmer: false,
      padding: const EdgeInsets.all(16),
      borderRadius: 14,
      child: SizedBox(
        height: height - 32,
        child: isKpi
            ? const Row(
                children: [
                  SkeletonBone(width: 40, height: 40, borderRadius: 10),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBone(width: 90, height: 11, borderRadius: 5),
                        SizedBox(height: 8),
                        SkeletonBone(width: 120, height: 20, borderRadius: 5),
                      ],
                    ),
                  ),
                ],
              )
            : isChart
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SkeletonBone(width: 160, height: 15, borderRadius: 5),
                          SkeletonBone(width: 96, height: 24, borderRadius: 999),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var i = 0; i < 7; i++) ...[
                              if (i > 0) const SizedBox(width: 12),
                              Expanded(
                                child: FractionallySizedBox(
                                  heightFactor: const [
                                    0.42,
                                    0.68,
                                    0.52,
                                    0.88,
                                    0.60,
                                    0.78,
                                    0.48,
                                  ][i],
                                  alignment: Alignment.bottomCenter,
                                  child: const SkeletonBone(
                                    height: double.infinity,
                                    borderRadius: 8,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SkeletonBone(width: 28, height: 10, borderRadius: 4),
                          SkeletonBone(width: 28, height: 10, borderRadius: 4),
                          SkeletonBone(width: 28, height: 10, borderRadius: 4),
                          SkeletonBone(width: 28, height: 10, borderRadius: 4),
                          SkeletonBone(width: 28, height: 10, borderRadius: 4),
                        ],
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SkeletonBone(width: 150, height: 15, borderRadius: 5),
                          SkeletonBone(width: 72, height: 20, borderRadius: 999),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(
                            3,
                            (_) => const Row(
                              children: [
                                SkeletonBone(
                                  width: 32,
                                  height: 32,
                                  borderRadius: 8,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SkeletonBone(
                                        width: 150,
                                        height: 12,
                                        borderRadius: 4,
                                      ),
                                      SizedBox(height: 5),
                                      SkeletonBone(
                                        width: 95,
                                        height: 10,
                                        borderRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                                SkeletonBone(
                                  width: 56,
                                  height: 14,
                                  borderRadius: 5,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
