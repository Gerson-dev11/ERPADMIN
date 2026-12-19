import 'package:flutter/material.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/modules/dashboard/DashboardSkeleton.dart';
import 'package:frenzos/modules/dashboard/DashboardViewModel.dart';
import 'package:frenzos/modules/dashboard/SalesChart.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

final _currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
final _number = NumberFormat.decimalPattern('en_US');

String _money(double? value) => value == null ? '—' : _currency.format(value);

class DashboardModule extends StatefulWidget {
  const DashboardModule({super.key, this.active = true});

  final bool active;

  @override
  State<DashboardModule> createState() => _DashboardModuleState();
}

class _DashboardModuleState extends State<DashboardModule> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reloadData();
    });
  }

  @override
  void didUpdateWidget(covariant DashboardModule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.active) {
          context.read<DashboardViewModel>().cargarDashboard();
        }
      });
    }
  }

  Future<void> _reloadData() async {
    await context.read<DashboardViewModel>().cargarDashboard();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DashboardViewModel>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final criticos = vm.productosCriticosCount ?? 0;

    return RefreshIndicator(
      onRefresh: _reloadData,
      color: colorScheme.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Resumen financiero y operativo',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              _DashboardRefreshButton(
                isLoading: vm.isLoading,
                onPressed: vm.isLoading ? null : _reloadData,
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: vm.hasError
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer.withValues(
                          alpha: 0.45,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.error.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: colorScheme.error,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              vm.hasData
                                  ? 'Error al actualizar'
                                  : 'No se pudieron cargar los datos. Vuelve a intentarlo con el botón Actualizar.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          if (!vm.hasData && !vm.hasError) const DashboardSkeleton(),
          if (vm.hasData) ...[
            _KpiRow(
              cards: [
                _KpiCard(
                  title: 'Ventas de hoy',
                  value: _money(vm.ventasHoy),
                  icon: Icons.today_rounded,
                  accentColor: colorScheme.primary,
                ),
                _KpiCard(
                  title: 'Ventas del mes',
                  value: _money(vm.ventasMes),
                  icon: Icons.calendar_month_rounded,
                  accentColor: colorScheme.primary,
                ),
                _KpiCard(
                  title: 'Ventas del año',
                  value: _money(vm.ventasAnio),
                  icon: Icons.trending_up_rounded,
                  accentColor: colorScheme.primary,
                ),
                _KpiCard(
                  title: 'Stock crítico',
                  value: vm.productosCriticosCount == null
                      ? '—'
                      : _number.format(criticos),
                  icon: Icons.inventory_2_outlined,
                  accentColor: criticos > 0
                      ? colorScheme.error
                      : colorScheme.primary,
                  highlightError: criticos > 0,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _DashboardSplitRow(
              left: SalesChart(
                points: vm.activeChartPoints,
                period: vm.selectedPeriod,
                onPeriodChanged: vm.selectPeriod,
                contextYear: vm.contextYear,
              ),
              right: _TopProductsCard(
                products: vm.activeProductRanking,
                period: vm.selectedPeriod,
                contextYear: vm.contextYear,
                contextMonth: vm.contextMonth,
              ),
            ),
            const SizedBox(height: 12),
            _DashboardSplitRow(
              left: _RecentSalesCard(
                sales: vm.ventasRecientes ?? vm.ultimasVentas,
              ),
              right: _StockAlertsCard(
                alerts: vm.alertasStock,
                totalCritical: vm.productosCriticosCount,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= 900) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }
        if (width >= 540) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[3]),
                ],
              ),
            ],
          );
        }
        return Column(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              cards[i],
            ],
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.highlightError = false,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;
  final bool highlightError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final iconBg = highlightError
        ? colorScheme.errorContainer.withValues(alpha: 0.7)
        : colorScheme.primaryContainer.withValues(alpha: 0.65);

    return Container(
      constraints: const BoxConstraints(minHeight: 86),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: highlightError
                        ? colorScheme.error
                        : colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    letterSpacing: -0.4,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardSplitRow extends StatelessWidget {
  const _DashboardSplitRow({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: left),
              const SizedBox(width: 14),
              Expanded(flex: 4, child: right),
            ],
          );
        }
        return Column(
          children: [
            left,
            const SizedBox(height: 14),
            right,
          ],
        );
      },
    );
  }
}

class _TopProductsCard extends StatelessWidget {
  const _TopProductsCard({
    required this.products,
    required this.period,
    required this.contextYear,
    required this.contextMonth,
  });

  final List<Map<String, dynamic>>? products;
  final DashboardPeriod period;
  final int contextYear;
  final int contextMonth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isAnnual = period == DashboardPeriod.annual;
    final periodBadge = isAnnual
        ? 'Anual — $contextYear'
        : 'Mensual — ${DashboardViewModel.monthName(contextMonth)} $contextYear';

    final items = (products ?? const <Map<String, dynamic>>[]).take(5).toList();
    double maxQty = 0;
    for (final item in items) {
      final qty =
          double.tryParse((item['cantidad'] ?? item['unidades'])?.toString() ?? '') ??
          0;
      if (qty > maxQty) maxQty = qty;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Productos más vendidos',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    periodBadge,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (products == null)
              _EmptyProductsState(
                title: 'Información no disponible',
                description: isAnnual
                    ? 'El ranking anual no fue devuelto por el servidor.'
                    : 'El ranking mensual no fue devuelto por el servidor.',
              )
            else if (items.isEmpty)
              _EmptyProductsState(
                title: 'Sin ventas de productos',
                description: isAnnual
                    ? 'No se registran productos vendidos en $contextYear.'
                    : 'No se registran productos vendidos en ${DashboardViewModel.monthName(contextMonth).toLowerCase()} de $contextYear.',
              )
            else
              Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _AnimatedProductBarRow(
                      key: ValueKey(
                        '${isAnnual ? 'anual' : 'mensual'}-$i-${items[i]['descripcion'] ?? items[i]['nombre']}',
                      ),
                      index: i,
                      description:
                          (items[i]['descripcion'] ?? items[i]['nombre'])
                              ?.toString() ??
                          'Producto',
                      quantity:
                          double.tryParse(
                            (items[i]['cantidad'] ?? items[i]['unidades'])
                                    ?.toString() ??
                                '',
                          ) ??
                          0,
                      maxQuantity: maxQty > 0 ? maxQty : 1,
                      totalAmount: double.tryParse(
                        items[i]['total']?.toString() ?? '',
                      ),
                      periodLabel: periodBadge,
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyProductsState extends StatelessWidget {
  const _EmptyProductsState({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return SizedBox(
      height: 196,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                color: colorScheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedProductBarRow extends StatelessWidget {
  const _AnimatedProductBarRow({
    super.key,
    required this.index,
    required this.description,
    required this.quantity,
    required this.maxQuantity,
    required this.totalAmount,
    required this.periodLabel,
  });

  final int index;
  final String description;
  final double quantity;
  final double maxQuantity;
  final double? totalAmount;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final ratio = (quantity / maxQuantity).clamp(0.0, 1.0);
    final qtyText = quantity == quantity.roundToDouble()
        ? _number.format(quantity.toInt())
        : _number.format(quantity);
    final tooltipText =
        '$description\n$qtyText unidades • ${_money(totalAmount)}\n$periodLabel';

    return Tooltip(
      message: tooltipText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$qtyText u.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 9,
              width: double.infinity,
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: ratio),
                duration: reduceMotion
                    ? Duration.zero
                    : Duration(milliseconds: 650 + (index * 45)),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentSalesCard extends StatelessWidget {
  const _RecentSalesCard({required this.sales});

  final List<Map<String, dynamic>> sales;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Últimas ventas',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            if (sales.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'Sin ventas recientes registradas.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < sales.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.55,
                        ),
                      ),
                    _RecentSaleRow(sale: sales[i]),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RecentSaleRow extends StatelessWidget {
  const _RecentSaleRow({required this.sale});

  final Map<String, dynamic> sale;

  Color _statusColor(String status, ColorScheme colorScheme) {
    final normalized = status.toUpperCase();
    if (normalized.contains('APROB') || normalized.contains('PROCES')) {
      return const Color(0xFF087A55);
    }
    if (normalized.contains('RECHAZ') ||
        normalized.contains('ANUL') ||
        normalized.contains('ERR')) {
      return colorScheme.error;
    }
    return colorScheme.primary;
  }

  String _formatDate(Object? raw) {
    final parsed = DateTime.tryParse(raw?.toString() ?? '');
    if (parsed == null) return '—';
    return DateFormat('dd/MM/yyyy HH:mm').format(parsed.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tipo = (sale['tipo_dte'] ?? sale['tipoDte'])?.toString() ?? 'DTE';
    final control =
        (sale['numero_control'] ?? sale['numeroControl'])?.toString() ?? '—';
    final receptor = sale['receptor']?.toString();
    final estado = sale['estado']?.toString() ?? 'PENDIENTE';
    final total = double.tryParse(
      (sale['total_pagar'] ?? sale['totalPagar'])?.toString() ?? '',
    );
    final fecha = _formatDate(sale['fecha']);

    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(8),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tooltip(
                    message: control,
                    child: Text(
                      '$tipo • $control',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (receptor != null && receptor.isNotEmpty) receptor,
                      fecha,
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppStatusBadge(
              label: estado,
              color: _statusColor(estado, colorScheme),
            ),
            const SizedBox(width: 10),
            Text(
              _money(total),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockAlertsCard extends StatelessWidget {
  const _StockAlertsCard({required this.alerts, required this.totalCritical});

  final List<Map<String, dynamic>> alerts;
  final int? totalCritical;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final badgeCount = totalCritical ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Alertas de stock',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (totalCritical != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeCount > 0
                          ? colorScheme.errorContainer
                          : colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _number.format(badgeCount),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badgeCount > 0
                            ? colorScheme.error
                            : colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (alerts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'Sin productos en estado crítico.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < alerts.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.55,
                        ),
                      ),
                    _StockAlertRow(alert: alerts[i]),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StockAlertRow extends StatelessWidget {
  const _StockAlertRow({required this.alert});

  final Map<String, dynamic> alert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final nombre = alert['nombre']?.toString() ?? 'Producto';
    final sku = alert['sku']?.toString() ?? '—';
    final stock = int.tryParse(alert['stock']?.toString() ?? '');
    final isZeroOrNeg = stock != null && stock <= 0;

    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: colorScheme.error,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'SKU: $sku',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            stock == null ? '—' : '${_number.format(stock)} u.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: isZeroOrNeg ? colorScheme.error : colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardRefreshButton extends StatelessWidget {
  const _DashboardRefreshButton({
    required this.isLoading,
    required this.onPressed,
  });

  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Actualizar dashboard',
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              )
            : const Icon(Icons.refresh_rounded, size: 18),
        label: Text(isLoading ? 'Actualizando...' : 'Actualizar'),
      ),
    );
  }
}
