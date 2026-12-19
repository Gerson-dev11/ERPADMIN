import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_api.dart';

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _list(dynamic value) => value is List
    ? value
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList()
    : <Map<String, dynamic>>[];

num _num(dynamic value) => num.tryParse(value?.toString() ?? '') ?? 0;

String _tipoLabel(String tipo) => switch (tipo) {
  '01' => 'Factura consumidor final',
  '03' => 'Crédito fiscal',
  '05' => 'Nota de crédito',
  '06' => 'Nota de débito',
  '14' => 'Factura sujeto excluido',
  '18' => 'Retorno',
  '100' => 'Documento sujeto excluido',
  _ => 'DTE $tipo',
};

class MegaadminPanelPage extends StatefulWidget {
  const MegaadminPanelPage({super.key, this.active = true});

  final bool active;

  @override
  State<MegaadminPanelPage> createState() => _MegaadminPanelPageState();
}

class _MegaadminPanelPageState extends State<MegaadminPanelPage> {
  final _currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
  final _number = NumberFormat.decimalPattern('en_US');
  final _date = DateFormat('dd/MM/yyyy');

  DateTime? _desde;
  DateTime? _hasta;
  int? _empresaId;
  int _requestId = 0;
  bool _ready = false;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final empresaId = context.watch<AuthController>().megaadminEmpresaId;
    if (!_ready || empresaId != _empresaId) {
      _ready = true;
      _empresaId = empresaId;
      _requestId++;
      _loading = true;
      _error = null;
      _data = null;
      unawaited(_fetch(empresaId, _requestId));
    }
  }

  Future<void> _fetch(int? empresaId, int requestId) async {
    try {
      final data = await megaadminGetMap('panel', {
        'empresaId': empresaId,
        'desde': megaadminIsoDate(_desde),
        'hasta': megaadminIsoDate(_hasta),
      });
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _data = data;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = megaadminError(error);
        _loading = false;
      });
    }
  }

  void _reload() {
    _requestId++;
    setState(() {
      _loading = true;
      _error = null;
    });
    unawaited(_fetch(_empresaId, _requestId));
  }

  Future<void> _pickFecha({required bool desde}) async {
    final now = DateTime.now();
    final lastDate = DateTime(now.year + 1, 12, 31);
    final initial = (desde ? _desde : _hasta) ?? now;
    final firstDate = DateTime(2000, 1, 1);
    final safeInitial = initial.isBefore(firstDate)
        ? firstDate
        : (initial.isAfter(lastDate) ? lastDate : initial);
    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: desde ? 'Seleccionar fecha desde' : 'Seleccionar fecha hasta',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (desde) {
        _desde = picked;
        if (_hasta != null && picked.isAfter(_hasta!)) _hasta = null;
      } else {
        _hasta = picked;
        if (_desde != null && picked.isBefore(_desde!)) _desde = null;
      }
    });
    _reload();
  }

  void _clearFechas() {
    setState(() {
      _desde = null;
      _hasta = null;
    });
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final selected = auth.megaadminEmpresaSeleccionada;
    final scope = selected == null
        ? 'Todas las empresas'
        : selected['nombre'].toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WorkSurface(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.filter_alt_outlined, size: 18),
                  const SizedBox(width: 6),
                  Text('Ámbito: '),
                  Text(
                    scope,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () => _pickFecha(desde: true),
                icon: const Icon(Icons.event_outlined, size: 17),
                label: Text(_desde == null ? 'Desde' : _date.format(_desde!)),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickFecha(desde: false),
                icon: const Icon(Icons.event_outlined, size: 17),
                label: Text(_hasta == null ? 'Hasta' : _date.format(_hasta!)),
              ),
              if (_desde != null || _hasta != null)
                TextButton.icon(
                  onPressed: _clearFechas,
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: const Text('Limpiar fechas'),
                ),
              IconButton(
                tooltip: 'Actualizar panel megaadmin',
                onPressed: _loading ? null : _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(child: _buildBody(context, selectedId: auth.megaadminEmpresaId)),
      ],
    );
  }

  Widget _buildBody(BuildContext context, {required int? selectedId}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (_error != null && _data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.error),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _reload,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    final data = _data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final resumen = _map(data['resumen']);
    final totales = _map(resumen['totales']);
    final porTipo = _list(resumen['porTipo']);
    final porEstado = _list(resumen['porEstado']);
    final empresas = _list(data['empresas']);
    final auth = context.watch<AuthController>();
    final empresaCount =
        auth.megaadminEmpresas.isNotEmpty
            ? auth.megaadminEmpresas.length
            : empresas.length;

    return RefreshIndicator(
      onRefresh: () async {
        _reload();
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          if (_error != null) ...[
            Text(
              'No se pudo actualizar: $_error',
              style: TextStyle(color: colors.error, fontSize: 12.5),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  'Resumen consolidado del ámbito seleccionado',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth >= 980
                  ? 3
                  : constraints.maxWidth >= 560
                  ? 2
                  : 1;
              final width = (constraints.maxWidth - (count - 1) * 12) / count;
              final metrics = [
                (
                  'Documentos',
                  _number.format(_num(totales['documentos'])),
                  Icons.receipt_long_outlined,
                ),
                (
                  'Importe',
                  _currency.format(_num(totales['importe'])),
                  Icons.attach_money_rounded,
                ),
                (
                  'Gravada',
                  _currency.format(_num(totales['gravada'])),
                  Icons.account_balance_wallet_outlined,
                ),
                (
                  'IVA',
                  _currency.format(_num(totales['iva'])),
                  Icons.percent_rounded,
                ),
                (
                  'Usuarios',
                  _number.format(_num(totales['usuarios'])),
                  Icons.people_outline_rounded,
                ),
                (
                  'No aprobados',
                  _number.format(_num(totales['noAprobados'])),
                  Icons.error_outline_rounded,
                ),
              ];
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final (index, metric) in metrics.indexed)
                    SizedBox(
                      width: width,
                      child: _PanelMetricCard(
                        label: metric.$1,
                        value: metric.$2,
                        icon: metric.$3,
                        prominent: index == 1,
                        companyCount: index == 0 ? empresaCount : null,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Text(
            'Empresas',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Toca una empresa para filtrar el panel',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          if (empresas.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text('Sin empresas registradas.')),
            )
          else
            for (final empresa in empresas) ...[
              _CompanySummaryCard(
                empresa: empresa,
                selected:
                    int.tryParse(empresa['id'].toString()) == selectedId,
                currency: _currency,
                number: _number,
                onTap: () => context.read<AuthController>()
                    .selectMegaadminEmpresa(
                      int.tryParse(empresa['id'].toString()),
                    ),
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 780;
              final tipoCard = _DistributionCard(
                title: 'Por tipo de documento',
                icon: Icons.pie_chart_outline_rounded,
                rows: [
                  for (final row in porTipo)
                    (
                      label: _tipoLabel(row['tipo'].toString()),
                      value: _currency.format(_num(row['importe'])),
                      detail:
                          '${_number.format(_num(row['documentos']))} docs · Gravada ${_currency.format(_num(row['gravada']))} · IVA ${_currency.format(_num(row['iva']))}',
                      weight: _num(row['importe']).toDouble(),
                    ),
                ],
                emptyLabel: 'Sin documentos aprobados en el período.',
              );
              final estadoCard = _DistributionCard(
                title: 'Por estado',
                icon: Icons.fact_check_outlined,
                rows: [
                  for (final row in porEstado)
                    (
                      label: row['estado'].toString(),
                      value: _number.format(_num(row['documentos'])),
                      detail:
                          'Importe ${_currency.format(_num(row['importe']))}',
                      weight: _num(row['documentos']).toDouble(),
                    ),
                ],
                emptyLabel: 'Sin documentos en el período.',
              );
              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [tipoCard, const SizedBox(height: 12), estadoCard],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: tipoCard),
                  const SizedBox(width: 12),
                  Expanded(child: estadoCard),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PanelMetricCard extends StatelessWidget {
  const _PanelMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.prominent = false,
    this.companyCount,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool prominent;
  final int? companyCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return WorkSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: prominent ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (companyCount != null)
                Text(
                  '$companyCount empresas',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: prominent ? colors.primary : colors.onSurface,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanySummaryCard extends StatefulWidget {
  const _CompanySummaryCard({
    required this.empresa,
    required this.selected,
    required this.currency,
    required this.number,
    required this.onTap,
  });

  final Map<String, dynamic> empresa;
  final bool selected;
  final NumberFormat currency;
  final NumberFormat number;
  final VoidCallback onTap;

  @override
  State<_CompanySummaryCard> createState() => _CompanySummaryCardState();
}

class _CompanySummaryCardState extends State<_CompanySummaryCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final empresa = widget.empresa;
    final activa = empresa['activa'] == true;
    final estado = (empresa['estado_configuracion'] ?? '').toString();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.selected
                  ? colors.primary
                  : colors.outlineVariant.withValues(
                      alpha: _hovered ? 1.0 : 0.65,
                    ),
              width: widget.selected ? 1.8 : 1.0,
            ),
            color: widget.selected
                ? colors.primaryContainer.withValues(alpha: 0.25)
                : colors.surface,
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      empresa['nombre']?.toString() ?? 'Empresa',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _MiniBadge(
                    label: activa ? 'Activa' : 'Inactiva',
                    color: activa ? const Color(0xFF087A55) : colors.error,
                  ),
                  if (estado.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    _MiniBadge(
                      label: estado,
                      color: estado == 'ACTIVA'
                          ? const Color(0xFF087A55)
                          : const Color(0xFFD97706),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'ID ${empresa['id']} · ${empresa['esquema']} · ${widget.number.format(_num(empresa['usuarios']))} usuarios',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _InlineStat(
                    label: 'Documentos',
                    value: widget.number.format(_num(empresa['documentos'])),
                  ),
                  _InlineStat(
                    label: 'Importe',
                    value: widget.currency.format(_num(empresa['importe'])),
                  ),
                  _InlineStat(
                    label: 'No aprobados',
                    value: widget.number.format(_num(empresa['noAprobados'])),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({
    required this.title,
    required this.icon,
    required this.rows,
    required this.emptyLabel,
  });

  final String title;
  final IconData icon;
  final List<({String label, String value, String detail, double weight})>
  rows;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    double maxWeight = 0;
    for (final row in rows) {
      if (row.weight > maxWeight) maxWeight = row.weight;
    }
    return WorkSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                emptyLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final row in rows) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    row.value,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                row.detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (maxWeight > 0) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 5,
                    value: (row.weight / maxWeight).clamp(0.0, 1.0),
                    backgroundColor: colors.surfaceContainerHighest,
                  ),
                ),
              ],
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}
