import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_api.dart';

num _num(dynamic value) => num.tryParse(value?.toString() ?? '') ?? 0;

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

  @override
  Widget build(BuildContext context) {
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
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: WorkSearchField(
                  controller: _searchCtrl,
                  hint: 'Buscar número de control o cliente',
                  onChanged: _onSearchChanged,
                  onClear: () {
                    _searchCtrl.clear();
                    _onSearchChanged('');
                  },
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  value: _tipo,
                  isExpanded: true,
                  isDense: true,
                  decoration: const InputDecoration(labelText: 'Tipo DTE'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Todos')),
                    DropdownMenuItem(value: '01', child: Text('01 · Consumidor final')),
                    DropdownMenuItem(value: '03', child: Text('03 · Crédito fiscal')),
                    DropdownMenuItem(value: '05', child: Text('05 · Nota de crédito')),
                    DropdownMenuItem(value: '18', child: Text('18 · Retorno')),
                    DropdownMenuItem(value: '100', child: Text('100 · Sujeto excluido')),
                  ],
                  onChanged: (value) => _setTipo(value ?? ''),
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  value: _estado,
                  isExpanded: true,
                  isDense: true,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Todos')),
                    DropdownMenuItem(value: 'APROBADO', child: Text('Aprobado')),
                    DropdownMenuItem(value: 'SIMULADO', child: Text('Simulado')),
                    DropdownMenuItem(value: 'CONTINGENCIA', child: Text('Contingencia')),
                    DropdownMenuItem(value: 'RECHAZADO', child: Text('Rechazado')),
                    DropdownMenuItem(value: 'PROCESADO', child: Text('Procesado')),
                    DropdownMenuItem(value: 'RETORNADO', child: Text('Retornado')),
                    DropdownMenuItem(value: 'ANULADO', child: Text('Anulado')),
                  ],
                  onChanged: (value) => _setEstado(value ?? ''),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickFecha(desde: true),
                icon: const Icon(Icons.event_outlined, size: 17),
                label: Text(_desde == null ? 'Desde' : _dateFormat.format(_desde!)),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickFecha(desde: false),
                icon: const Icon(Icons.event_outlined, size: 17),
                label: Text(_hasta == null ? 'Hasta' : _dateFormat.format(_hasta!)),
              ),
              if (_desde != null || _hasta != null)
                TextButton.icon(
                  onPressed: _clearFechas,
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: const Text('Limpiar fechas'),
                ),
              IconButton(
                tooltip: 'Actualizar ventas megaadmin',
                onPressed: _loading ? null : _reload,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(child: _buildBody(context)),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (!_hasLoaded && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _rows.isEmpty) {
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
            OutlinedButton(onPressed: _reload, child: const Text('Reintentar')),
          ],
        ),
      );
    }

    final pages = _totalPages <= 0 ? 1 : _totalPages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Text(
            'No se pudo actualizar: $_error',
            style: TextStyle(color: colors.error, fontSize: 12.5),
          ),
          const SizedBox(height: 6),
        ],
        Wrap(
          spacing: 12,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${_number.format(_total)} documentos · Página $_currentPage de $pages',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Página anterior',
                  onPressed: _loading || _currentPage <= 1
                      ? null
                      : () => _goToPage(_currentPage - 1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                IconButton(
                  tooltip: 'Página siguiente',
                  onPressed: _loading || _currentPage >= pages
                      ? null
                      : () => _goToPage(_currentPage + 1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _rows.isEmpty
              ? Center(
                  child: Text(
                    'Sin documentos para los filtros seleccionados.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: _rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final row = _rows[index];
                    return _VentaRow(
                      row: row,
                      currency: _currency,
                      fecha: _displayFecha(row['fecha']),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _VentaRow extends StatelessWidget {
  const _VentaRow({
    required this.row,
    required this.currency,
    required this.fecha,
  });

  final Map<String, dynamic> row;
  final NumberFormat currency;
  final String fecha;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tipo = (row['tipoDte'] ?? '').toString().toUpperCase();
    final estado = (row['estado'] ?? '').toString();
    final estadoColor = const {'APROBADO', 'SIMULADO'}.contains(estado)
        ? const Color(0xFF087A55)
        : const {'RECHAZADO', 'ANULADO', 'INVALIDADO'}.contains(estado)
        ? colors.error
        : const Color(0xFFD97706);
    final empresa = (row['empresa_nombre'] ?? '').toString();
    final cliente = (row['cliente'] ?? 'CONSUMIDOR FINAL').toString();

    return WorkSurface(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              tipo.isEmpty ? '--' : tipo,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (row['numero_control'] ?? row['codigo_generacion'] ?? '')
                      .toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  cliente,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  [fecha, if (empresa.isNotEmpty) empresa].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                currency.format(_num(row['total'])),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: estadoColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  estado.isEmpty ? '—' : estado,
                  style: TextStyle(
                    color: estadoColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
