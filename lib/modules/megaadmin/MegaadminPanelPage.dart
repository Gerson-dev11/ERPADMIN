import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_api.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_ui.dart';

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
  '01' => 'Factura consumidor final (01)',
  '03' => 'Crédito fiscal (03)',
  '05' => 'Nota de crédito (05)',
  '06' => 'Nota de débito (06)',
  '14' => 'Factura sujeto excluido (14)',
  '18' => 'Retorno (18)',
  '100' => 'Invalidación (100)',
  _ => 'DTE ($tipo)',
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
  String _ambiente = '01';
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
        'ambiente': _ambiente,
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

  void _setAmbiente(String next) {
    if (next == _ambiente) return;
    setState(() => _ambiente = next);
    _reload();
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

  String _dateRangeLabel() {
    if (_desde == null && _hasta == null) return 'Desde - Hasta';
    final d = _desde == null ? '...' : _date.format(_desde!);
    final h = _hasta == null ? '...' : _date.format(_hasta!);
    return '$d - $h';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final selected = auth.megaadminEmpresaSeleccionada;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MegaadminPageHeader(
          title: 'Resumen general',
          subtitle: selected == null
              ? 'Vista general y actividad del negocio'
              : 'Vista filtrada: ${selected['nombre']}',
          actions: [
            if (selected != null)
              MegaadminOutlinedButton(
                label: 'Ver todas',
                icon: Icons.filter_alt_off_outlined,
                onPressed: () => auth.selectMegaadminEmpresa(null),
              ),
            MegaadminOutlinedButton(
              label: 'Actualizar',
              icon: Icons.refresh_rounded,
              onPressed: _loading ? null : _reload,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _AmbienteSegmentBar(
              value: _ambiente,
              onChanged: _setAmbiente,
            ),
            MegaadminDateRangeButton(
              label: _dateRangeLabel(),
              hasValue: _desde != null || _hasta != null,
              onPickDesde: () => _pickFecha(desde: true),
              onPickHasta: () => _pickFecha(desde: false),
              onClear: _clearFechas,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(child: _buildBody(context, selectedId: auth.megaadminEmpresaId)),
      ],
    );
  }

  Widget _buildPanelSkeleton() {
    return SkeletonShimmer(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 900 ? 5 : 2;
                const spacing = 10.0;
                final itemWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: List.generate(
                    5,
                    (i) => SizedBox(
                      width: itemWidth,
                      child: SkeletonStaggerItem(
                        index: i,
                        child: const MegaadminPanelSurface(
                          padding: EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBone(width: 96, height: 11),
                              SizedBox(height: 10),
                              SkeletonBone(width: 120, height: 22, borderRadius: 5),
                              SizedBox(height: 6),
                              SkeletonBone(width: 100, height: 10),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 980;
                const leftCard = SkeletonStaggerItem(
                  index: 5,
                  child: MegaadminPanelSurface(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBone(width: 160, height: 14),
                        SizedBox(height: 14),
                        SkeletonBone(height: 44, borderRadius: 6),
                        SizedBox(height: 10),
                        SkeletonBone(height: 44, borderRadius: 6),
                      ],
                    ),
                  ),
                );
                const rightCol = Column(
                  children: [
                    SkeletonStaggerItem(
                      index: 6,
                      child: MegaadminPanelSurface(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBone(width: 160, height: 14),
                            SizedBox(height: 14),
                            SkeletonBone(height: 14),
                            SizedBox(height: 6),
                            SkeletonBone(height: 5, borderRadius: 99),
                            SizedBox(height: 14),
                            SkeletonBone(height: 14),
                            SizedBox(height: 6),
                            SkeletonBone(height: 5, borderRadius: 99),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    SkeletonStaggerItem(
                      index: 7,
                      child: MegaadminPanelSurface(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBone(width: 140, height: 14),
                            SizedBox(height: 14),
                            SkeletonBone(height: 12),
                            SizedBox(height: 6),
                            SkeletonBone(height: 6, borderRadius: 99),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
                if (!wide) {
                  return const Column(
                    children: [
                      leftCard,
                      SizedBox(height: 12),
                      rightCol,
                    ],
                  );
                }
                return const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: leftCard),
                    SizedBox(width: 12),
                    Expanded(flex: 4, child: rightCol),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, {required int? selectedId}) {
    final p = MegaadminPalette.of(context);
    if (_error != null && _data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.red, fontSize: 13),
            ),
            const SizedBox(height: 10),
            MegaadminOutlinedButton(label: 'Reintentar', onPressed: _reload),
          ],
        ),
      );
    }
    final data = _data;
    if (data == null) return _buildPanelSkeleton();

    final resumen = _map(data['resumen']);
    final totales = _map(resumen['totales']);
    final porTipo = _list(resumen['porTipo']);
    final totalesGenerales = _map(data['totalesGenerales']);
    final totalGeneralImporte = _num(totalesGenerales['importe']).toDouble();
    final empresas = _list(data['empresas'])
      ..sort((a, b) {
        final cmp = _num(b['importe']).compareTo(_num(a['importe']));
        if (cmp != 0) return cmp;
        return _num(b['documentos']).compareTo(_num(a['documentos']));
      });

    final auth = context.watch<AuthController>();
    final empresaCount = auth.megaadminEmpresas.isNotEmpty
        ? auth.megaadminEmpresas.length
        : empresas.length;
    final empresasActivas = empresas.where((e) => e['activa'] == true).length;
    final empresasPendientes = empresas.where((e) {
      final cfg = (e['estadoConfiguracion'] ?? e['estado_configuracion'] ?? '')
          .toString()
          .toUpperCase();
      return cfg != 'ACTIVA';
    }).length;

    final importeTotal = _num(totales['importe']).toDouble();
    final gravadaTotal = _num(totales['gravada']).toDouble();
    final ivaTotal = _num(totales['iva']).toDouble();
    final docsAprobados = _num(totales['documentos']).toDouble();
    final docsNoAprobados = _num(totales['noAprobados']).toDouble();
    final totalEmitidos = docsAprobados + docsNoAprobados;
    final tasaAprobacion = totalEmitidos > 0 ? (docsAprobados / totalEmitidos) : 0.0;
    final usuariosTotal = _num(totales['usuarios']).toInt();
    final ivaPct = gravadaTotal > 0 ? (ivaTotal / gravadaTotal * 100) : 0.0;

    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 1020;
          final kpiCols = constraints.maxWidth >= 1020
              ? 5
              : constraints.maxWidth >= 680
                  ? 3
                  : 2;
          const kpiGap = 10.0;
          final kpiWidth = (constraints.maxWidth - (kpiCols - 1) * kpiGap) / kpiCols;

          final kpis = [
            (
              label: 'Importe total',
              value: '${_currency.format(importeTotal)} USD',
              sub: '${_number.format(docsAprobados)} documentos procesados',
            ),
            (
              label: 'Monto Gravado',
              value: '${_currency.format(gravadaTotal)} USD',
              sub: 'Sujeto a IVA',
            ),
            (
              label: 'IVA Total',
              value: '${_currency.format(ivaTotal)} USD',
              sub: gravadaTotal > 0 ? '${ivaPct.toStringAsFixed(1)}% promedio' : 'Sin base gravada',
            ),
            (
              label: 'Empresas registradas',
              value: '$empresaCount ${empresaCount == 1 ? 'empresa' : 'empresas'}',
              sub: '$empresasActivas activas · $empresasPendientes pendientes',
            ),
            (
              label: 'Usuarios activos',
              value: '${_number.format(usuariosTotal)} ${usuariosTotal == 1 ? 'usuario' : 'usuarios'}',
              sub: 'En $empresaCount ${empresaCount == 1 ? 'empresa' : 'empresas'}',
            ),
          ];

          final leftActividad = _ActividadEmpresasCard(
            empresas: empresas,
            selectedId: selectedId,
            totalGeneralImporte: totalGeneralImporte,
            currency: _currency,
            number: _number,
            onSelectEmpresa: (id) => auth.selectMegaadminEmpresa(id),
          );

          final rightCol = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Distribución y Estados',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _PorTipoCard(
                rows: porTipo,
                totalImporte: importeTotal,
                currency: _currency,
                number: _number,
              ),
              const SizedBox(height: 12),
              _EstadoTransmisionCard(
                aprobados: docsAprobados.toInt(),
                noAprobados: docsNoAprobados.toInt(),
                tasaAprobacion: tasaAprobacion,
                hasDocs: totalEmitidos > 0,
                number: _number,
              ),
            ],
          );

          return ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              if (_error != null) ...[
                Text(
                  'No se pudo actualizar: $_error',
                  style: TextStyle(color: p.red, fontSize: 12),
                ),
                const SizedBox(height: 8),
              ],
              if (_loading)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: p.primary,
                      backgroundColor: p.surfaceMuted,
                    ),
                  ),
                ),
              Wrap(
                spacing: kpiGap,
                runSpacing: kpiGap,
                children: [
                  for (final k in kpis)
                    SizedBox(
                      width: kpiWidth,
                      child: _KpiCard(label: k.label, value: k.value, sub: k.sub),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: leftActividad),
                    const SizedBox(width: 14),
                    Expanded(flex: 4, child: rightCol),
                  ],
                )
              else ...[
                leftActividad,
                const SizedBox(height: 14),
                rightCol,
              ],
            ],
          );
        },
      ),
    );
  }
}

class _AmbienteSegmentBar extends StatelessWidget {
  const _AmbienteSegmentBar({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    const items = [
      (value: '', label: 'Todas'),
      (value: '01', label: 'Producción (01)'),
      (value: '00', label: 'Pruebas (00)'),
    ];

    return Container(
      height: 34,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: p.border),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in items) ...[
              Builder(
                builder: (_) {
                  final selected = value == item.value;
                  return InkWell(
                    onTap: () => onChanged(item.value),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? p.primary.withValues(alpha: 0.16) : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                        border: selected
                            ? Border.all(color: p.primary.withValues(alpha: 0.45))
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (selected && item.value.isNotEmpty) ...[
                            Icon(Icons.check_rounded, size: 13, color: p.sky),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                              color: selected ? p.sky : p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return MegaadminPanelSurface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: p.tabularStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: p.tabularStyle(fontSize: 11, color: p.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ActividadEmpresasCard extends StatelessWidget {
  const _ActividadEmpresasCard({
    required this.empresas,
    required this.selectedId,
    required this.totalGeneralImporte,
    required this.currency,
    required this.number,
    required this.onSelectEmpresa,
  });

  final List<Map<String, dynamic>> empresas;
  final int? selectedId;
  final double totalGeneralImporte;
  final NumberFormat currency;
  final NumberFormat number;
  final ValueChanged<int?> onSelectEmpresa;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Actividad por Empresa',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        MegaadminPanelSurface(
          child: empresas.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      'Sin empresas registradas.',
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: p.surfaceHeader,
                        border: Border(bottom: BorderSide(color: p.border)),
                      ),
                      child: const Row(
                        children: [
                          Expanded(flex: 32, child: MegaadminTableHeaderText('EMPRESA')),
                          SizedBox(width: 8),
                          Expanded(flex: 10, child: MegaadminTableHeaderText('DOCS', align: TextAlign.right)),
                          SizedBox(width: 10),
                          Expanded(flex: 20, child: MegaadminTableHeaderText('IMPORTE', align: TextAlign.right)),
                          SizedBox(width: 10),
                          Expanded(flex: 12, child: MegaadminTableHeaderText('APORTE %', align: TextAlign.right)),
                          SizedBox(width: 12),
                          Expanded(flex: 20, child: MegaadminTableHeaderText('ESTADO')),
                        ],
                      ),
                    ),
                    for (final (idx, empresa) in empresas.indexed)
                      Builder(
                        builder: (_) {
                          final id = int.tryParse(empresa['id'].toString());
                          final isSelected = id != null && id == selectedId;
                          final activa = empresa['activa'] == true;
                          final estadoCfg = (empresa['estadoConfiguracion'] ??
                                  empresa['estado_configuracion'] ??
                                  '')
                              .toString()
                              .toUpperCase();
                          final docs = _num(empresa['documentos']).toInt();
                          final imp = _num(empresa['importe']).toDouble();
                          final share = totalGeneralImporte > 0
                              ? (imp / totalGeneralImporte * 100)
                              : 0.0;
                          final esMayorAporte = idx == 0 && imp > 0;
                          final users = _num(empresa['usuarios']).toInt();
                          final statusLabel = !activa
                              ? 'Inactiva'
                              : estadoCfg == 'ACTIVA'
                                  ? 'Activa'
                                  : 'Pendiente firma';
                          final statusColor = !activa
                              ? p.red
                              : estadoCfg == 'ACTIVA'
                                  ? p.emerald
                                  : p.amber;

                          return MegaadminHoverRow(
                            showDivider: true,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            onTap: id == null
                                ? null
                                : () => onSelectEmpresa(isSelected ? null : id),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 32,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        empresa['nombre']?.toString() ?? 'Empresa',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected ? p.sky : p.textPrimary,
                                          height: 1.25,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'ID ${empresa['id']} · $users ${users == 1 ? 'usuario' : 'usuarios'}',
                                        style: p.tabularStyle(fontSize: 10.5, color: p.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 10,
                                  child: Text(
                                    number.format(docs),
                                    textAlign: TextAlign.right,
                                    style: p.tabularStyle(fontSize: 12, color: p.textPrimary),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 20,
                                  child: Text(
                                    '${currency.format(imp)} USD',
                                    textAlign: TextAlign.right,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: p.tabularStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 12,
                                  child: Text(
                                    '${share.toStringAsFixed(1)}%',
                                    textAlign: TextAlign.right,
                                    style: p.tabularStyle(fontSize: 11.5, color: p.textPrimary),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 20,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      MegaadminDotBadge(label: statusLabel, color: statusColor),
                                      if (esMayorAporte) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          'Mayor aporte',
                                          style: TextStyle(fontSize: 10, color: p.textMuted),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Column(
                        children: [
                          for (final (idx, empresa) in empresas.indexed) ...[
                            Builder(
                              builder: (_) {
                                final imp = _num(empresa['importe']).toDouble();
                                final pct = totalGeneralImporte > 0
                                    ? (imp / totalGeneralImporte).clamp(0.0, 1.0)
                                    : 0.0;
                                return Padding(
                                  padding: EdgeInsets.only(bottom: idx < empresas.length - 1 ? 8 : 0),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 180,
                                        child: Text(
                                          empresa['nombre']?.toString() ?? 'Empresa',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 11, color: p.textMuted),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(99),
                                          child: LinearProgressIndicator(
                                            value: pct,
                                            minHeight: 5,
                                            backgroundColor: p.surfaceMuted,
                                            color: p.textMuted.withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      SizedBox(
                                        width: 44,
                                        child: Text(
                                          '${(pct * 100).toStringAsFixed(pct == 1 || pct == 0 ? 0 : 1)}%',
                                          textAlign: TextAlign.right,
                                          style: p.tabularStyle(fontSize: 11, color: p.textMuted),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _PorTipoCard extends StatelessWidget {
  const _PorTipoCard({
    required this.rows,
    required this.totalImporte,
    required this.currency,
    required this.number,
  });

  final List<Map<String, dynamic>> rows;
  final double totalImporte;
  final NumberFormat currency;
  final NumberFormat number;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    double maxImp = totalImporte;
    if (maxImp <= 0) {
      for (final r in rows) {
        final v = _num(r['importe']).toDouble();
        if (v > maxImp) maxImp = v;
      }
    }

    return MegaadminPanelSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.description_outlined, size: 15, color: p.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Por tipo de documento',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            Text(
              'Sin documentos aprobados en el período.',
              style: TextStyle(fontSize: 12, color: p.textMuted),
            )
          else
            for (final (idx, row) in rows.indexed) ...[
              Builder(
                builder: (_) {
                  final imp = _num(row['importe']).toDouble();
                  final docs = _num(row['documentos']).toInt();
                  final grav = _num(row['gravada']).toDouble();
                  final iva = _num(row['iva']).toDouble();
                  final ratio = maxImp > 0 ? (imp / maxImp).clamp(0.0, 1.0) : 0.0;
                  return Padding(
                    padding: EdgeInsets.only(bottom: idx < rows.length - 1 ? 12 : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _tipoLabel(row['tipo'].toString()),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${currency.format(imp)} USD',
                              style: p.tabularStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${number.format(docs)} docs · Gravado ${currency.format(grav)} · IVA ${currency.format(iva)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.tabularStyle(fontSize: 10.5, color: p.textMuted),
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 4.5,
                            backgroundColor: p.surfaceMuted,
                            color: p.textMuted.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}

class _EstadoTransmisionCard extends StatelessWidget {
  const _EstadoTransmisionCard({
    required this.aprobados,
    required this.noAprobados,
    required this.tasaAprobacion,
    required this.hasDocs,
    required this.number,
  });

  final int aprobados;
  final int noAprobados;
  final double tasaAprobacion;
  final bool hasDocs;
  final NumberFormat number;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final total = aprobados + noAprobados;
    final okPct = total > 0 ? (aprobados / total * 100) : 0.0;
    final errPct = total > 0 ? (noAprobados / total * 100) : 0.0;
    final badgeColor = !hasDocs
        ? p.textMuted
        : tasaAprobacion >= 0.9
            ? p.emerald
            : p.amber;

    return MegaadminPanelSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.verified_outlined, size: 15, color: p.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Estado de transmisión',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Aprobado MH',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${number.format(aprobados)} docs (${okPct.toStringAsFixed(0)}%)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: p.tabularStyle(fontSize: 11.5, color: p.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: total > 0 ? (aprobados / total).clamp(0.0, 1.0) : 0.0,
              minHeight: 5,
              backgroundColor: p.surfaceMuted,
              color: p.emerald,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'No aprobados / Errores',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${number.format(noAprobados)} docs (${errPct.toStringAsFixed(0)}%)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: p.tabularStyle(fontSize: 11.5, color: p.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: total > 0 ? (noAprobados / total).clamp(0.0, 1.0) : 0.0,
              minHeight: 5,
              backgroundColor: p.surfaceMuted,
              color: noAprobados > 0 ? p.red : p.surfaceMuted,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              MegaadminPillBadge(
                label: hasDocs ? '${(tasaAprobacion * 100).round()}%' : '—',
                color: badgeColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tasa de aprobación',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: p.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
