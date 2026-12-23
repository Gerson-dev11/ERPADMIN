import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_api.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_ui.dart';

num _num(dynamic value) => num.tryParse(value?.toString() ?? '') ?? 0;

String _tipoDteLabel(String tipo) => switch (tipo) {
  '01' => 'Factura de Consumidor Final',
  '03' => 'Comprobante de Crédito Fiscal',
  '05' => 'Nota de Crédito',
  '06' => 'Nota de Débito',
  '14' => 'Factura de Sujeto Excluido',
  '18' => 'Retorno',
  '100' => 'Invalidación',
  _ => 'DTE $tipo',
};

String _estadoClean(String estado) {
  final raw = estado.trim();
  if (raw.isEmpty) return '—';
  return raw.replaceAll('_', ' ');
}

String _receptorDocText(Map<String, dynamic> row) {
  final dte = row['dte'];
  if (dte is! Map) return '—';
  final receptor = dte['receptor'];
  if (receptor is! Map) return '—';
  final nit = (receptor['nit'] ?? '').toString().trim();
  final numDoc = (receptor['numDocumento'] ?? '').toString().trim();
  final tipoDoc = (receptor['tipoDocumento'] ?? '').toString().trim();
  if (nit.isNotEmpty) return 'NIT $nit';
  if (numDoc.isNotEmpty) {
    final prefix = tipoDoc == '13'
        ? 'DUI'
        : tipoDoc == '36'
            ? 'NIT'
            : 'DOC';
    return '$prefix $numDoc';
  }
  return '—';
}

Uri _haciendaPublicUri(Map<String, dynamic> row) {
  final code = (row['codigo_generacion'] ?? '').toString().trim().toUpperCase();
  final rawDate = (row['fecha'] ?? '').toString().trim();
  final parsed = DateTime.tryParse(rawDate);
  final fechaEmi = parsed != null
      ? parsed.toIso8601String().split('T').first
      : (rawDate.length >= 10 ? rawDate.substring(0, 10) : '');
  final ambiente = (row['ambiente'] ?? '00').toString().trim();
  return Uri.https('admin.factura.gob.sv', '/consultaPublica', {
    'ambiente': ambiente == '01' ? '01' : '00',
    'codGen': code,
    'fechaEmi': fechaEmi,
  });
}

Future<void> _abrirConsultaPublica(
  BuildContext context,
  Map<String, dynamic> row,
) async {
  final code = (row['codigo_generacion'] ?? '').toString().trim();
  if (code.isEmpty) {
    ToastService.showInfo(context, 'Este documento no tiene código de generación.');
    return;
  }
  await launchUrl(
    _haciendaPublicUri(row),
    mode: LaunchMode.externalApplication,
  );
}

class MegaadminVentasPage extends StatefulWidget {
  const MegaadminVentasPage({super.key, this.active = true});

  final bool active;

  @override
  State<MegaadminVentasPage> createState() => _MegaadminVentasPageState();
}

class _MegaadminVentasPageState extends State<MegaadminVentasPage> {
  final _currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
  final _number = NumberFormat.decimalPattern('en_US');
  final _dateFormat = DateFormat('dd/MM/yyyy');
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  String _tipo = '';
  String _estado = '';
  String _ambiente = '';
  DateTime? _desde;
  DateTime? _hasta;
  int _page = 1;
  static const int _limit = 25;
  int? _empresaId;
  int _requestId = 0;
  bool _ready = false;
  bool _loading = true;
  bool _hasLoaded = false;
  String? _error;
  List<Map<String, dynamic>> _rows = [];
  int _total = 0;
  int _totalPages = 0;
  int _currentPage = 1;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final empresaId = context.watch<AuthController>().megaadminEmpresaId;
    if (!_ready || empresaId != _empresaId) {
      _ready = true;
      _empresaId = empresaId;
      _page = 1;
      _loading = true;
      _error = null;
      _rows = [];
      _hasLoaded = false;
      unawaited(_fetch());
    }
  }

  Future<void> _fetch() async {
    final request = ++_requestId;
    try {
      final result = await megaadminGetList('ventas', {
        'empresaId': _empresaId,
        'search': _searchCtrl.text.trim(),
        'tipoDte': _tipo,
        'estado': _estado,
        'ambiente': _ambiente,
        'desde': megaadminIsoDate(_desde),
        'hasta': megaadminIsoDate(_hasta),
        'page': _page,
        'limit': _limit,
      });
      if (!mounted || request != _requestId) return;
      setState(() {
        _rows = result.rows;
        _total = result.total;
        _totalPages = result.totalPages;
        _currentPage = result.page;
        _loading = false;
        _hasLoaded = true;
        _error = null;
      });
    } catch (error) {
      if (!mounted || request != _requestId) return;
      setState(() {
        _error = megaadminError(error);
        _loading = false;
        _hasLoaded = true;
      });
    }
  }

  void _reload() {
    setState(() {
      _loading = true;
      _error = null;
    });
    unawaited(_fetch());
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _page = 1;
      _reload();
    });
  }

  void _setTipo(String value) {
    if (_tipo == value) return;
    setState(() => _tipo = value);
    _page = 1;
    _reload();
  }

  void _setEstado(String value) {
    if (_estado == value) return;
    setState(() => _estado = value);
    _page = 1;
    _reload();
  }

  void _setAmbiente(String value) {
    if (_ambiente == value) return;
    setState(() => _ambiente = value);
    _page = 1;
    _reload();
  }

  Future<void> _pickFecha({required bool desde}) async {
    final now = DateTime.now();
    final firstDate = DateTime(2000, 1, 1);
    final lastDate = DateTime(now.year + 1, 12, 31);
    final initial = (desde ? _desde : _hasta) ?? now;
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
    _page = 1;
    _reload();
  }

  void _clearFechas() {
    setState(() {
      _desde = null;
      _hasta = null;
    });
    _page = 1;
    _reload();
  }

  void _goToPage(int page) {
    if (page < 1 || (_totalPages > 0 && page > _totalPages)) return;
    _page = page;
    _reload();
  }

  String _displayFecha(dynamic raw) {
    final text = raw?.toString() ?? '';
    final parsed = DateTime.tryParse(text);
    return parsed == null ? text : _dateFormat.format(parsed);
  }

  String _dateRangeLabel() {
    if (_desde == null && _hasta == null) return 'Desde - Hasta';
    final d = _desde == null ? '...' : _dateFormat.format(_desde!);
    final h = _hasta == null ? '...' : _dateFormat.format(_hasta!);
    return '$d - $h';
  }

  @override
  Widget build(BuildContext context) {
    final pages = _totalPages <= 0 ? 1 : _totalPages;
    final countLabel = !_hasLoaded && _loading ? null : _number.format(_total);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MegaadminPageHeader(
          title: 'Facturación',
          count: countLabel,
          subtitle: 'Documentos tributarios y recibos emitidos',
          actions: [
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
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                MegaadminSearchInput(
                  controller: _searchCtrl,
                  hint: 'Buscar por código, cliente, número de control...',
                  width: 280,
                  onChanged: _onSearchChanged,
                  onClear: () => _onSearchChanged(''),
                ),
                MegaadminFilterDropdown<String>(
                  prefix: 'Tipo DTE',
                  value: _tipo,
                  items: const [
                    (value: '', label: 'Todos'),
                    (value: '01', label: '01 · Consumidor final'),
                    (value: '03', label: '03 · Crédito fiscal'),
                    (value: '05', label: '05 · Nota de crédito'),
                    (value: '18', label: '18 · Retorno'),
                    (value: '100', label: '100 · Invalidación'),
                  ],
                  onChanged: _setTipo,
                ),
                MegaadminFilterDropdown<String>(
                  prefix: 'Estado',
                  value: _estado,
                  items: const [
                    (value: '', label: 'Todos'),
                    (value: 'ENVIADO_A_RECEPTOR', label: 'Enviado a receptor'),
                    (value: 'APROBADO', label: 'Aprobado'),
                    (value: 'RECHAZADO', label: 'Rechazado'),
                    (value: 'AJUSTADO', label: 'Ajustado'),
                    (value: 'RETORNADO', label: 'Retornado'),
                    (value: 'ANULADO', label: 'Anulado'),
                  ],
                  onChanged: _setEstado,
                ),
                MegaadminFilterDropdown<String>(
                  prefix: 'Ambiente',
                  value: _ambiente,
                  items: const [
                    (value: '', label: 'Todos'),
                    (value: '01', label: 'Producción (01)'),
                    (value: '00', label: 'Pruebas (00)'),
                  ],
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
            MegaadminPaginationBar(
              summary: 'Mostrando ${_number.format(_total)} documentos · Página $_currentPage de $pages',
              page: _currentPage,
              totalPages: pages,
              loading: _loading,
              onPrev: () => _goToPage(_currentPage - 1),
              onNext: () => _goToPage(_currentPage + 1),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(child: _buildBody(context)),
      ],
    );
  }

  Widget _buildSkeletonTable(MegaadminPalette p) {
    return MegaadminTableShell(
      minWidth: 1120,
      header: const Row(
        children: [
          Expanded(flex: 23, child: MegaadminTableHeaderText('DOCUMENTO (DTE)')),
          SizedBox(width: 12),
          Expanded(flex: 19, child: MegaadminTableHeaderText('RECEPTOR / CLIENTE')),
          SizedBox(width: 12),
          Expanded(flex: 17, child: MegaadminTableHeaderText('EMPRESA / EMISOR')),
          SizedBox(width: 12),
          Expanded(flex: 10, child: MegaadminTableHeaderText('FECHA Y HORA')),
          SizedBox(width: 12),
          Expanded(flex: 12, child: MegaadminTableHeaderText('AMBIENTE')),
          SizedBox(width: 12),
          Expanded(flex: 11, child: MegaadminTableHeaderText('MONTO', align: TextAlign.right)),
          SizedBox(width: 12),
          Expanded(flex: 13, child: MegaadminTableHeaderText('ESTADO')),
          SizedBox(width: 12),
          SizedBox(
            width: 68,
            child: MegaadminTableHeaderText('ACCIONES', align: TextAlign.right),
          ),
        ],
      ),
      body: StaggeredSkeletonList(
        itemCount: 7,
        spacing: 0,
        separator: Divider(height: 1, color: p.border),
        itemBuilder: (_, index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                flex: 23,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: index.isEven ? 190 : 165, height: 12),
                    const SizedBox(height: 5),
                    const SkeletonBone(width: 130, height: 10),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 19,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 150, height: 12),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 17,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 130, height: 12),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 10,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 72, height: 12),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 12,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 82, height: 22, borderRadius: 6),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 11,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SkeletonBone(width: 72, height: 12),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 13,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 86, height: 22, borderRadius: 99),
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 68,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SkeletonBone(width: 56, height: 22, borderRadius: 6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final p = MegaadminPalette.of(context);
    if (!_hasLoaded && _loading) {
      return _buildSkeletonTable(p);
    }
    if (_error != null && _rows.isEmpty) {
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Text(
            'No se pudo actualizar: $_error',
            style: TextStyle(color: p.red, fontSize: 12),
          ),
          const SizedBox(height: 6),
        ],
        Expanded(
          child: _loading
              ? _buildSkeletonTable(p)
              : _rows.isEmpty
                  ? MegaadminPanelSurface(
                      child: Center(
                        child: Text(
                          'Sin documentos para los filtros seleccionados.',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  : MegaadminTableShell(
                      minWidth: 1120,
                      header: const Row(
                        children: [
                          Expanded(flex: 23, child: MegaadminTableHeaderText('DOCUMENTO (DTE)')),
                          SizedBox(width: 12),
                          Expanded(flex: 19, child: MegaadminTableHeaderText('RECEPTOR / CLIENTE')),
                          SizedBox(width: 12),
                          Expanded(flex: 17, child: MegaadminTableHeaderText('EMPRESA / EMISOR')),
                          SizedBox(width: 12),
                          Expanded(flex: 10, child: MegaadminTableHeaderText('FECHA Y HORA')),
                          SizedBox(width: 12),
                          Expanded(flex: 12, child: MegaadminTableHeaderText('AMBIENTE')),
                          SizedBox(width: 12),
                          Expanded(flex: 11, child: MegaadminTableHeaderText('MONTO', align: TextAlign.right)),
                          SizedBox(width: 12),
                          Expanded(flex: 13, child: MegaadminTableHeaderText('ESTADO')),
                          SizedBox(width: 12),
                          SizedBox(
                            width: 68,
                            child: MegaadminTableHeaderText('ACCIONES', align: TextAlign.right),
                          ),
                        ],
                      ),
                      body: ListView.builder(
                        itemCount: _rows.length,
                        itemBuilder: (context, index) {
                          final row = _rows[index];
                          return _VentaTableRow(
                            row: row,
                            currency: _currency,
                            fecha: _displayFecha(row['fecha']),
                            showDivider: index < _rows.length - 1,
                            onConsultarHacienda: () => _abrirConsultaPublica(context, row),
                            onVerAuditoria: () => showDialog<void>(
                              context: context,
                              builder: (_) => _VentaAuditoriaDialog(
                                row: row,
                                currency: _currency,
                                fecha: _displayFecha(row['fecha']),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class _VentaTableRow extends StatelessWidget {
  const _VentaTableRow({
    required this.row,
    required this.currency,
    required this.fecha,
    required this.showDivider,
    required this.onConsultarHacienda,
    required this.onVerAuditoria,
  });

  final Map<String, dynamic> row;
  final NumberFormat currency;
  final String fecha;
  final bool showDivider;
  final VoidCallback onConsultarHacienda;
  final VoidCallback onVerAuditoria;

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final tipo = (row['tipoDte'] ?? '').toString().toUpperCase();
    final control = (row['numero_control'] ?? row['codigo_generacion'] ?? '').toString();
    final estadoRaw = (row['estado'] ?? '').toString().toUpperCase();
    final ambiente = (row['ambiente'] ?? '00').toString();
    final esProd = ambiente == '01';
    final estadoColor = const {'APROBADO', 'ENVIADO_A_RECEPTOR'}.contains(estadoRaw)
        ? p.emerald
        : const {'RECHAZADO', 'ANULADO', 'INVALIDADO'}.contains(estadoRaw)
            ? p.red
            : p.amber;
    final empresa = (row['empresa_nombre'] ?? '').toString();
    final cliente = (row['cliente'] ?? 'CONSUMIDOR FINAL').toString();
    final docReceptor = _receptorDocText(row);
    final usuario = (row['usuario_nombre'] ?? '').toString();
    final hora = (row['hora'] ?? '').toString();

    return MegaadminHoverRow(
      showDivider: showDivider,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 23,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tipo.isEmpty ? control : '$tipo · $control',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: p.monoStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _tipoDteLabel(tipo),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 19,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cliente,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  docReceptor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.monoStyle(fontSize: 10.5, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 17,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  empresa.isEmpty ? '—' : empresa,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  usuario.isEmpty ? 'Emitido por: —' : 'Emitido por: $usuario',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fecha.isEmpty ? '—' : fecha,
                  style: p.tabularStyle(fontSize: 11.5, color: p.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  hora.isEmpty ? '—' : hora,
                  style: p.tabularStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 12,
            child: Align(
              alignment: Alignment.centerLeft,
              child: MegaadminPillBadge(
                label: esProd ? 'Producción (01)' : 'Pruebas (00)',
                color: esProd ? p.indigo : p.sky,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 11,
            child: Text(
              '${currency.format(_num(row['total']))} USD',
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
          const SizedBox(width: 12),
          Expanded(
            flex: 13,
            child: Align(
              alignment: Alignment.centerLeft,
              child: MegaadminDotBadge(
                label: _estadoClean(estadoRaw),
                color: estadoColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 68,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                MegaadminIconAction(
                  icon: Icons.visibility_outlined,
                  tooltip: 'Ver auditoría y detalle',
                  onPressed: onVerAuditoria,
                ),
                MegaadminIconAction(
                  icon: Icons.open_in_new_rounded,
                  tooltip: 'Consultar en Hacienda (público)',
                  onPressed: onConsultarHacienda,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VentaAuditoriaDialog extends StatelessWidget {
  const _VentaAuditoriaDialog({
    required this.row,
    required this.currency,
    required this.fecha,
  });

  final Map<String, dynamic> row;
  final NumberFormat currency;
  final String fecha;

  Color _estadoColor(MegaadminPalette p, String raw) {
    final up = raw.toUpperCase();
    if (up.contains('APROBADO') ||
        up.contains('PROCESADO') ||
        up.contains('RECIBIDO')) {
      return p.emerald;
    }
    if (up.contains('RECHAZADO') ||
        up.contains('ERROR') ||
        up.contains('INVALIDADO')) {
      return p.red;
    }
    return p.amber;
  }

  Widget _kv(
    MegaadminPalette p,
    String label,
    String value, {
    bool mono = false,
    bool copyable = false,
    Widget? customValue,
  }) {
    final clean = value.trim().isEmpty ? '—' : value.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 126,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: p.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: customValue ??
                SelectableText(
                  clean,
                  style: mono
                      ? p.monoStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        )
                      : TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                          fontFeatures: MegaadminPalette.tabular,
                        ),
                ),
          ),
          if (copyable && value.trim().isNotEmpty) ...[
            const SizedBox(width: 4),
            MegaadminCopyIconButton(
              value: value.trim(),
              tooltip: 'Copiar $label',
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final ambiente = (row['ambiente'] ?? '00').toString();
    final esProd = ambiente == '01';
    final estadoRaw = _estadoClean((row['estado'] ?? '').toString());
    final estadoColor = _estadoColor(p, estadoRaw);
    final dte = row['dte'] is Map
        ? Map<String, dynamic>.from(row['dte'] as Map)
        : <String, dynamic>{};
    final receptor = dte['receptor'] is Map
        ? Map<String, dynamic>.from(dte['receptor'] as Map)
        : <String, dynamic>{};
    final items = (dte['cuerpoDocumento'] is List)
        ? (dte['cuerpoDocumento'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    final tr = row['tr_respuesta'] is Map
        ? Map<String, dynamic>.from(row['tr_respuesta'] as Map)
        : <String, dynamic>{};

    final creadaEnRaw = (row['creada_en'] ?? '').toString();
    final creadaEn = DateTime.tryParse(creadaEnRaw)?.toLocal();
    final creadaEnFmt = creadaEn != null
        ? DateFormat('dd/MM/yyyy  HH:mm:ss').format(creadaEn)
        : creadaEnRaw;
    final numControl = (row['numero_control'] ?? '').toString();
    final codGen = (row['codigo_generacion'] ?? '').toString();
    final sello = (row['sello_recepcion'] ?? '').toString();
    final receptorDoc = (receptor['nit'] ?? receptor['numDocumento'] ?? '')
        .toString()
        .trim();
    final httpCode = row['tr_status'];
    final httpNum = int.tryParse(httpCode?.toString() ?? '');
    final httpColor = httpNum == null
        ? p.textMuted
        : (httpNum >= 200 && httpNum < 300)
            ? p.emerald
            : (httpNum >= 400 && httpNum < 500)
                ? p.amber
                : p.red;

    final leftCol = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MegaadminModalSectionTitle('Auditoría de emisión'),
        const SizedBox(height: 8),
        _kv(p, 'Empresa', (row['empresa_nombre'] ?? '').toString()),
        _kv(
          p,
          'Ambiente',
          '',
          customValue: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: esProd ? p.emerald : p.amber,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  esProd ? 'Producción (01)' : 'Pruebas (00)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        _kv(
          p,
          'Usuario emisor',
          [
            (row['usuario_nombre'] ?? '').toString(),
            if ((row['usuario_rol'] ?? '').toString().isNotEmpty)
              '(${row['usuario_rol']})',
          ].where((e) => e.isNotEmpty).join(' '),
        ),
        _kv(p, 'Puesto / Caja', (row['puesto_nombre'] ?? '').toString()),
        _kv(
          p,
          'Fecha y hora fiscal',
          '$fecha  ${(row['hora'] ?? '').toString()}'.trim(),
          mono: true,
        ),
        _kv(p, 'Registro en servidor', creadaEnFmt, mono: true),
      ],
    );

    final rightCol = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MegaadminModalSectionTitle('Estado y Hacienda'),
        const SizedBox(height: 8),
        _kv(p, 'Código generación', codGen, mono: true, copyable: true),
        _kv(p, 'Número de control', numControl, mono: true, copyable: true),
        _kv(p, 'Sello de recepción', sello, mono: true, copyable: true),
        if (httpCode != null)
          _kv(
            p,
            'HTTP Hacienda',
            '',
            customValue: Align(
              alignment: Alignment.centerLeft,
              child: MegaadminModalTag(
                label: httpCode.toString(),
                color: httpColor,
              ),
            ),
          ),
        if ((tr['descripcionMsg'] ?? '').toString().isNotEmpty)
          _kv(p, 'Mensaje Hacienda', tr['descripcionMsg'].toString()),
        if (tr['observaciones'] is List &&
            (tr['observaciones'] as List).isNotEmpty)
          _kv(
            p,
            'Observaciones',
            (tr['observaciones'] as List).map((e) => e.toString()).join(' | '),
          ),
      ],
    );

    return MegaadminModalShell(
      title: 'Auditoría de documento ${row['tipoDte'] ?? ''}',
      icon: Icons.verified_user_outlined,
      iconColor: p.primary,
      badge: MegaadminModalTag(label: estadoRaw, color: estadoColor, dot: true),
      subtitleWidget: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              numControl.isNotEmpty ? numControl : codGen,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: p.monoStyle(fontSize: 11.5, color: p.textMuted),
            ),
          ),
          if ((numControl.isNotEmpty ? numControl : codGen).isNotEmpty) ...[
            const SizedBox(width: 4),
            MegaadminCopyIconButton(
              value: numControl.isNotEmpty ? numControl : codGen,
              tooltip: 'Copiar identificador',
            ),
          ],
        ],
      ),
      maxWidth: 760,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 600) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: leftCol),
                    const SizedBox(width: 24),
                    Expanded(child: rightCol),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  leftCol,
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: p.border),
                  ),
                  rightCol,
                ],
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: p.border),
          ),
          const MegaadminModalSectionTitle('Receptor y totales'),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final receptorCard = Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: p.baseBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cliente / Receptor',
                      style: TextStyle(fontSize: 11, color: p.textMuted),
                    ),
                    const SizedBox(height: 3),
                    SelectableText(
                      (row['cliente'] ?? 'CONSUMIDOR FINAL').toString(),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    if (receptorDoc.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Doc: $receptorDoc',
                        style: p.monoStyle(fontSize: 11, color: p.textMuted),
                      ),
                    ],
                  ],
                ),
              );

              final totalsCard = Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: p.baseBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _MetricMini(
                        p: p,
                        label: 'Gravada',
                        value: currency.format(_num(row['gravada'])),
                      ),
                    ),
                    Expanded(
                      child: _MetricMini(
                        p: p,
                        label: 'IVA',
                        value: currency.format(_num(row['iva'])),
                      ),
                    ),
                    Expanded(
                      child: _MetricMini(
                        p: p,
                        label: 'Total pagado',
                        value: currency.format(_num(row['total'])),
                        highlight: true,
                      ),
                    ),
                  ],
                ),
              );

              if (constraints.maxWidth >= 560) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: receptorCard),
                    const SizedBox(width: 12),
                    Expanded(flex: 10, child: totalsCard),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  receptorCard,
                  const SizedBox(height: 8),
                  totalsCard,
                ],
              );
            },
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 16),
            MegaadminModalSectionTitle('Detalle de ítems (${items.length})'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: p.baseBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < items.take(12).length; i++) ...[
                    if (i > 0) Divider(height: 1, color: p.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 44,
                            child: Text(
                              '${items[i]['cantidad']} ×',
                              style: p.tabularStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              (items[i]['descripcion'] ?? '').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            currency.format(_num(items[i]['ventaGravada'])),
                            style: p.tabularStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (items.length > 12) ...[
                    Divider(height: 1, color: p.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '… y ${items.length - 12} ítems más',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        MegaadminModalButton(
          label: 'Cerrar',
          onPressed: () => Navigator.pop(context),
        ),
        MegaadminModalButton(
          label: 'Consultar en Hacienda (público)',
          icon: Icons.open_in_new_rounded,
          primary: true,
          onPressed: () => _abrirConsultaPublica(context, row),
        ),
      ],
    );
  }
}

class _MetricMini extends StatelessWidget {
  const _MetricMini({
    required this.p,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final MegaadminPalette p;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: p.textMuted)),
        const SizedBox(height: 3),
        Text(
          value,
          overflow: TextOverflow.ellipsis,
          style: p.tabularStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: highlight ? p.textPrimary : p.textPrimary,
          ),
        ),
      ],
    );
  }
}
