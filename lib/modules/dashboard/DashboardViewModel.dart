import 'package:frenzos/core/constants/ApiClient.dart';
import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:intl/intl.dart';

enum DashboardPeriod {
  weekly('Últimos 7 días'),
  daily('Por día — histórico'),
  annual('Anual');

  const DashboardPeriod(this.label);
  final String label;
}

class DashboardChartPoint {
  const DashboardChartPoint({
    required this.x,
    required this.total,
    required this.axisLabel,
    required this.tooltipTitle,
    this.facturas,
    this.hasData = true,
  });

  final double x;
  final double total;
  final String axisLabel;
  final String tooltipTitle;
  final int? facturas;
  final bool hasData;
}

class DashboardViewModel extends ChangeNotifier {
  bool _disposed = false;
  bool _isLoading = false;
  bool _refreshing = false;
  bool _hasData = false;
  bool _hasError = false;
  DashboardPeriod _selectedPeriod = DashboardPeriod.weekly;
  Map<String, dynamic> _kpis = const {};

  List<Map<String, dynamic>> _alertasStock = const [];
  List<Map<String, dynamic>> _topProductos = const [];
  List<Map<String, dynamic>> _ultimasVentas = const [];
  List<Map<String, dynamic>>? _productosMasVendidos;
  List<Map<String, dynamic>>? _topProductosAnio;
  List<Map<String, dynamic>>? _ventasRecientes;
  List<Map<String, dynamic>> _graficaSemanalRaw = const [];
  List<Map<String, dynamic>>? _ventasPorDiaRaw;
  List<Map<String, dynamic>>? _ventasPorMesRaw;
  List<FlSpot> _puntosGrafico = const [];
  List<String> _etiquetasDias = const [];
  int _contextYear = DateTime.now().year;
  int _contextMonth = DateTime.now().month;

  bool get isLoading => _isLoading;
  bool get hasData => _hasData;
  bool get hasError => _hasError;
  DashboardPeriod get selectedPeriod => _selectedPeriod;
  int get contextYear => _contextYear;
  int get contextMonth => _contextMonth;
  double? get ventasHoy => _decimal(_kpis['hoy']);
  double? get ventasMes => _decimal(_kpis['mes']);
  double? get ventasAnio => _decimal(_kpis['anio']);
  int? get documentosHoy => _entero(_kpis['documentosHoy']);
  int? get facturasHoy => _entero(_kpis['facturasHoy']);
  int? get creditosHoy => _entero(_kpis['creditosHoy']);
  double? get ticketPromedioHoy => _decimal(_kpis['ticketPromedioHoy']);
  int? get pendientesContingencia => _entero(_kpis['contingencia']);
  int? get productosCriticosCount => _entero(_kpis['stockCriticoCount']);
  List<Map<String, dynamic>> get alertasStock => _alertasStock;
  List<Map<String, dynamic>> get topProductos => _topProductos;
  List<Map<String, dynamic>> get ultimasVentas => _ultimasVentas;
  List<Map<String, dynamic>>? get productosMasVendidos => _productosMasVendidos;
  List<Map<String, dynamic>>? get topProductosAnio => _topProductosAnio;
  List<Map<String, dynamic>>? get ventasRecientes => _ventasRecientes;
  List<FlSpot> get puntosGrafico => _puntosGrafico;
  List<String> get etiquetasDias => _etiquetasDias;
  List<Map<String, dynamic>>? get ventasPorDia => _ventasPorDiaRaw;
  List<Map<String, dynamic>>? get ventasPorMes => _ventasPorMesRaw;

  bool get isAnnualSelected => _selectedPeriod == DashboardPeriod.annual;

  List<Map<String, dynamic>>? get activeProductRanking =>
      isAnnualSelected ? _topProductosAnio : _productosMasVendidos;

  List<DashboardChartPoint> get activeChartPoints =>
      chartPointsFor(_selectedPeriod);

  void selectPeriod(DashboardPeriod period) {
    if (_selectedPeriod == period || _disposed) return;
    _selectedPeriod = period;
    notifyListeners();
  }

  static const _shortDays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _shortMonths = [
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];
  static const _fullMonths = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static String monthName(int month) =>
      month >= 1 && month <= 12 ? _fullMonths[month - 1] : '';

  static String shortMonthName(int month) =>
      month >= 1 && month <= 12 ? _shortMonths[month - 1] : '';

  static String _formatFullDate(DateTime date) =>
      '${date.day} de ${monthName(date.month).toLowerCase()} de ${date.year}';

  List<DashboardChartPoint> chartPointsFor(DashboardPeriod period) {
    switch (period) {
      case DashboardPeriod.weekly:
        final result = <DashboardChartPoint>[];
        for (final fila in _graficaSemanalRaw) {
          final fecha = DateTime.tryParse(fila['fecha']?.toString() ?? '');
          final total = _decimal(fila['total']);
          if (fecha == null || total == null) continue;
          result.add(
            DashboardChartPoint(
              x: result.length.toDouble(),
              total: total,
              axisLabel: _shortDays[fecha.weekday - 1],
              tooltipTitle: _formatFullDate(fecha),
              facturas: _entero(fila['facturas']),
            ),
          );
        }
        return result;
      case DashboardPeriod.daily:
        final rows = List<Map<String, dynamic>>.from(
          _ventasPorDiaRaw ?? const [],
        );
        rows.sort((a, b) {
          final da = DateTime.tryParse(a['fecha']?.toString() ?? '');
          final db = DateTime.tryParse(b['fecha']?.toString() ?? '');
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return da.compareTo(db);
        });
        final result = <DashboardChartPoint>[];
        for (final fila in rows) {
          final fecha = DateTime.tryParse(fila['fecha']?.toString() ?? '');
          final total = _decimal(fila['total']);
          if (fecha == null || total == null) continue;
          final dd = fecha.day.toString().padLeft(2, '0');
          final mm = fecha.month.toString().padLeft(2, '0');
          result.add(
            DashboardChartPoint(
              x: result.length.toDouble(),
              total: total,
              axisLabel: '$dd/$mm',
              tooltipTitle: _formatFullDate(fecha),
              facturas: _entero(fila['facturas']),
            ),
          );
        }
        return result;
      case DashboardPeriod.annual:
        final raw = _ventasPorMesRaw;
        if (raw == null || raw.isEmpty) return const [];
        final byMonth = <int, Map<String, dynamic>>{};
        for (final fila in raw) {
          final mes = _entero(fila['mes']);
          if (mes != null && mes >= 1 && mes <= 12) {
            byMonth[mes] = fila;
          }
        }
        if (byMonth.isEmpty) return const [];
        final result = <DashboardChartPoint>[];
        for (var m = 1; m <= 12; m++) {
          final fila = byMonth[m];
          final total = fila == null ? 0.0 : (_decimal(fila['total']) ?? 0.0);
          final hasConfirmedData = fila != null && _decimal(fila['total']) != null;
          result.add(
            DashboardChartPoint(
              x: (m - 1).toDouble(),
              total: total,
              axisLabel: _shortMonths[m - 1],
              tooltipTitle: '${_fullMonths[m - 1]} de $_contextYear',
              facturas: fila == null ? null : _entero(fila['facturas']),
              hasData: hasConfirmedData,
            ),
          );
        }
        return result;
    }
  }

  Future<void> cargarDashboard() async {
    if (_refreshing || _disposed) return;
    _refreshing = true;
    _isLoading = !_hasData;
    _hasError = false;
    notifyListeners();

    try {
      final now = DateTime.now().toUtc().subtract(const Duration(hours: 6));
      final formato = DateFormat('yyyy-MM-dd');
      final hoyStr = formato.format(now);
      final inicioMesStr = formato.format(DateTime.utc(now.year, now.month));
      final url = Uri.parse(
        '${ApiConstants.historial}/dashboard',
      ).replace(queryParameters: {'hoy': hoyStr, 'inicioMes': inicioMesStr});

      await for (final response in apiClient.watchGet(
        url,
        headers: ApiConstants.defaultHeaders,
      )) {
        if (_disposed) return;
        if (response.statusCode != 200) {
          throw StateError('HTTP ${response.statusCode}');
        }
        final body = jsonDecode(response.body);
        if (body is! Map || body['ok'] != true || body['data'] is! Map) {
          throw const FormatException('Respuesta inválida del dashboard');
        }
        _actualizarDatos(Map<String, dynamic>.from(body['data'] as Map));
        _hasData = true;
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error al cargar el dashboard: $e');
      _hasError = true;
    } finally {
      _refreshing = false;
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _actualizarDatos(Map<String, dynamic> data) {
    final kpis = data['kpis'];
    _kpis = kpis is Map<String, dynamic>
        ? kpis
        : {
            'hoy': data['ventasHoy'],
            'mes': data['balanceNeto'] ?? data['ventasMes'],
            'documentosHoy': data['documentosHoy'],
          };
    _alertasStock = _filas(data['alertasStock']) ?? const [];
    _topProductos = _filas(data['topProductos']) ?? const [];
    _ultimasVentas = _filas(data['ultimasVentas']) ?? const [];
    _productosMasVendidos = _filas(
      data['topProductos'] ?? data['productosMasVendidos'],
    );
    _topProductosAnio = _filas(data['topProductosAnio']);
    _ventasRecientes = _filas(data['ultimasVentas'] ?? data['ventasRecientes']);
    _graficaSemanalRaw = _filas(data['graficaSemanal']) ?? const [];
    _ventasPorDiaRaw = _filas(data['ventasPorDia']);
    _ventasPorMesRaw = _filas(data['ventasPorMes']);

    final nowLocal = DateTime.now().toUtc().subtract(const Duration(hours: 6));
    DateTime? latestDate;
    for (final fila in [..._graficaSemanalRaw, ...(_ventasPorDiaRaw ?? const [])]) {
      final parsed = DateTime.tryParse(fila['fecha']?.toString() ?? '');
      if (parsed != null && (latestDate == null || parsed.isAfter(latestDate))) {
        latestDate = parsed;
      }
    }
    _contextYear = latestDate?.year ?? nowLocal.year;
    _contextMonth = latestDate?.month ?? nowLocal.month;

    final puntos = <FlSpot>[];
    final etiquetas = <String>[];
    for (final fila in _graficaSemanalRaw) {
      final fecha = DateTime.tryParse(fila['fecha']?.toString() ?? '');
      final total = _decimal(fila['total']);
      if (fecha == null || total == null) continue;
      puntos.add(FlSpot(puntos.length.toDouble(), total));
      etiquetas.add(_shortDays[fecha.weekday - 1]);
    }
    _puntosGrafico = puntos;
    _etiquetasDias = etiquetas;
  }

  static List<Map<String, dynamic>>? _filas(Object? value) =>
      value is List ? value.whereType<Map<String, dynamic>>().toList() : null;

  static int? _entero(Object? value) => int.tryParse(value.toString());

  static double? _decimal(Object? value) {
    final number = double.tryParse(value.toString());
    return number != null && number.isFinite ? number : null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
