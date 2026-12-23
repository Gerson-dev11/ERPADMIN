import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/modules/historial/presentation/modals/credit_note_modal.dart';
import 'package:frenzos/modules/historial/presentation/modals/document_detail_modal.dart';
import 'package:frenzos/modules/historial/presentation/modals/fiscal_dialog_shell.dart';
import 'package:frenzos/modules/historial/presentation/modals/retransmit_dte_modal.dart';
import 'package:frenzos/modules/historial/presentation/state/daily_book_controller.dart';
import 'package:frenzos/modules/historial/presentation/widgets/billing_state_views.dart';
import 'package:frenzos/modules/historial/presentation/widgets/daily_book_footer.dart';
import 'package:frenzos/modules/historial/presentation/widgets/daily_book_header.dart';
import 'package:frenzos/modules/historial/presentation/widgets/hacienda_document_list.dart';

/// Entry widget for the billing history section in the dashboard.
class HaciendaMain extends StatelessWidget {
  const HaciendaMain({
    super.key,
    this.readOnly = false,
    this.active = true,
    this.newInvoices = const {},
    this.onInvoicesShown,
  });

  final bool readOnly;
  final bool active;
  final Set<String> newInvoices;
  final ValueChanged<Set<String>>? onInvoicesShown;

  @override
  Widget build(BuildContext context) {
    return DailyBookView(
      readOnly: readOnly,
      active: active,
      newInvoices: newInvoices,
      onInvoicesShown: onInvoicesShown,
    );
  }
}

/// Declarative billing history page backed by [DailyBookController].
class DailyBookView extends StatefulWidget {
  const DailyBookView({
    super.key,
    this.year,
    this.month,
    this.monthLabel,
    this.readOnly = false,
    this.active = true,
    this.newInvoices = const {},
    this.onInvoicesShown,
  });

  final int? year;
  final int? month;
  final String? monthLabel;
  final bool readOnly;
  final bool active;
  final Set<String> newInvoices;
  final ValueChanged<Set<String>>? onInvoicesShown;

  @override
  State<DailyBookView> createState() => _DailyBookViewState();
}

class _DailyBookViewState extends State<DailyBookView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final DailyBookController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DailyBookController(
      initialYear: widget.year,
      initialMonth: widget.month,
      initialNewInvoices: widget.newInvoices,
    )..fetchDetail();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (!_tabController.indexIsChanging) {
          _controller.selectTab(_tabController.index);
        }
      });
  }

  @override
  void didUpdateWidget(covariant DailyBookView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _controller.fetchDetail();
    } else if (!widget.active && oldWidget.active) {
      _controller.pauseBackgroundWork();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final now = DateTime.now();
    final initial = start
        ? (_controller.fechaInicio ?? _controller.fechaFin ?? now)
        : (_controller.fechaFin ?? _controller.fechaInicio ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      confirmText: 'Aplicar',
      cancelText: 'Cancelar',
      builder: (context, child) {
        final wrapped = Localizations.override(
          context: context,
          locale: const Locale('es', 'SV'),
          delegates: GlobalMaterialLocalizations.delegates,
          child: child,
        );
        final size = MediaQuery.sizeOf(context);
        if (size.width >= 380 || child == null) {
          return wrapped;
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: Size(380, size.height),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 380,
              height: size.height,
              child: wrapped,
            ),
          ),
        );
      },
    );
    if (!mounted || picked == null) return;
    _controller.setDateRange(
      start: start ? picked : null,
      end: start ? null : picked,
    );
  }

  void _copyUuid(dynamic doc) {
    final uuid = doc['codigo_generacion']?.toString() ?? '';
    if (uuid.isEmpty) return;
    Clipboard.setData(ClipboardData(text: uuid)).then((_) {
      if (!mounted) return;
      ToastService.showInfo(
        context,
        'UUID copiado: ${uuid.length > 8 ? uuid.substring(0, 8) : uuid}...',
      );
    });
  }

  Future<String?> _runBackendAction(
    Future<String?> Function() action,
  ) async {
    try {
      return await action();
    } catch (e) {
      return 'Error de conexión: $e';
    }
  }

  String _docAmbiente(dynamic doc) {
    final direct = (doc['ambiente'] ?? '').toString().trim();
    if (direct == '00' || direct == '01') return direct;
    final ident = doc['identificacionJson'];
    if (ident is Map) {
      final a = (ident['ambiente'] ?? '').toString().trim();
      if (a == '00' || a == '01') return a;
    }
    return '00';
  }

  Uri _buildHaciendaPortalUri(dynamic doc, String code) {
    final rawDate =
        (doc['fecha'] ?? doc['fecha_hora_envio'] ?? doc['fecha_emision'] ?? '')
            .toString();
    final date = DateTime.tryParse(rawDate);
    final ambiente = _docAmbiente(doc);
    return Uri.https(
      'admin.factura.gob.sv',
      '/consultaPublica',
      {
        'ambiente': ambiente,
        'codGen': code,
        'fechaEmi': date?.toIso8601String().split('T').first ?? '',
      },
    );
  }

  Future<void> _openHaciendaPortal(dynamic doc) async {
    final code =
        (doc['codigo_generacion'] ?? doc['evento_retorno_id'] ?? '')
            .toString()
            .trim();
    if (code.isEmpty) {
      ToastService.showInfo(context, 'Este documento no tiene código.');
      return;
    }
    await launchUrl(
      _buildHaciendaPortalUri(doc, code),
      mode: LaunchMode.externalApplication,
    );
  }

  void _openPublicVerification(dynamic doc) {
    final code =
        (doc['codigo_generacion'] ?? doc['evento_retorno_id'] ?? '')
            .toString()
            .trim();
    if (code.isEmpty) {
      ToastService.showInfo(context, 'Este documento no tiene código.');
      return;
    }
    final rawDate =
        (doc['fecha'] ?? doc['fecha_hora_envio'] ?? doc['fecha_emision'] ?? '')
            .toString();
    final date = DateTime.tryParse(rawDate);
    final ambiente = _docAmbiente(doc);
    final envPath = ambiente == '01' ? 'prod' : 'test';
    final uri = Uri.https(
      'admin.factura.gob.sv',
      '/$envPath/consultas/publica/simple/1',
      {
        'codigoGeneracion': code,
        'fechaEmi': date?.toIso8601String().split('T').first ?? '',
        'ambiente': ambiente,
      },
    );
    const typeLabels = ['CONSUMIDOR FINAL', 'CRÉDITO FISCAL', 'NOTA DE CRÉDITO'];
    final tipoLabel = doc['evento_retorno_id'] != null && doc['codigo_generacion'] == null
        ? 'Retorno de mercadería'
        : typeLabels[_controller.selectedTab];
    DailyBookModals.showPublicVerification(
      context,
      result: _controller.fetchPublicVerification(uri),
      generationCode: code,
      portalUri: _buildHaciendaPortalUri(doc, code),
      onViewDetail: () => DailyBookModals.showDocumentDetail(
        context,
        Map<String, dynamic>.from(doc),
        tipoLabel,
      ),
    );
  }

  Future<void> _resendEmailToRecipient(Map<String, dynamic> doc) async {
    final codigo = (doc['codigo_generacion'] ?? doc['codigoGeneracion'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    if (codigo.isEmpty) return;

    final dte = doc['dte'] is Map
        ? doc['dte'] as Map
        : (doc['json_original'] is Map ? doc['json_original'] as Map : null);
    final receptor = doc['receptorJson'] is Map
        ? doc['receptorJson'] as Map
        : (doc['receptor'] is Map
            ? doc['receptor'] as Map
            : (dte?['receptor'] is Map ? dte!['receptor'] as Map : null));
    final initialEmail = (doc['correo'] ??
            receptor?['correo'] ??
            receptor?['email'] ??
            '')
        .toString()
        .trim();

    final controller = TextEditingController(text: initialEmail);
    String? errorText;
    bool sending = false;

    final sentEstado = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Enviar correo al receptor'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Se enviará la representación gráfica y el JSON del DTE $codigo.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  enabled: !sending,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Correo del receptor',
                    hintText: 'cliente@ejemplo.com',
                    errorText: errorText,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: sending ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: sending
                  ? null
                  : () async {
                      final email = controller.text.trim();
                      if (email.isEmpty || !email.contains('@')) {
                        setModalState(() => errorText = 'Ingresa un correo válido.');
                        return;
                      }
                      setModalState(() {
                        errorText = null;
                        sending = true;
                      });
                      try {
                        final res = await readApiResponse(
                          apiClient.post(
                            Uri.parse('${ApiConstants.facturacion}/reenviar-correo'),
                            headers: ApiConstants.defaultHeaders,
                            body: jsonEncode({
                              'codigoGeneracion': codigo,
                              'correo': email,
                            }),
                          ),
                        );
                        final nextEstado = res is Map
                            ? (res['estado'] ?? '').toString().trim()
                            : '';
                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop(
                            nextEstado.isNotEmpty ? nextEstado : 'ENVIADO_A_RECEPTOR',
                          );
                        }
                      } catch (e) {
                        setModalState(() {
                          sending = false;
                          errorText = e is ApiException
                              ? e.message
                              : 'No se pudo enviar el correo.';
                        });
                      }
                    },
              icon: sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(sending ? 'Enviando…' : 'Enviar'),
            ),
          ],
        ),
      ),
    );

    final sentEmail = controller.text.trim();
    controller.dispose();
    if (sentEstado != null && mounted) {
      _controller.markSentToRecipient(
        codigo,
        correo: sentEmail,
        estado: sentEstado,
      );
      ToastService.showSuccess(
        context,
        'Correo enviado al receptor. Estado actualizado a Enviado a receptor.',
      );
    }
  }

  Future<void> _openInvalidation(
    dynamic doc,
    String tipoDte,
    String tipoLabel,
  ) async {
    final confirmed = await DailyBookModals.showInvalidation(
      context,
      doc: doc,
      tipoDte: tipoDte,
      tipoLabel: tipoLabel,
      onConfirm: (uuid, motivo, responsable, docResponsable) =>
          _runBackendAction(
            () => _controller.invalidateDocument(
              codigoGeneracion: uuid,
              motivo: motivo,
              responsable: responsable,
              docResponsable: docResponsable,
            ),
          ),
    );
    if (confirmed == true && mounted) {
      final control =
          (doc['numero_control'] ?? doc['evento_retorno_id'] ?? '').toString();
      await showFiscalSuccessDialog(
        context,
        title: 'Invalidación completada',
        detail: control.isNotEmpty ? '$tipoLabel · $control' : tipoLabel,
        message:
            'El documento fue invalidado en Hacienda y el historial ya se actualizó.',
      );
    }
  }

  Widget _buildListForTab(int tabIndex) {
    final filtered = _controller.filterByStatus(
      _controller.documentsByType[tabIndex],
    );
    if (filtered.isEmpty) {
      final hasSearch = _controller.searchController.text.trim().isNotEmpty;
      return BillingEmptyState(
        title: hasSearch
            ? 'No se encontraron resultados para "${_controller.searchController.text}"'
            : _controller.statusFilter != BillingStatusFilter.all
            ? 'No hay documentos con estado "${_controller.statusFilter.label}".'
            : 'No hay registros en este período.',
        subtitle: (hasSearch || _controller.hasDateFilter)
            ? 'Prueba otro término o limpia el rango de fechas.'
            : 'No hay documentos registrados en este período.',
        icon: hasSearch ? Icons.search_off_rounded : Icons.inbox_outlined,
        onResetFilters: (hasSearch || _controller.hasDateFilter)
            ? _controller.clearDates
            : null,
      );
    }

    const typeLabels = ['CONSUMIDOR FINAL', 'CRÉDITO FISCAL', 'NOTA DE CRÉDITO'];
    const tableTypes = [TableType.CF, TableType.CCF, TableType.NC];
    final tipoLabel = typeLabels[tabIndex];

    return HaciendaTable(
      newDocumentIds: _controller.newDocumentIds,
      data: filtered,
      showActions: true,
      tableType: tableTypes[tabIndex],
      onCopyUUID: _copyUuid,
      onConsultaPublica: _openPublicVerification,
      onAbrirPortalHacienda: _openHaciendaPortal,
      onRetransmitir: widget.readOnly || tabIndex == 2
          ? null
          : (doc) => showRetransmitDteModal(
                context: context,
                document: doc,
                onSuccess: () => _controller.fetchDetail(),
              ),
      onReenviarCorreo: widget.readOnly ? null : _resendEmailToRecipient,
      onVerDetalles: (doc) => DailyBookModals.showDocumentDetail(
        context,
        Map<String, dynamic>.from(doc),
        tipoLabel,
      ),
      onAnularDocumento: widget.readOnly
          ? null
          : (doc) {
              if (_controller.docStatus(doc) == 'RETORNADO' &&
                  tipoLabel == 'CONSUMIDOR FINAL') {
                DailyBookModals.showReturnsList(
                  context,
                  doc: Map<String, dynamic>.from(doc),
                  allReturns: _controller.retornos,
                  readOnly: widget.readOnly,
                  onVerifyReturn: _openPublicVerification,
                  onInvalidateReturn: (entry) =>
                      _openInvalidation(entry, '18', 'Retorno de mercadería'),
                );
                return;
              }
              if (tipoLabel == 'CRÉDITO FISCAL') {
                final activeNotes = _controller.activeCreditNotesFor(doc);
                if (activeNotes.isNotEmpty) {
                  DailyBookModals.showReturnsList(
                    context,
                    doc: Map<String, dynamic>.from(doc),
                    allReturns: activeNotes,
                    readOnly: widget.readOnly,
                    title: 'Notas de crédito del CCF',
                    emptyMessage:
                        'No hay notas de crédito activas vinculadas a este crédito fiscal.',
                    actionLabel: 'Invalidar nota de crédito',
                    onVerifyReturn: _openPublicVerification,
                    onInvalidateReturn: (entry) =>
                        _openInvalidation(entry, '05', 'Nota de crédito'),
                  );
                  return;
                }
              }
              _openInvalidation(doc, DailyBookController.types[tabIndex].code, tipoLabel);
            },
      onEmitirNotaCredito: !widget.readOnly && tabIndex == 1
          ? (doc) async {
              final confirmed = await showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (_) => CreditNoteModal(
                  docOriginal: doc,
                  onConfirm: (items, total, motivo) => _runBackendAction(
                    () => _controller.createCreditNote(
                      docOriginal: doc,
                      itemsDevolver: items,
                      totalDevolucion: total,
                      motivo: motivo,
                    ),
                  ),
                ),
              );
              if (confirmed == true && mounted) {
                final control = (doc['numero_control'] ?? '').toString();
                await showFiscalSuccessDialog(
                  context,
                  title: 'Nota de crédito emitida',
                  detail: control.isNotEmpty ? 'Referencia: $control' : null,
                  message:
                      'La nota de crédito fue procesada en Hacienda y el historial ya se actualizó.',
                );
              }
            }
          : null,
      onEmitirRetorno: !widget.readOnly && tabIndex == 0
          ? (doc) async {
              final confirmed = await showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (_) => CreditNoteModal(
                  docOriginal: doc,
                  esRetorno18: true,
                  onConfirm: (items, total, motivo) => _runBackendAction(
                    () => _controller.createReturn(
                      docOriginal: doc,
                      itemsDevolver: items,
                      totalDevolucion: total,
                      motivo: motivo,
                    ),
                  ),
                ),
              );
              if (confirmed == true && mounted) {
                final control = (doc['numero_control'] ?? '').toString();
                await showFiscalSuccessDialog(
                  context,
                  title: 'Retorno emitido',
                  detail: control.isNotEmpty ? 'Factura: $control' : null,
                  message:
                      'El retorno de mercadería se registró correctamente y el historial ya se actualizó.',
                );
              }
            }
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final kpis = _controller.computeKpisForCurrentTab();
        final visible = _controller.currentTabFilteredDocs.length;
        final total = int.tryParse(
          _controller
                  .totalsByType?[DailyBookController
                      .types[_controller.selectedTab]
                      .code]
                  ?.toString() ??
              '',
        );
        final first = (_controller.currentPage - 1) * DailyBookController.limit + 1;
        final range = visible == 0
            ? '0 documentos'
            : total == null
            ? '$visible documentos'
            : '$first–${first + visible - 1} de $total documentos';

        return ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DailyBookHeader(
                  tabs: DailyBookController.types,
                  selectedTab: _controller.selectedTab,
                  counts: [
                    for (final (i, type) in DailyBookController.types.indexed)
                      _controller.hasDisplayedQuery
                          ? _controller.countForType(
                              type.code,
                              _controller.documentsByType[i].length,
                            )
                          : null,
                  ],
                  onSelectTab: (i) {
                    _tabController.animateTo(i);
                    _controller.selectTab(i);
                  },
                  searchController: _controller.searchController,
                  onSearchChanged: _controller.performSearch,
                  onSearchSubmitted: _controller.fetchDetail,
                  startDate: _controller.fechaInicio,
                  endDate: _controller.fechaFin,
                  hasDateFilter: _controller.hasDateFilter,
                  onPickStartDate: () => _pickDate(start: true),
                  onPickEndDate: () => _pickDate(start: false),
                  onClearDates: _controller.clearDates,
                  isBusy: _controller.isRefreshing || _controller.isLoading,
                  onRefresh: _controller.fetchDetail,
                  totalDocs: _controller.currentTabRawDocs.length,
                  approvedCount: kpis.approved,
                  returnedCount: kpis.returned,
                  incidentCount: kpis.incident,
                  totalAmount: kpis.totalNet,
                  statusFilter: _controller.statusFilter,
                  onStatusFilterChanged: _controller.setStatusFilter,
                ),
                const SizedBox(height: 12),
                if (_controller.isRefreshing)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    semanticsLabel: 'Actualizando historial',
                  ),
                Expanded(
                  child: _controller.isLoading
                      ? const DailyBookLoading()
                      : _controller.loadFailed
                      ? BillingErrorState(
                          message: 'Verifica tu conexión e intenta nuevamente.',
                          onRetry: _controller.fetchDetail,
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildListForTab(0),
                            _buildListForTab(1),
                            _buildListForTab(2),
                          ],
                        ),
                ),
                if (!_controller.isLoading && !_controller.loadFailed)
                  DailyBookFooter(
                    rangeLabel: range,
                    currentPage: _controller.currentPage,
                    totalPages: _controller.selectedTabPages,
                    onPageChanged: _controller.changePage,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
