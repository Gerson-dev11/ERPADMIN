import 'package:flutter/material.dart';
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';
import 'package:intl/intl.dart';

typedef DailyBookTabInfo = ({String code, String label});

/// Filter options for MH document status in [DailyBookHeader].
enum BillingStatusFilter {
  all('Todos'),
  approved('Aprobados'),
  sentToRecipient('Enviados a receptor'),
  returned('Retornados'),
  incident('Anulados / Rechazados');

  const BillingStatusFilter(this.label);
  final String label;
}

/// Azia-inspired desktop header for billing history:
/// 1) Clean underline-tab sub-bar + date range, status dropdown, search & primary button.
/// 2) Compact 4-card KPI strip with solid 38px circular icons.
class DailyBookHeader extends StatelessWidget {
  const DailyBookHeader({
    super.key,
    required this.tabs,
    required this.selectedTab,
    required this.counts,
    required this.onSelectTab,
    required this.searchController,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.startDate,
    required this.endDate,
    required this.hasDateFilter,
    required this.onPickStartDate,
    required this.onPickEndDate,
    required this.onClearDates,
    required this.isBusy,
    required this.onRefresh,
    required this.returnedCount,
    required this.totalAmount,
    required this.statusFilter,
    required this.onStatusFilterChanged,
    this.totalDocs = 0,
    this.approvedCount = 0,
    this.incidentCount = 0,
  });

  final List<DailyBookTabInfo> tabs;
  final int selectedTab;
  final List<int?> counts;
  final ValueChanged<int> onSelectTab;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchSubmitted;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool hasDateFilter;
  final VoidCallback onPickStartDate;
  final VoidCallback onPickEndDate;
  final VoidCallback onClearDates;
  final bool isBusy;
  final VoidCallback onRefresh;
  final int totalDocs;
  final int approvedCount;
  final int returnedCount;
  final int incidentCount;
  final double totalAmount;
  final BillingStatusFilter statusFilter;
  final ValueChanged<BillingStatusFilter> onStatusFilterChanged;

  String _editorialDate(DateTime date) {
    const months = [
      'ENE',
      'FEB',
      'MAR',
      'ABR',
      'MAY',
      'JUN',
      'JUL',
      'AGO',
      'SEP',
      'OCT',
      'NOV',
      'DIC',
    ];
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final formattedTotal = NumberFormat.currency(
      locale: 'en_US',
      symbol: r'$',
    ).format(totalAmount);

    final issuesTotal = returnedCount + incidentCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Sub-barra de navegación con tabs de línea inferior + controles a la derecha
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.all(Radius.circular(10)),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 14, 0),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 960;
                    final tabStrip = SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (index, type) in tabs.indexed)
                            _AziaUnderlineTab(
                              label: type.label,
                              count: counts[index],
                              selected: index == selectedTab,
                              onTap: () => onSelectTab(index),
                            ),
                        ],
                      ),
                    );

                    final controls = Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 165,
                            maxWidth: 220,
                          ),
                          child: SizedBox(
                            height: 36,
                            child: TextField(
                              controller: searchController,
                              onChanged: onSearchChanged,
                              onSubmitted: (_) => onSearchSubmitted(),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: colors.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Cliente, control o UUID',
                                hintStyle: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  size: 17,
                                  color: colors.onSurfaceVariant,
                                ),
                                suffixIcon: searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 15,
                                        ),
                                        onPressed: () {
                                          searchController.clear();
                                          onSearchChanged('');
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: colors.surfaceContainerLow,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        _StatusDropdown(
                          value: statusFilter,
                          returnedCount: returnedCount,
                          onChanged: onStatusFilterChanged,
                        ),
                        _FilterPillButton(
                          icon: Icons.calendar_today_outlined,
                          label: startDate == null
                              ? 'Desde'
                              : _editorialDate(startDate!),
                          active: startDate != null,
                          onTap: onPickStartDate,
                        ),
                        if (startDate != null && endDate != null)
                          Text(
                            '→',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        _FilterPillButton(
                          icon: Icons.event_outlined,
                          label: endDate == null
                              ? 'Hasta'
                              : _editorialDate(endDate!),
                          active: endDate != null,
                          onTap: onPickEndDate,
                        ),
                        if (hasDateFilter)
                          Tooltip(
                            message: 'Quitar filtro de fechas',
                            child: InkWell(
                              onTap: onClearDates,
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: 34,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        SizedBox(
                          height: 36,
                          child: FilledButton.icon(
                            onPressed: isBusy ? null : onRefresh,
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.primary,
                              foregroundColor: colors.onPrimary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: isBusy
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text(
                              'Actualizar',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          tabStrip,
                          const SizedBox(width: 16),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: controls,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        tabStrip,
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.outlineVariant.withValues(alpha: 0.65),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: controls,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 2. Fila de 4 métricas compactas estilo Azia con ícono circular sólido de 38px
        LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final cols = maxW >= 920
                ? 4
                : maxW >= 540
                ? 2
                : 1;
            const gap = 10.0;
            final cardWidth = (maxW - gap * (cols - 1)) / cols;
            final issueTarget = returnedCount > 0 && incidentCount == 0
                ? BillingStatusFilter.returned
                : statusFilter == BillingStatusFilter.incident &&
                      returnedCount > 0
                ? BillingStatusFilter.returned
                : BillingStatusFilter.incident;

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                _AziaKpiCard(
                  width: cardWidth,
                  icon: Icons.payments_outlined,
                  iconColor: const Color(0xFF12589D),
                  label: 'Ventas netas',
                  value: formattedTotal,
                  badgeText: 'Neto',
                  badgeBg: const Color(0xFFECFDF5),
                  badgeFg: const Color(0xFF059669),
                  selected: false,
                  onTap: null,
                ),
                _AziaKpiCard(
                  width: cardWidth,
                  icon: Icons.description_outlined,
                  iconColor: const Color(0xFF0EA5E9),
                  label: 'Documentos',
                  value: '$totalDocs',
                  badgeText: 'Ver todos',
                  badgeBg: const Color(0xFFF0F9FF),
                  badgeFg: const Color(0xFF0284C7),
                  selected: statusFilter == BillingStatusFilter.all,
                  onTap: () => onStatusFilterChanged(BillingStatusFilter.all),
                ),
                _AziaKpiCard(
                  width: cardWidth,
                  icon: Icons.check_circle_outline_rounded,
                  iconColor: const Color(0xFF10B981),
                  label: 'Aprobados',
                  value: '$approvedCount',
                  badgeText: totalDocs > 0
                      ? '${((approvedCount / totalDocs) * 100).round()}%'
                      : '0%',
                  badgeBg: const Color(0xFFECFDF5),
                  badgeFg: const Color(0xFF059669),
                  selected: statusFilter == BillingStatusFilter.approved,
                  onTap: () => onStatusFilterChanged(
                    statusFilter == BillingStatusFilter.approved
                        ? BillingStatusFilter.all
                        : BillingStatusFilter.approved,
                  ),
                ),
                _AziaKpiCard(
                  width: cardWidth,
                  icon: Icons.warning_amber_rounded,
                  iconColor: const Color(0xFFEC4899),
                  label: 'Incidencias / Retornos',
                  value: '$issuesTotal',
                  badgeText: returnedCount > 0
                      ? '$returnedCount ret.'
                      : 'Revisar',
                  badgeBg: const Color(0xFFFDF2F8),
                  badgeFg: const Color(0xFFDB2777),
                  selected:
                      statusFilter == BillingStatusFilter.returned ||
                      statusFilter == BillingStatusFilter.incident,
                  onTap: () => onStatusFilterChanged(
                    (statusFilter == BillingStatusFilter.returned ||
                            statusFilter == BillingStatusFilter.incident)
                        ? BillingStatusFilter.all
                        : issueTarget,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AziaUnderlineTab extends StatelessWidget {
  const _AziaUnderlineTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 11),
        margin: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? colors.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? colors.onSurface : colors.onSurfaceVariant,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? colors.primary.withValues(alpha: 0.14)
                      : colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AziaKpiCard extends StatelessWidget {
  const _AziaKpiCard({
    required this.width,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.badgeText,
    required this.badgeBg,
    required this.badgeFg,
    required this.selected,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String badgeText;
  final Color badgeBg;
  final Color badgeFg;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: width,
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected ? iconColor : colors.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 19, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: badgeFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: card,
      ),
    );
  }
}

class _StatusDropdown extends StatelessWidget {
  const _StatusDropdown({
    required this.value,
    required this.returnedCount,
    required this.onChanged,
  });

  final BillingStatusFilter value;
  final int returnedCount;
  final ValueChanged<BillingStatusFilter> onChanged;

  String _labelFor(BillingStatusFilter filter) {
    if (filter == BillingStatusFilter.returned && returnedCount > 0) {
      return '${filter.label} ($returnedCount)';
    }
    return filter.label;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 196,
      child: SandriDropdownSelector<BillingStatusFilter>(
        height: 36,
        radius: 9,
        selectedValue: value,
        leadingIcon: Icons.filter_list_rounded,
        options: [
          for (final filter in BillingStatusFilter.values)
            SandriDropdownOption(
              value: filter,
              label: filter == BillingStatusFilter.all
                  ? 'Estado: Todos'
                  : _labelFor(filter),
            ),
        ],
        onSelected: onChanged,
      ),
    );
  }
}

class _FilterPillButton extends StatelessWidget {
  const _FilterPillButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: active
              ? colors.primary.withValues(alpha: 0.12)
              : colors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: active ? colors.primary : colors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
