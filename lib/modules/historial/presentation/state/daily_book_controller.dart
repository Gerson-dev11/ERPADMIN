import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/modules/historial/presentation/widgets/daily_book_header.dart';

/// State controller for the billing history view, managing endpoint queries,
/// local/streamed caching, combined filtering, net sales totals, and pagination.
class DailyBookController extends ChangeNotifier {
  DailyBookController({
    int? initialYear,
    int? initialMonth,
    Set<String> initialNewInvoices = const {},
  }) : selectedYear = initialYear,
       selectedMonth = initialMonth,
       newDocumentIds = Set<String>.from(initialNewInvoices);

  static const int limit = 15;
  static const List<DailyBookTabInfo> types = [
    (code: '01', label: 'Facturas'),
    (code: '03', label: 'Créditos fiscales'),
    (code: '05', label: 'Notas de crédito'),
  ];

  final TextEditingController searchController = TextEditingController();
  Timer? _searchDebounce;

  int selectedTab = 0;
  int currentPage = 1;
  int totalPages = 1;
  int? selectedYear;
  int? selectedMonth;
  DateTime? fechaInicio;
  DateTime? fechaFin;
  BillingStatusFilter statusFilter = BillingStatusFilter.all;

  bool isLoading = true;
  bool isRefreshing = false;
  bool loadFailed = false;
  bool refreshFailed = false;

  Uri? _displayedQuery;
  int _requestVersion = 0;

  List<dynamic> facturas = [];
  List<dynamic> creditos = [];
  List<dynamic> notasCredito = [];
  List<dynamic> retornos = [];
  Map<String, dynamic>? totalsByType;
  Set<String> newDocumentIds;

  List<List<dynamic>> get documentsByType => [
    facturas,
    creditos,
    notasCredito,
  ];

  List<dynamic> get currentTabRawDocs => documentsByType[selectedTab];

  List<dynamic> get currentTabFilteredDocs =>
      filterByStatus(currentTabRawDocs);

  bool get hasDateFilter =>
      fechaInicio != null || fechaFin != null || selectedYear != null;

  bool get hasDisplayedQuery => _displayedQuery != null;

  int get selectedTabPages {
    final type = types[selectedTab].code;
    final total = int.tryParse(totalsByType?[type]?.toString() ?? '');
    if (total == null) return totalPages;
    if (total <= 0) return 1;
    return (total + limit - 1) ~/ limit;
  }

  int countForType(String type, int fallbackLength) {
    final total = int.tryParse(totalsByType?[type]?.toString() ?? '');
    return total ?? fallbackLength;
  }

  static const Set<String> _approvedStatuses = {
    'APROBADO',
    'ENVIADO_A_RECEPTOR',
    'PROCESADO',
    'PROCESADA',
    'ENVIADO',
  };

  static const Set<String> _incidentStatuses = {
    'INVALIDADO',
    'ANULADO',
    'ANULADA',
    'RECHAZADO',
    'RECHAZADO_MH',
  };

  String docStatus(dynamic raw) {
    final doc = raw as Map;
    return (doc['estado'] ?? doc['estado_mh'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
  }

  List<Map<String, dynamic>> activeCreditNotesFor(dynamic doc) {
    if (doc is! Map) return const [];
    final code = (doc['codigo_generacion'] ?? '').toString().toUpperCase();
    if (code.isEmpty) return const [];
    return notasCredito
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((nota) {
          final original =
              (nota['uuid_original'] ?? nota['dte_original_codigo'] ?? '')
                  .toString()
                  .toUpperCase();
          if (original != code) return false;
          return !const {
            'INVALIDADO',
            'ANULADO',
            'RECHAZADO',
            'RECHAZADO_MH',
          }.contains(docStatus(nota));
        })
        .toList();
  }

  List<dynamic> filterByStatus(List<dynamic> docs) {
    if (statusFilter == BillingStatusFilter.all) return docs;
    return docs.where((raw) {
      final status = docStatus(raw);
      return switch (statusFilter) {
        BillingStatusFilter.all => true,
        BillingStatusFilter.approved =>
          _approvedStatuses.contains(status) || status == 'AJUSTADO',
        BillingStatusFilter.sentToRecipient => status == 'ENVIADO_A_RECEPTOR',
        BillingStatusFilter.returned => status == 'RETORNADO',
        BillingStatusFilter.incident => _incidentStatuses.contains(status),
      };
    }).toList();
  }

  double netSaleAmount(Map doc, String status) {
    if (const {
      'RECHAZADO',
      'RECHAZADO_MH',
      'ANULADO',
      'ANULADA',
      'INVALIDADO',
    }.contains(status)) {
      return 0.0;
    }
    final gross =
        double.tryParse((doc['monto_total'] ?? doc['total'] ?? 0).toString()) ??
        0.0;
    if (!gross.isFinite) return 0.0;

    if (status == 'RETORNADO') {
      final rawReturned = doc['total_retornado'] ?? doc['monto_retornado'];
      double? returned = rawReturned == null
          ? null
          : double.tryParse(rawReturned.toString());
      if (returned == null && doc['retornos'] is List) {
        double sum = 0.0;
        for (final entry in (doc['retornos'] as List).whereType<Map>()) {
          final rStatus = (entry['estado'] ?? 'APROBADO')
              .toString()
              .toUpperCase();
          if (const {
            'INVALIDADO',
            'ANULADO',
            'RECHAZADO',
            'RECHAZADO_MH',
          }.contains(rStatus)) {
            continue;
          }
          final val =
              double.tryParse(
                (entry['total_retornado'] ??
                        entry['total_pagar'] ??
                        entry['total'] ??
                        0)
                    .toString(),
              ) ??
              0.0;
          if (val.isFinite) sum += val;
        }
        returned = sum;
      }
      if (returned == null) return 0.0;
      return (gross - returned).clamp(0.0, gross);
    }

    if (_approvedStatuses.contains(status) || status == 'AJUSTADO') {
      return gross;
    }
    return 0.0;
  }

  void markSentToRecipient(
    String codigoGeneracion, {
    String? correo,
    String estado = 'ENVIADO_A_RECEPTOR',
  }) {
    final target = codigoGeneracion.trim().toUpperCase();
    var updated = false;
    for (final list in [facturas, creditos, notasCredito]) {
      for (final raw in list) {
        if (raw is! Map) continue;
        final code = (raw['codigo_generacion'] ?? raw['codigoGeneracion'] ?? '')
            .toString()
            .trim()
            .toUpperCase();
        if (code != target) continue;
        raw['estado'] = estado;
        raw['estado_mh'] = estado;
        raw['correo_enviado'] = true;
        if (correo != null && correo.trim().isNotEmpty) {
          final clean = correo.trim();
          raw['correo'] = clean;
          if (raw['receptorJson'] is Map) {
            (raw['receptorJson'] as Map)['correo'] = clean;
          } else {
            raw['receptorJson'] = {'correo': clean};
          }
        }
        updated = true;
      }
    }
    if (updated) notifyListeners();
  }

  ({int approved, int returned, int incident, double totalNet})
  computeKpisForCurrentTab() {
    int approved = 0;
    int returned = 0;
    int incident = 0;
    double total = 0;
    for (final raw in currentTabRawDocs) {
      final doc = raw as Map;
      final status = docStatus(doc);
      if (_approvedStatuses.contains(status) || status == 'AJUSTADO') {
        approved++;
      } else if (status == 'RETORNADO') {
        returned++;
      } else if (_incidentStatuses.contains(status)) {
        incident++;
      }
      total += netSaleAmount(doc, status);
    }
    return (
      approved: approved,
      returned: returned,
      incident: incident,
      totalNet: total,
    );
  }

  void selectTab(int index) {
    if (index == selectedTab) return;
    selectedTab = index;
    notifyListeners();
    if (currentPage > 1) changePage(1);
  }

  void setStatusFilter(BillingStatusFilter filter) {
    if (statusFilter == filter) return;
    statusFilter = filter;
    notifyListeners();
  }

  void performSearch(String query) {
    _searchDebounce?.cancel();
    _requestVersion++;
    final hasQuery = query.trim().isNotEmpty;
    isLoading = true;
    loadFailed = false;
    currentPage = 1;
    notifyListeners();
    if (hasQuery) {
      _searchDebounce = Timer(const Duration(milliseconds: 350), fetchDetail);
    } else {
      fetchDetail();
    }
  }

  void changePage(int page) {
    if (page < 1 || page > selectedTabPages) return;
    currentPage = page;
    notifyListeners();
    fetchDetail();
  }

  void setDateRange({DateTime? start, DateTime? end}) {
    if (start != null) {
      fechaInicio = start;
      if (fechaFin != null && fechaFin!.isBefore(start)) {
        fechaFin = null;
      }
    }
    if (end != null) {
      fechaFin = end;
      if (fechaInicio != null && fechaInicio!.isAfter(end)) {
        fechaInicio = null;
      }
    }
    selectedYear = null;
    selectedMonth = null;
    currentPage = 1;
    notifyListeners();
    fetchDetail();
  }

  void clearDates() {
    fechaInicio = null;
    fechaFin = null;
    selectedYear = null;
    selectedMonth = null;
    currentPage = 1;
    notifyListeners();
    fetchDetail();
  }

  void pauseBackgroundWork() {
    _searchDebounce?.cancel();
    _requestVersion++;
  }

  void jumpToCreditNoteSearch(String query) {
    selectedTab = 2;
    searchController.text = query;
    performSearch(query);
  }

  Future<void> fetchDetail() async {
    _searchDebounce?.cancel();
    final request = ++_requestVersion;
    loadFailed = false;
    isRefreshing = true;
    refreshFailed = false;
    notifyListeners();

    Uri? queryUri;
    try {
      final queryParams = <String, String>{
        'page': '$currentPage',
        'limit': '$limit',
      };
      if (selectedYear != null && selectedMonth != null) {
        queryParams['anio'] = '$selectedYear';
        queryParams['mes'] = '$selectedMonth';
      }
      if (fechaInicio != null) {
        queryParams['desde'] = DateFormat('yyyy-MM-dd').format(fechaInicio!);
      }
      if (fechaFin != null) {
        queryParams['hasta'] = DateFormat('yyyy-MM-dd').format(fechaFin!);
      }
      final search = searchController.text.trim();
      if (search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final uri = Uri.parse(
        '${ApiConstants.historial}/detalle',
      ).replace(queryParameters: queryParams);
      queryUri = uri;
      final page = currentPage;
      if (_displayedQuery != uri) {
        isLoading = true;
        newDocumentIds = {};
        notifyListeners();
      } else if (isLoading) {
        isLoading = false;
        notifyListeners();
      }
      await for (final response in apiClient.watchGet(
        uri,
        headers: ApiConstants.defaultHeaders,
      )) {
        if (request != _requestVersion) return;
        final sameQuery = _displayedQuery == uri;
        _applyHistoryResponse(response, compareNew: page == 1 && sameQuery);
        _displayedQuery = uri;
        notifyListeners();
      }
    } catch (e) {
      if (request != _requestVersion) return;
      debugPrint('Error al cargar el historial: $e');
      loadFailed = _displayedQuery != queryUri || _displayedQuery == null;
      refreshFailed = !loadFailed;
    } finally {
      if (request == _requestVersion) {
        isLoading = false;
        isRefreshing = false;
        notifyListeners();
      }
    }
  }

  String _extractBackendError(dynamic data, String fallback) {
    if (data is Map) {
      if (data['errores'] is List && (data['errores'] as List).isNotEmpty) {
        return (data['errores'] as List).join(', ');
      }
      final msg = data['error'] ?? data['message'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString();
      }
    }
    return fallback;
  }

  Future<String?> invalidateDocument({
    required String codigoGeneracion,
    required String motivo,
    required String responsable,
    required String docResponsable,
  }) async {
    final uri = Uri.parse('${ApiConstants.facturacion}/invalidar-factura');
    final resp = await apiClient.post(
      uri,
      headers: ApiConstants.defaultHeaders,
      body: json.encode({
        'codigoGeneracion': codigoGeneracion,
        'motivo': motivo,
        'responsable': responsable,
        'documentoResponsable': docResponsable,
      }),
    );
    final data = json.decode(resp.body);
    if ((resp.statusCode == 200 || resp.statusCode == 201) && data['ok'] == true) {
      await fetchDetail();
      return null;
    }
    return _extractBackendError(data, 'Error al invalidar');
  }

  Future<String?> createCreditNote({
    required dynamic docOriginal,
    required List<Map<String, dynamic>> itemsDevolver,
    required double totalDevolucion,
    required String motivo,
  }) async {
    final uri = Uri.parse('${ApiConstants.facturacion}/procesar-nota-credito');
    final resp = await apiClient.post(
      uri,
      headers: ApiConstants.defaultHeaders,
      body: json.encode({
        'dteOriginalCodigo': docOriginal['codigo_generacion'],
        'itemsADevolver': itemsDevolver,
        'totalDevolucion': totalDevolucion,
        'motivoAnulacion': motivo,
      }),
    );
    final data = json.decode(resp.body);
    if ((resp.statusCode == 200 || resp.statusCode == 201) && data['ok'] == true) {
      await fetchDetail();
      return null;
    }
    return _extractBackendError(data, 'Error al emitir nota de crédito');
  }

  Future<String?> createReturn({
    required Map<String, dynamic> docOriginal,
    required List<Map<String, dynamic>> itemsDevolver,
    required double totalDevolucion,
    required String motivo,
  }) async {
    final uri = Uri.parse('${ApiConstants.facturacion}/procesar-retorno');
    final resp = await apiClient.post(
      uri,
      headers: ApiConstants.defaultHeaders,
      body: json.encode({
        'dteOriginalCodigo': docOriginal['codigo_generacion'],
        'itemsADevolver': itemsDevolver,
        'totalDevolucion': totalDevolucion,
        'motivoAnulacion': motivo,
      }),
    );
    final data = json.decode(resp.body);
    if ((resp.statusCode == 200 || resp.statusCode == 201) && data['ok'] == true) {
      await fetchDetail();
      return null;
    }
    return _extractBackendError(data, 'Error al emitir retorno');
  }

  Future<Map<String, dynamic>> fetchPublicVerification(Uri uri) async {
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw FormatException(
        'Hacienda respondió con HTTP ${response.statusCode}.',
      );
    }
    final body = json.decode(response.body);
    if (body is! Map<String, dynamic>) {
      throw const FormatException(
        'La respuesta de Hacienda no tiene el formato esperado.',
      );
    }
    return body;
  }

  void _applyHistoryResponse(
    http.Response response, {
    required bool compareNew,
  }) {
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode}');
    }
    final decoded = json.decode(response.body);
    if (decoded is! Map || decoded['ok'] == false || decoded['data'] is! Map) {
      throw const FormatException('Respuesta inválida del historial');
    }

    final facturasProcesadas = <dynamic>[];
    final creditosProcesadas = <dynamic>[];
    final retornosProcesados = <dynamic>[];

    final data = decoded['data'] as Map;
    final rawFacturas = data['facturas'] as List? ?? [];
    final rawCreditos = data['creditos'] as List? ?? [];
    final rawNotas = data['notas_credito'] as List? ?? [];

    for (final raw in rawFacturas) {
      if (raw is! Map) continue;
      final doc = _normalizeDocument(Map<String, dynamic>.from(raw), '01');
      facturasProcesadas.add(doc);
      _collectReturns(Map<String, dynamic>.from(raw), doc, '01', retornosProcesados);
    }
    for (final raw in rawCreditos) {
      if (raw is! Map) continue;
      final doc = _normalizeDocument(Map<String, dynamic>.from(raw), '03');
      creditosProcesadas.add(doc);
      _collectReturns(Map<String, dynamic>.from(raw), doc, '03', retornosProcesados);
    }
    final notasProcesadas = rawNotas
        .whereType<Map>()
        .map((n) => _normalizeDocument(Map<String, dynamic>.from(n), '05'))
        .toList();

    final adjustedCreditUuids = <String>{
      for (final nota in notasProcesadas)
        if (_approvedStatuses.contains(docStatus(nota)))
          (nota['uuid_original'] ?? '').toString().trim().toUpperCase(),
    }..remove('');

    for (final rawDoc in creditosProcesadas) {
      if (rawDoc is! Map<String, dynamic>) continue;
      final currentStatus = docStatus(rawDoc);
      if (_incidentStatuses.contains(currentStatus)) continue;
      final uuid =
          (rawDoc['codigo_generacion'] ?? '').toString().trim().toUpperCase();
      if (uuid.isNotEmpty && adjustedCreditUuids.contains(uuid)) {
        rawDoc['estado'] = 'AJUSTADO';
      } else if (currentStatus == 'AJUSTADO') {
        rawDoc['estado'] = 'APROBADO';
      }
    }

    final seenBefore = <String>{
      for (final d in [...facturas, ...creditos, ...notasCredito])
        if (d is Map && d['codigo_generacion'] != null)
          d['codigo_generacion'].toString(),
    };
    final fresh = <String>{};
    if (compareNew && seenBefore.isNotEmpty) {
      for (final d in [
        ...facturasProcesadas,
        ...creditosProcesadas,
        ...notasProcesadas,
      ]) {
        final id = (d as Map)['codigo_generacion']?.toString();
        if (id != null && id.isNotEmpty && !seenBefore.contains(id)) {
          fresh.add(id);
        }
      }
    }

    if (fresh.isNotEmpty) {
      int byFresh(dynamic a, dynamic b) {
        final aNew = fresh.contains((a as Map)['codigo_generacion']?.toString());
        final bNew = fresh.contains((b as Map)['codigo_generacion']?.toString());
        if (aNew == bNew) return 0;
        return aNew ? -1 : 1;
      }
      facturasProcesadas.sort(byFresh);
      creditosProcesadas.sort(byFresh);
      notasProcesadas.sort(byFresh);
    }

    facturas = facturasProcesadas;
    creditos = creditosProcesadas;
    notasCredito = notasProcesadas;
    retornos = retornosProcesados;
    newDocumentIds = fresh;

    final pagination = decoded['pagination'] is Map
        ? Map<String, dynamic>.from(decoded['pagination'])
        : data['pagination'] is Map
        ? Map<String, dynamic>.from(data['pagination'])
        : const <String, dynamic>{};
    totalPages =
        int.tryParse(
          (pagination['totalPages'] ?? pagination['total_pages'])?.toString() ??
              '',
        ) ??
        1;
    final rawTotals =
        pagination['totalsByType'] ?? data['totales'] ?? data['totales_por_tipo'];
    totalsByType = rawTotals is Map
        ? Map<String, dynamic>.from(rawTotals)
        : null;
  }

  Map<String, dynamic> _normalizeDocument(
    Map<String, dynamic> jsonDoc,
    String defaultTipo,
  ) {
    final dteFormat = _extractRealDte(jsonDoc);
    final receptor = dteFormat['receptor'] is Map
        ? Map<String, dynamic>.from(dteFormat['receptor'])
        : <String, dynamic>{};
    final resumen = dteFormat['resumen'] is Map
        ? Map<String, dynamic>.from(dteFormat['resumen'])
        : <String, dynamic>{};
    final id = dteFormat['identificacion'] is Map
        ? Map<String, dynamic>.from(dteFormat['identificacion'])
        : <String, dynamic>{};

    final fechaEmision = [
      id['fecEmi'],
      id['horEmi'],
    ].where((e) => e != null && e.toString().isNotEmpty).join(' ');

    final listAfectados = jsonDoc['productos_afectados'] as List? ?? [];

    return {
      'numero_control': jsonDoc['numero_control'] ?? '',
      'codigo_generacion': jsonDoc['codigo_generacion'] ?? '',
      'sello_recepcion': jsonDoc['sello_recepcion'] ?? '',
      'cliente': jsonDoc['cliente'] ?? receptor['nombre'] ?? 'Consumidor final',
      'num_documento':
          jsonDoc['num_documento'] ??
          receptor['numDocumento'] ??
          receptor['nit'] ??
          '',
      'fecha': fechaEmision.isNotEmpty ? fechaEmision : (jsonDoc['fecha'] ?? ''),
      'total':
          jsonDoc['total'] ??
          jsonDoc['monto_total'] ??
          resumen['totalPagar'] ??
          0,
      'gravada': jsonDoc['gravada'] ?? resumen['totalGravada'] ?? 0,
      'iva': jsonDoc['iva'] ?? 0,
      'detalles_json': json.encode(dteFormat),
      'tipo': jsonDoc['tipoDte'] ?? defaultTipo,
      'estado': (jsonDoc['estado'] ?? 'APROBADO').toString().toUpperCase(),
      'observaciones_hacienda': jsonDoc['observaciones_hacienda'],
      'documento_original':
          jsonDoc['documento_original'] ??
          jsonDoc['codigo_generacion_doc'] ??
          jsonDoc['numero_control_doc'] ??
          'N/A',
      'productos_afectados': listAfectados,
      'retornos': jsonDoc['retornos'],
      if (defaultTipo == '05') ...{
        'uuid_original': jsonDoc['dte_original_codigo'],
        'motivo': jsonDoc['motivo_anulacion'],
        'vendedor': jsonDoc['vendedor'],
        'revertio_stock': jsonDoc['revertio_stock'],
      },
    };
  }

  Map<String, dynamic> _extractRealDte(Map<String, dynamic> data) {
    final detalles = data['detalles'] ?? data['detalles_json'];
    if (detalles == null) {
      if (data['detalles_productos'] is List) {
        return {
          'identificacion': {
            'codigoGeneracion': data['codigo_generacion'],
            'numeroControl': data['numero_control'],
          },
          'emisor': data['emisor'] ?? {},
          'receptor': data['receptor'] ?? {},
          'cuerpoDocumento': data['detalles_productos'],
          'resumen': {'totalPagar': data['total']},
        };
      }
      return {};
    }
    Map<String, dynamic> parsed = {};
    if (detalles is String) {
      try {
        parsed = Map<String, dynamic>.from(json.decode(detalles));
      } catch (_) {}
    } else if (detalles is Map) {
      parsed = Map<String, dynamic>.from(detalles);
    }
    if (parsed['dte'] is Map) {
      return Map<String, dynamic>.from(parsed['dte']);
    }
    if (parsed['dteIntentado'] is Map) {
      return Map<String, dynamic>.from(parsed['dteIntentado']);
    }
    return parsed;
  }

  void _collectReturns(
    Map<String, dynamic> rawDoc,
    Map<String, dynamic> docProcesado,
    String tipoDefault,
    List<dynamic> out,
  ) {
    final listAfectados = rawDoc['productos_afectados'] as List? ?? [];
    if (listAfectados.isEmpty) return;
    final dteDecoded =
        json.decode(docProcesado['detalles_json'] as String)
            as Map<String, dynamic>;
    final cuerpoDoc = dteDecoded['cuerpoDocumento'] as List? ?? [];

    final Map<String, List<dynamic>> porEvento = {};
    for (final rawAfectado in listAfectados) {
      if (rawAfectado is! Map) continue;
      final afectado = Map<String, dynamic>.from(rawAfectado);
      final esRetorno =
          afectado['tipo_ajuste']?.toString().toUpperCase() == 'RETORNO_18' ||
          afectado['evento_retorno_id'] != null;
      if (!esRetorno) continue;
      final eventoId = afectado['evento_retorno_id']?.toString() ?? 'SIN-ID';
      porEvento.putIfAbsent(eventoId, () => []).add(afectado);
    }

    porEvento.forEach((eventoId, afectados) {
      double totalRetornado = 0.0;
      for (final af in afectados) {
        final cantDevuelta =
            double.tryParse(af['cantidad_devuelta']?.toString() ?? '0') ?? 0.0;
        final precioUni =
            double.tryParse(
              (cuerpoDoc.cast<Map?>().firstWhere(
                        (it) =>
                            it?['numItem']?.toString() ==
                            af['numItem']?.toString(),
                        orElse: () => null,
                      )?['precioUni'] ??
                      af['precioUni'] ??
                      '0')
                  .toString(),
            ) ??
            0.0;
        totalRetornado += cantDevuelta * precioUni;
      }
      out.add({
        'evento_retorno_id': eventoId,
        'codigo_generacion': eventoId,
        'codigo_generacion_original': rawDoc['codigo_generacion'],
        'numero_control_original': rawDoc['numero_control'],
        'total_retornado': totalRetornado,
        'estado': 'APROBADO',
      });
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    searchController.dispose();
    super.dispose();
  }
}
