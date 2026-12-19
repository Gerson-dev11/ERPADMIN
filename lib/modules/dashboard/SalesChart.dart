import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/core/widgets/sandri_segmented_control.dart';
import 'package:frenzos/modules/dashboard/DashboardViewModel.dart';
import 'package:intl/intl.dart';

class SalesChart extends StatefulWidget {
  const SalesChart({
    super.key,
    required this.points,
    required this.period,
    required this.onPeriodChanged,
    required this.contextYear,
  });

  final List<DashboardChartPoint> points;
  final DashboardPeriod period;
  final ValueChanged<DashboardPeriod> onPeriodChanged;
  final int contextYear;

  @override
  State<SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<SalesChart> with TickerProviderStateMixin {
  final _currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
  final _wholeCurrency = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 0,
  );
  final _axisCurrency = NumberFormat.compactSimpleCurrency(
    locale: 'en_US',
    name: 'USD',
    decimalDigits: 1,
  );
  bool _bars = false;
  bool _breakdownExpanded = false;

  late final AnimationController _lineController;
  late final AnimationController _barController;
  late List<FlSpot> _previousSpots;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _previousSpots = widget.points
        .map((p) => FlSpot(p.x, 0))
        .toList(growable: false);
    _lineController = AnimationController(
      vsync: this,
      duration: SandriLayout.chartLineDuration,
    );
    _barController = AnimationController(
      vsync: this,
      duration: SandriLayout.chartBarDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!_initialized) {
      _initialized = true;
      if (reduceMotion) {
        _lineController.value = 1.0;
        _barController.value = 1.0;
      } else {
        _lineController.forward(from: 0);
        _barController.forward(from: 0);
      }
    } else if (reduceMotion) {
      _lineController.value = 1.0;
      _barController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant SalesChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_pointsEqual(oldWidget.points, widget.points)) {
      _previousSpots = oldWidget.points
          .map((p) => FlSpot(p.x, p.total))
          .toList(growable: false);
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (reduceMotion) {
        _lineController.value = 1.0;
        _barController.value = 1.0;
      } else {
        _lineController.forward(from: 0);
        _barController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _lineController.dispose();
    _barController.dispose();
    super.dispose();
  }

  bool _pointsEqual(
    List<DashboardChartPoint> a,
    List<DashboardChartPoint> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].x != b[i].x ||
          a[i].total != b[i].total ||
          a[i].hasData != b[i].hasData) {
        return false;
      }
    }
    return true;
  }

  void _onChartTypeChanged(Set<bool> value) {
    final nextBars = value.first;
    if (nextBars == _bars) return;
    setState(() => _bars = nextBars);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _lineController.value = 1.0;
      _barController.value = 1.0;
    } else if (nextBars) {
      _barController.forward(from: 0);
    } else {
      _lineController.forward(from: 0);
    }
  }

  String _subtitle() {
    switch (widget.period) {
      case DashboardPeriod.weekly:
        return 'Últimos 7 días';
      case DashboardPeriod.daily:
        return 'Histórico diario (${widget.points.length} registros)';
      case DashboardPeriod.annual:
        return 'Acumulado mensual ${widget.contextYear}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final spots = widget.points
        .map((p) => FlSpot(p.x, p.total))
        .toList(growable: false);
    final values = widget.points.map((p) => p.total);
    final rawMin = values.isEmpty ? 0.0 : values.reduce(math.min);
    final rawMax = values.isEmpty ? 0.0 : values.reduce(math.max);
    final minY = rawMin < 0 ? rawMin * 1.18 : 0.0;
    final maxY = rawMax <= 0 ? (rawMin < 0 ? 0.0 : 100.0) : rawMax * 1.18;
    final span = math.max(maxY - minY, 1.0);
    final interval = math.max(span / 4, 0.25);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rendimiento de ventas',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _subtitle(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 248,
                      child: SandriSegmentedControl<DashboardPeriod>(
                        filledSelection: true,
                        options: const [
                          SandriSegmentOption(
                            value: DashboardPeriod.weekly,
                            label: '7 días',
                          ),
                          SandriSegmentOption(
                            value: DashboardPeriod.daily,
                            label: 'Por día',
                          ),
                          SandriSegmentOption(
                            value: DashboardPeriod.annual,
                            label: 'Anual',
                          ),
                        ],
                        selected: widget.period,
                        onChanged: widget.onPeriodChanged,
                      ),
                    ),
                    SizedBox(
                      width: 192,
                      child: SandriSegmentedControl<bool>(
                        filledSelection: false,
                        options: const [
                          SandriSegmentOption(
                            value: false,
                            icon: Icons.show_chart_rounded,
                            label: 'Línea',
                          ),
                          SandriSegmentOption(
                            value: true,
                            icon: Icons.bar_chart_rounded,
                            label: 'Barras',
                          ),
                        ],
                        selected: _bars,
                        onChanged: (next) => _onChartTypeChanged({next}),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 220,
              child: widget.points.isEmpty
                  ? Center(
                      child: Text(
                        'Sin datos de ventas para este período',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        return AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : SandriLayout.chartSwitchDuration,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: _bars
                              ? _buildBarChart(
                                  context,
                                  colorScheme,
                                  minY,
                                  maxY,
                                  interval,
                                  constraints.maxWidth,
                                )
                              : _buildLineChart(
                                  context,
                                  colorScheme,
                                  spots,
                                  minY,
                                  maxY,
                                  interval,
                                  constraints.maxWidth,
                                ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
            InkWell(
              onTap: () =>
                  setState(() => _breakdownExpanded = !_breakdownExpanded),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.format_list_bulleted_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        switch (widget.period) {
                          DashboardPeriod.weekly => 'Ver importes por día',
                          DashboardPeriod.daily => 'Ver importes por fecha',
                          DashboardPeriod.annual => 'Ver importes por mes',
                        },
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      _breakdownExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
            if (_breakdownExpanded) ...[
              Divider(
                height: 1,
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
              if (widget.points.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Sin registros para mostrar en este período.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: widget.points.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                    itemBuilder: (context, index) {
                      final point = widget.points[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                point.tooltipTitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (point.facturas != null) ...[
                              Text(
                                '${point.facturas} ${point.facturas == 1 ? 'factura' : 'facturas'}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 14),
                            ],
                            Text(
                              point.hasData
                                  ? _currency.format(point.total)
                                  : 'Sin datos',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: point.total < 0
                                    ? colorScheme.error
                                    : colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLineChart(
    BuildContext context,
    ColorScheme colorScheme,
    List<FlSpot> spots,
    double minY,
    double maxY,
    double interval,
    double chartWidth,
  ) {
    final lineColor = colorScheme.primary;
    return AnimatedBuilder(
      key: ValueKey('line-${widget.period.name}'),
      animation: _lineController,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_lineController.value);
        final animatedSpots = List<FlSpot>.generate(spots.length, (index) {
          final target = spots[index];
          final startY = index < _previousSpots.length
              ? _previousSpots[index].y
              : 0.0;
          final currentY = startY + (target.y - startY) * t;
          return FlSpot(target.x, currentY);
        }, growable: false);

        return LineChart(
          LineChartData(
            minY: minY,
            maxY: maxY,
            gridData: _gridData(colorScheme, interval),
            borderData: FlBorderData(show: false),
            titlesData: _titlesData(colorScheme, interval, chartWidth),
            lineTouchData: LineTouchData(
              handleBuiltInTouches: true,
              touchSpotThreshold: 24,
              getTouchedSpotIndicator: (barData, spotIndexes) => spotIndexes
                  .map(
                    (_) => TouchedSpotIndicatorData(
                      FlLine(
                        color: colorScheme.primary.withValues(alpha: 0.45),
                        strokeWidth: 1.5,
                        dashArray: [4, 4],
                      ),
                      FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, barData, index) =>
                            FlDotCirclePainter(
                              radius: 5,
                              color: colorScheme.primary,
                              strokeWidth: 2,
                              strokeColor: colorScheme.surface,
                            ),
                      ),
                    ),
                  )
                  .toList(),
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => const Color(0xFF0F172A),
                tooltipBorderRadius: BorderRadius.circular(10),
                tooltipPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
                  final idx = spot.spotIndex;
                  if (idx < 0 || idx >= widget.points.length) return null;
                  return _tooltipItem(widget.points[idx]);
                }).toList(),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: animatedSpots,
                isCurved: true,
                curveSmoothness: 0.3,
                preventCurveOverShooting: true,
                color: lineColor,
                barWidth: 3,
                isStrokeCapRound: true,
                isStrokeJoinRound: true,
                dotData: FlDotData(
                  show: widget.points.length <= 16,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                        radius: 3.5,
                        color: colorScheme.surface,
                        strokeWidth: 2.2,
                        strokeColor: lineColor,
                      ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      lineColor.withValues(alpha: 0.22),
                      lineColor.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ],
          ),
          duration: Duration.zero,
        );
      },
    );
  }

  Widget _buildBarChart(
    BuildContext context,
    ColorScheme colorScheme,
    double minY,
    double maxY,
    double interval,
    double chartWidth,
  ) {
    final count = math.max(widget.points.length, 1);
    final barWidth = ((chartWidth - 64) / (count * 1.9)).clamp(6.0, 26.0);
    final barRadius = math.min(8.0, barWidth / 2);

    return AnimatedBuilder(
      key: ValueKey('bar-${widget.period.name}'),
      animation: _barController,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_barController.value);
        return BarChart(
          BarChartData(
            minY: minY,
            maxY: maxY,
            alignment: BarChartAlignment.spaceAround,
            gridData: _gridData(colorScheme, interval),
            borderData: FlBorderData(show: false),
            titlesData: _titlesData(colorScheme, interval, chartWidth),
            barTouchData: BarTouchData(
              enabled: true,
              handleBuiltInTouches: true,
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => const Color(0xFF0F172A),
                tooltipBorderRadius: BorderRadius.circular(10),
                tooltipPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  if (groupIndex < 0 || groupIndex >= widget.points.length) {
                    return null;
                  }
                  return _barTooltipItem(widget.points[groupIndex]);
                },
              ),
            ),
            barGroups: [
              for (var i = 0; i < widget.points.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      fromY: 0,
                      toY: widget.points[i].total * t,
                      width: barWidth,
                      color: widget.points[i].total < 0
                          ? colorScheme.error
                          : (widget.points[i].hasData
                                ? colorScheme.primary
                                : colorScheme.outlineVariant),
                      borderRadius: widget.points[i].total >= 0
                          ? BorderRadius.vertical(
                              top: Radius.circular(barRadius),
                            )
                          : BorderRadius.vertical(
                              bottom: Radius.circular(barRadius),
                            ),
                    ),
                  ],
                ),
            ],
          ),
          duration: Duration.zero,
        );
      },
    );
  }

  LineTooltipItem _tooltipItem(DashboardChartPoint point) {
    return LineTooltipItem(
      point.tooltipTitle,
      const TextStyle(
        color: Color(0xFFCBD5E1),
        fontWeight: FontWeight.w500,
        fontSize: 11.5,
      ),
      children: _tooltipChildren(point),
    );
  }

  BarTooltipItem _barTooltipItem(DashboardChartPoint point) {
    return BarTooltipItem(
      point.tooltipTitle,
      const TextStyle(
        color: Color(0xFFCBD5E1),
        fontWeight: FontWeight.w500,
        fontSize: 11.5,
      ),
      children: _tooltipChildren(point),
    );
  }

  List<TextSpan> _tooltipChildren(DashboardChartPoint point) {
    final children = <TextSpan>[
      TextSpan(
        text: '\n${_currency.format(point.total)}',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    ];
    if (!point.hasData) {
      children.add(
        const TextSpan(
          text: '\nSin datos confirmados',
          style: TextStyle(
            color: Color(0xFF94A3B8),
            fontWeight: FontWeight.w400,
            fontSize: 11.5,
          ),
        ),
      );
    } else if (point.facturas != null) {
      final count = point.facturas!;
      children.add(
        TextSpan(
          text: '\n$count ${count == 1 ? 'factura' : 'facturas'}',
          style: const TextStyle(
            color: Color(0xFFCBD5E1),
            fontWeight: FontWeight.w500,
            fontSize: 11.5,
          ),
        ),
      );
    }
    return children;
  }

  FlGridData _gridData(ColorScheme colorScheme, double interval) {
    return FlGridData(
      show: true,
      drawVerticalLine: false,
      horizontalInterval: interval,
      getDrawingHorizontalLine: (_) => FlLine(
        color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        strokeWidth: 1,
        dashArray: [4, 4],
      ),
    );
  }

  FlTitlesData _titlesData(
    ColorScheme colorScheme,
    double interval,
    double chartWidth,
  ) {
    final totalPoints = widget.points.length;
    final maxLabels = math.max(2, (chartWidth / 52).floor());
    final step = totalPoints <= maxLabels
        ? 1
        : (totalPoints / maxLabels).ceil();

    return FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 28,
          interval: 1,
          getTitlesWidget: (value, meta) {
            final index = value.toInt();
            if (value != index.toDouble() ||
                index < 0 ||
                index >= totalPoints) {
              return const SizedBox.shrink();
            }
            if (index % step != 0 && index != totalPoints - 1) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                widget.points[index].axisLabel,
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          },
        ),
      ),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 54,
          interval: interval,
          getTitlesWidget: (value, meta) {
            final formatted = value.abs() >= 1000
                ? _axisCurrency.format(value)
                : (value == value.roundToDouble()
                      ? _wholeCurrency.format(value)
                      : _currency.format(value));
            return Text(
              formatted,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            );
          },
        ),
      ),
    );
  }
}
