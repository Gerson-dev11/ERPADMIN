import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:frenzos/modules/clientes/Modals/catalogos_direccion.dart';

import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/modules/historial/presentation/modals/fiscal_dialog_shell.dart';
import 'package:frenzos/modules/historial/presentation/modals/hacienda_verification_modal.dart';
import 'package:frenzos/modules/historial/presentation/modals/invalidation_modal.dart';
import 'package:frenzos/modules/historial/presentation/widgets/hacienda_document_list.dart';



class InvoiceDetailModal extends StatelessWidget {
  const InvoiceDetailModal({
    super.key,
    required this.doc,
    required this.tipoDte,
    required this.tipoLabel,
    required this.receptorJson,
    required this.emisorJson,
    required this.identificacionJson,
    this.onClose,
  });

  final Map<String, dynamic> doc;
  final String tipoDte;
  final String tipoLabel;
  final Map<String, dynamic> receptorJson;
  final Map<String, dynamic> emisorJson;
  final Map<String, dynamic> identificacionJson;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final rawItems = documentDetails(doc['detalles_json'])['cuerpoDocumento'];
    final rawReturns = doc['retornos'];
    final control = doc['numero_control'] ?? identificacionJson['numeroControl'];
    return DocumentReader(
      title: tipoDte == '01'
          ? 'Factura de consumidor final · DTE-01'
          : 'Comprobante de crédito fiscal · DTE-03',
      type: '${documentValue(control)} · ${documentDate(doc['fecha'])}',
      status: (doc['estado'] ?? 'APROBADO').toString().toUpperCase(),
      date: doc['fecha'],
      recipient: doc['cliente'] ?? receptorJson['nombre'],
      totalLabel: 'Total pagado',
      total: doc['total'],
      taxFields: {
        'Gravado': doc['gravada'],
        if (tipoDte != '01') 'IVA': doc['iva'],
      },
      identifiers: {
        'N.º de control':
            doc['numero_control'] ?? identificacionJson['numeroControl'],
        'UUID':
            doc['codigo_generacion'] ?? identificacionJson['codigoGeneracion'],
        'Sello de recepción': doc['sello_recepcion'],
        if (doc['observaciones_hacienda'] case final observations?)
          'Observaciones de Hacienda': observations,
      },
      parties: {
        'Receptor': {
          'Nombre': doc['cliente'] ?? receptorJson['nombre'],
          'Documento':
              receptorJson['numDocumento'] ??
              receptorJson['nit'] ??
              doc['num_documento'] ??
              doc['documento_cliente'],
          'Correo': receptorJson['correo'],
          if (CatalogosDireccion.desdeMapa(receptorJson['direccion'])
              case final dir?)
            'Dirección': dir,
        },
        'Emisor': {
          'Nombre': emisorJson['nombre'],
          'NIT': emisorJson['nit'],
          'Correo': emisorJson['correo'],
          if (CatalogosDireccion.desdeMapa(emisorJson['direccion'])
              case final dir?)
            'Dirección': dir,
        },
      },
      items: rawItems is List ? rawItems.whereType<Map>().toList() : const [],
      returns: rawReturns is List
          ? rawReturns.whereType<Map>().toList()
          : const [],
      inlineClose: onClose,
    );
  }
}



class CreditNoteDetailModal extends StatelessWidget {
  const CreditNoteDetailModal({super.key, required this.nota, this.onClose});

  final Map<String, dynamic> nota;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final details = documentDetails(nota['detalles'] ?? nota['detalles_json']);
    final customer = details['receptor'] is Map
        ? details['receptor'] as Map
        : const {};
    final rawItems = details['cuerpoDocumento'] ?? details['items'];
    final stock = nota['revertio_stock'];
    final name =
        customer['nombre'] ?? nota['cliente'] ?? nota['receptor_nombre'];
    return DocumentReader(
      title: 'Nota de crédito',
      type: 'DTE-05',
      status: (nota['estado'] ?? nota['estado_hacienda'] ?? 'APROBADO')
          .toString()
          .toUpperCase(),
      date: nota['fecha'],
      recipient: name,
      totalLabel: 'Total acreditado',
      total: nota['monto_total'] ?? nota['total'] ?? nota['total_pagar'],
      taxFields: {
        'Gravado': nota['total_gravada'] ?? nota['gravada'],
        'IVA': nota['total_iva'] ?? nota['iva'],
      },
      identifiers: {
        'N.º de control': nota['numero_control'],
        'UUID': nota['codigo_generacion'],
        'Sello de recepción': nota['sello_recepcion'],
        'Documento original': nota['documento_original'],
        'UUID original': nota['uuid_original'],
        'Motivo': nota['motivo'] ?? nota['motivo_anulacion'],
        'Vendedor': nota['vendedor'],
      },
      parties: {
        'Receptor': {
          'Nombre': name,
          'Correo': customer['correo'] ?? nota['correo_receptor'],
          'Teléfono': customer['telefono'],
          if (CatalogosDireccion.desdeMapa(customer['direccion'])
              case final dir?)
            'Dirección': dir,
        },
      },
      items: rawItems is List ? rawItems.whereType<Map>().toList() : const [],
      stock: stock == null ? null : stock == true || stock.toString() == '1',
      inlineClose: onClose,
    );
  }
}



class DocumentReader extends StatelessWidget {
  const DocumentReader({
    super.key,
    required this.title,
    required this.type,
    required this.status,
    required this.date,
    required this.recipient,
    required this.totalLabel,
    required this.total,
    required this.taxFields,
    required this.parties,
    required this.identifiers,
    required this.items,
    this.returns = const [],
    this.stock,
    this.inlineClose,
  });

  final String title;
  final String type;
  final String status;
  final Object? date;
  final Object? recipient;
  final String totalLabel;
  final Object? total;
  final Map<String, Object?> taxFields;
  final Map<String, Map<String, Object?>> parties;
  final Map<String, Object?> identifiers;
  final List<Map> items;
  final List<Map> returns;
  final bool? stock;
  final VoidCallback? inlineClose;

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.toUpperCase();
    final isRejected = normalizedStatus.contains('RECHAZ');
    final rejectionReason =
        identifiers['Observaciones de Hacienda'] ??
        identifiers['Motivo'];
    final rawReason = documentValue(rejectionReason);
    final hasObservations =
        isRejected || (rawReason != '—' && rawReason != '[]');
    final control = identifiers['N.º de control'];
    final uuid = identifiers['UUID'];
    final seal = identifiers['Sello de recepción'];
    final receptorMap = parties['Receptor'] ?? const <String, Object?>{};
    final emisorMap = parties['Emisor'] ?? const <String, Object?>{};
    final controlText = documentValue(control);
    final dateText = documentDate(date);
    final stockText = stock == null
        ? null
        : (stock! ? 'Inventario revertido' : 'Inventario sin revertir');
    final headerSubtitle = [
      if (controlText != '—') controlText else type,
      if (dateText != '—') dateText,
      if (stockText != null) stockText,
    ].join(' · ');

    void copyValue(String label, Object? raw) {
      final text = documentValue(raw);
      if (text == '—') return;
      Clipboard.setData(ClipboardData(text: text)).then((_) {
        if (!context.mounted) return;
        ToastService.showInfo(context, '$label copiado al portapapeles.');
      });
    }

    Widget copyRow(String label, Object? raw, {bool canCopy = false}) {
      final value = documentValue(raw);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 156,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: SelectableText(
                      value,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (canCopy && value != '—') ...[
                    SizedBox(width: 6),
                    Tooltip(
                      message: 'Copiar ${label == 'Código de generación' ? 'UUID' : label}',
                      child: InkWell(
                        onTap: () => copyValue(label, raw),
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.copy_rounded,
                            size: 14,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    Widget partySection({
      required String heading,
      required IconData headingIcon,
      required String name,
      required List<(String, Object?)> details,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(headingIcon, size: 15, color: const Color(0xFF12589D)),
              SizedBox(width: 6),
              Text(
                heading,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          SizedBox(height: 3),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 4),
          for (final (k, v) in details)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '$k: ${documentValue(v) == '—' ? 'No registrado' : documentValue(v)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      );
    }

    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 600;
          final compactTable = constraints.maxWidth < 460;

          final receptorCard = partySection(
            heading: 'RECEPTOR',
            headingIcon: Icons.person_outline_rounded,
            name: documentValue(receptorMap['Nombre'] ?? recipient),
            details: [
              ('Documento', receptorMap['Documento'] ?? receptorMap['NIT']),
              ('Correo', receptorMap['Correo']),
              if (receptorMap.containsKey('Teléfono'))
                ('Teléfono', receptorMap['Teléfono']),
              if (receptorMap.containsKey('Dirección'))
                ('Dirección', receptorMap['Dirección']),
            ],
          );

          final emisorCard = partySection(
            heading: 'EMISOR',
            headingIcon: Icons.business_outlined,
            name: documentValue(emisorMap['Nombre']) == '—'
                ? 'FRENZOS'
                : documentValue(emisorMap['Nombre']),
            details: [
              ('NIT', emisorMap['NIT']),
              ('Correo', emisorMap['Correo']),
              if (emisorMap.containsKey('Dirección'))
                ('Dirección', emisorMap['Dirección']),
            ],
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hasObservations) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rawReason == '—' || rawReason == '[]'
                              ? 'Documento rechazado por el Ministerio de Hacienda.'
                              : '${isRejected ? 'Motivo de rechazo' : 'Observaciones'}: $rawReason',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF7F1D1D),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 8),
              ],
              copyRow('UUID', uuid, canCopy: true),
              if (identifiers['Documento original'] != null)
                copyRow(
                  'Documento original',
                  identifiers['Documento original'],
                ),
              if (identifiers['Motivo'] != null && !isRejected)
                copyRow('Motivo', identifiers['Motivo']),
              SizedBox(height: 6),
              Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
              const SizedBox(height: 8),
              // Receptor (izquierda) y Emisor (derecha)
              if (wide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: receptorCard),
                      const SizedBox(width: 12),
                      Expanded(child: emisorCard),
                    ],
                  ),
                )
              else ...[
                receptorCard,
                SizedBox(height: 8),
                emisorCard,
              ],
              SizedBox(height: 12),
              // Detalle del comprobante (tabla a todo el ancho)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Detalle del comprobante',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    '${items.length} ${items.length == 1 ? 'producto' : 'productos'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Container(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'DESCRIPCIÓN / SKU',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.4,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (!compactTable) ...[
                            SizedBox(
                              width: 72,
                              child: Text(
                                'CANT.',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 96,
                              child: Text(
                                'P. UNIT.',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                          SizedBox(
                            width: 96,
                            child: Text(
                              'TOTAL',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.4,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                    if (items.isEmpty)
                      Padding(
                        padding: EdgeInsets.all(18),
                        child: Text(
                          'Este documento no contiene un detalle de productos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      documentValue(items[i]['descripcion']),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(context).colorScheme.onSurface,
                                      ),
                                    ),
                                    SizedBox(height: 1),
                                    Text(
                                      compactTable
                                          ? '${documentValue(items[i]['codigo'])} · ${_documentNumber.format(documentAmount(items[i]['cantidad']))} × ${documentCurrency.format(documentAmount(items[i]['precioUni']))}'
                                          : documentValue(items[i]['codigo']),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!compactTable) ...[
                                SizedBox(
                                  width: 72,
                                  child: Text(
                                    _documentNumber.format(
                                      documentAmount(items[i]['cantidad']),
                                    ),
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Theme.of(context).colorScheme.onSurface,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 96,
                                  child: Text(
                                    documentCurrency.format(
                                      documentAmount(items[i]['precioUni']),
                                    ),
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Theme.of(context).colorScheme.onSurface,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              SizedBox(
                                width: 96,
                                child: Text(
                                  documentCurrency.format(
                                    documentAmount(
                                      items[i]['ventaGravada'] ??
                                          items[i]['subtotal'],
                                    ),
                                  ),
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.onSurface,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                  ],
                ),
              ),
              if (returns.isNotEmpty) ...[
                SizedBox(height: 18),
                Text(
                  'Retornos (${returns.length})',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < returns.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'UUID: ${documentValue(returns[i]['codigo_generacion'])}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  DteStatusBadge(
                                    status: (returns[i]['estado'] ?? '')
                                        .toString()
                                        .toUpperCase(),
                                  ),
                                  Text(
                                    documentDate(
                                      returns[i]['fecha'] ??
                                          returns[i]['created_at'],
                                    ),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    documentCurrency.format(
                                      documentAmount(
                                        returns[i]['total_pagar'] ??
                                            returns[i]['total'],
                                      ),
                                    ),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Sello: ${documentValue(returns[i]['sello_recepcion'])}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 6,
                children: [
                  Text(
                    'Contado · Efectivo · USD${documentValue(seal) != '—' ? ' · Sello: ${documentValue(seal)}' : ''}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Wrap(
                    spacing: 14,
                    children: [
                      for (final entry in taxFields.entries)
                        Text(
                          '${entry.key}: ${documentCurrency.format(documentAmount(entry.value))}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
    final footer = LayoutBuilder(
      builder: (context, constraints) {
        final closeButton = FilledButton(
          onPressed: inlineClose ?? () => Navigator.of(context).pop(),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF12589D),
            foregroundColor: Theme.of(context).colorScheme.surface,
            elevation: 0,
            minimumSize: const Size(0, 40),
            maximumSize: const Size(double.infinity, 40),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text('Cerrar'),
        );
        final totalSummary = Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '${totalLabel.toUpperCase()}: ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              documentCurrency.format(documentAmount(total)),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF12589D),
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        );
        return Row(
          children: [
            Expanded(child: totalSummary),
            const SizedBox(width: 16),
            closeButton,
          ],
        );
      },
    );
    if (inlineClose case final close?) {
      return FiscalPane(
        title: title,
        subtitle: headerSubtitle,
        icon: Icons.receipt_long_outlined,
        close: close,
        closeLabel: 'Cerrar detalle',
        headerTrailing: DteStatusBadge(status: status),
        body: body,
        footer: footer,
      );
    }
    return FiscalDialog(
      title: title,
      subtitle: headerSubtitle,
      maxWidth: 1180,
      icon: Icons.receipt_long_outlined,
      closeLabel: 'Cerrar detalle',
      headerTrailing: DteStatusBadge(status: status),
      body: body,
      footer: footer,
    );
  }
}

class _DocumentMetadata extends StatelessWidget {
  const _DocumentMetadata({required this.parties, required this.identifiers});

  final Map<String, Map<String, Object?>> parties;
  final Map<String, Object?> identifiers;

  static const _copyableKeys = {
    'N.º de control',
    'UUID',
    'UUID original',
    'Sello de recepción',
  };

  @override
  Widget build(BuildContext context) {
    final entries = identifiers.entries.toList();
    final partyList = parties.entries.toList();
    return ListView(
      padding: const EdgeInsets.all(28),
      children: [
        Text(
          'IDENTIFICACIÓN DEL DTE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCols = constraints.maxWidth >= 500;
            const gap = 24.0;
            final cardWidth = twoCols
                ? (constraints.maxWidth - gap) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: gap,
              runSpacing: 18,
              children: [
                for (final field in entries)
                  _IdentifierCard(
                    width: cardWidth,
                    label: field.key,
                    value: documentValue(field.value),
                    canCopy:
                        field.value != null &&
                        documentValue(field.value) != '—' &&
                        _copyableKeys.contains(field.key),
                  ),
              ],
            );
          },
        ),
        if (partyList.isNotEmpty) ...[
          SizedBox(height: 24),
          Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
          SizedBox(height: 24),
          for (var i = 0; i < partyList.length; i++) ...[
            DocumentDetailSection(
              title: partyList[i].key,
              fields: partyList[i].value,
            ),
            if (i < partyList.length - 1) ...[
              SizedBox(height: 20),
              Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
              const SizedBox(height: 20),
            ],
          ],
        ],
      ],
    );
  }
}

class _IdentifierCard extends StatelessWidget {
  const _IdentifierCard({
    required this.width,
    required this.label,
    required this.value,
    required this.canCopy,
  });

  final double width;
  final String label;
  final String value;
  final bool canCopy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 4),
                SelectableText(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (canCopy) ...[
            SizedBox(width: 8),
            Tooltip(
              message: 'Copiar $label',
              child: IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: value));
                  if (context.mounted) {
                    ToastService.showInfo(context, '$label copiado');
                  }
                },
                icon: Icon(
                  Icons.copy_rounded,
                  size: 15,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class DocumentTotal extends StatelessWidget {
  const DocumentTotal({
    super.key,
    required this.label,
    required this.amount,
    this.supporting = const {},
  });

  final String label;
  final Object? amount;
  final Map<String, Object?> supporting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 6,
      children: [
        for (final field in supporting.entries)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                field.key,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                documentCurrency.format(documentAmount(field.value)),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurface,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              amount == null
                  ? '—'
                  : documentCurrency.format(documentAmount(amount)),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: const Color(0xFF09090B),
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}




final documentCurrency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
final _documentNumber = NumberFormat.decimalPattern('en_US');

String documentValue(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? '—' : text;
}

double documentAmount(Object? value) => double.tryParse(value.toString()) ?? 0;

String documentDate(Object? value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  if (date == null) return documentValue(value);
  return DateFormat(
    'dd/MM/yyyy HH:mm',
  ).format(date.isUtc ? date.subtract(const Duration(hours: 6)) : date);
}

Map documentDetails(Object? value) {
  try {
    final result = value is String ? jsonDecode(value) : value;
    return result is Map ? result : const {};
  } on FormatException {
    return const {};
  }
}

class DocumentDetailSection extends StatelessWidget {
  const DocumentDetailSection({
    super.key,
    required this.title,
    required this.fields,
    this.copyable = const {},
  });

  final String title;
  final Map<String, Object?> fields;
  final Set<String> copyable;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width < 460
                ? 1
                : width < 740
                ? 2
                : 3;
            return Wrap(
              spacing: 16,
              runSpacing: 14,
              children: [
                for (final field in fields.entries)
                  SizedBox(
                    width: (width - 16 * (columns - 1)) / columns,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                field.key,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                              ),
                              SizedBox(height: 2),
                              SelectableText(
                                documentValue(field.value),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (copyable.contains(field.key) &&
                            documentValue(field.value) != '—')
                          IconButton(
                            tooltip: 'Copiar ${field.key}',
                            visualDensity: VisualDensity.compact,
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(
                                  text: documentValue(field.value),
                                ),
                              );
                              if (context.mounted) {
                                ToastService.showInfo(
                                  context,
                                  '${field.key} copiado',
                                );
                              }
                            },
                            icon: Icon(
                              Icons.copy_outlined,
                              size: 16,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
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

class DocumentProductList extends StatelessWidget {
  const DocumentProductList({super.key, required this.items});

  final List<Map> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Este documento no contiene un detalle de productos.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final amountStyle = theme.textTheme.bodyMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: FontWeight.w700,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 530;
        Widget columns(
          String quantity,
          String price,
          String amount, {
          TextStyle? style,
        }) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (width, value) in [
              (72.0, quantity),
              (94.0, price),
              (100.0, amount),
            ])
              SizedBox(
                width: width,
                child: Text(value, textAlign: TextAlign.end, style: style),
              ),
          ],
        );
        return Column(
          children: [
            if (wide) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 16, 28, 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(
                        'Código',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Producto',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    columns(
                      'Cantidad',
                      'Precio unit.',
                      'Subtotal',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
            ],
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 12),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final code = documentValue(item['codigo']);
                  final quantity = _documentNumber.format(
                    documentAmount(item['cantidad']),
                  );
                  final price = documentCurrency.format(
                    documentAmount(item['precioUni']),
                  );
                  final amount = documentCurrency.format(
                    documentAmount(item['ventaGravada'] ?? item['subtotal']),
                  );
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        if (wide) ...[
                          SizedBox(
                            width: 96,
                            child: Text(
                              code,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: secondary?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                documentValue(item['descripcion']),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              if (!wide && code != '—')
                                Text(code, style: secondary),
                              if (!wide)
                                Text('$quantity × $price', style: secondary),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (wide)
                          columns(quantity, price, amount, style: amountStyle)
                        else
                          Text(amount, style: amountStyle),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class FiscalDocumentReference extends StatelessWidget {
  const FiscalDocumentReference({
    super.key,
    required this.recipient,
    required this.number,
    this.supplement,
  });

  final Object? recipient;
  final Object? number;
  final String? supplement;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.receipt_long_outlined,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 20,
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                documentValue(recipient),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 2),
              SelectableText(
                documentValue(number),
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (supplement case final info?) ...[
                SizedBox(height: 2),
                Text(
                  info,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}


/// Modal launchers and builders for [DailyBookView].
abstract final class DailyBookModals {
  static Widget buildDocumentDetail(
    Map<String, dynamic> doc,
    String typeLabel, {
    VoidCallback? close,
  }) {
    if (typeLabel == 'NOTA DE CRÉDITO') {
      return CreditNoteDetailModal(nota: doc, onClose: close);
    }
    Map<String, dynamic> details = {};
    try {
      if (doc['detalles_json'] is String) {
        details = Map<String, dynamic>.from(json.decode(doc['detalles_json']));
      }
    } on FormatException {
      // Historic documents can lack the original payload.
    }
    Map<String, dynamic> section(String name) {
      final value = details[name];
      return value is Map ? Map<String, dynamic>.from(value) : {};
    }

    return InvoiceDetailModal(
      doc: doc,
      tipoDte: typeLabel == 'CONSUMIDOR FINAL' ? '01' : '03',
      tipoLabel: typeLabel,
      receptorJson: section('receptor'),
      emisorJson: section('emisor'),
      identificacionJson: section('identificacion'),
      onClose: close,
    );
  }

  static void showDocumentDetail(
    BuildContext context,
    Map<String, dynamic> doc,
    String typeLabel,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) => buildDocumentDetail(doc, typeLabel),
    );
  }

  static Future<bool?> showInvalidation(
    BuildContext context, {
    required dynamic doc,
    required String tipoDte,
    required String tipoLabel,
    required Future<String?> Function(
      String codigoGeneracion,
      String motivo,
      String responsable,
      String docResponsable,
    )
    onConfirm,
  }) {
    final total =
        double.tryParse(
          (doc['total'] ?? doc['total_retornado'] ?? doc['monto_total'] ?? 0)
              .toString(),
        ) ??
        0;
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => InvalidationModal(
        tipoLabel: '$tipoLabel · DTE-$tipoDte',
        numeroControl:
            (doc['numero_control'] ?? doc['evento_retorno_id'] ?? '—')
                .toString(),
        clienteNombre: (doc['cliente'] ?? 'Consumidor final').toString(),
        total: total,
        fecha: doc['fecha'],
        uuid: (doc['codigo_generacion'] ?? doc['evento_retorno_id'] ?? '')
            .toString(),
        onConfirm: onConfirm,
      ),
    );
  }

  static void showReturnsList(
    BuildContext context, {
    required Map<String, dynamic> doc,
    required List<dynamic> allReturns,
    required bool readOnly,
    required void Function(Map<String, dynamic> entry) onInvalidateReturn,
    void Function(Map<String, dynamic> entry)? onVerifyReturn,
    String title = 'Retornos de la factura',
    String emptyMessage = 'No hay retornos vinculados a esta factura.',
    String actionLabel = 'Invalidar retorno',
  }) {
    final code = (doc['codigo_generacion'] ?? '').toString().toUpperCase();
    final rawReturns = doc['retornos'];
    final returns = rawReturns is List
        ? rawReturns.whereType<Map>().toList()
        : <Map>[];
    if (returns.isEmpty) {
      returns.addAll(
        allReturns.whereType<Map>().where((entry) {
          final orig = (entry['codigo_generacion_original'] ??
                  entry['codigo_generacion_doc'] ??
                  entry['uuid_original'] ??
                  entry['dte_original_codigo'] ??
                  '')
              .toString()
              .toUpperCase();
          return orig.isNotEmpty && orig == code;
        }),
      );
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => FiscalDialog(
        title: title,
        subtitle: documentValue(doc['numero_control']),
        icon: Icons.assignment_return_outlined,
        width: 540,
        body: returns.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(emptyMessage),
                ),
              )
            : ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(28),
                itemCount: returns.length,
                separatorBuilder: (_, _) => Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
                ),
                itemBuilder: (context, index) {
                  final entry = Map<String, dynamic>.from(returns[index]);
                  final status = (entry['estado'] ?? 'APROBADO')
                      .toString()
                      .toUpperCase();
                  final canInvalidate =
                      !readOnly &&
                      !const {
                        'INVALIDADO',
                        'ANULADO',
                        'RECHAZADO',
                        'RECHAZADO_MH',
                      }.contains(status);
                  final entryCode =
                      entry['codigo_generacion'] ?? entry['evento_retorno_id'];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        documentValue(entryCode),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          DteStatusBadge(status: status),
                          Text(
                            documentCurrency.format(
                              documentAmount(
                                entry['total'] ??
                                    entry['total_pagar'] ??
                                    entry['total_retornado'],
                              ),
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      if ((onVerifyReturn != null && entryCode != null) ||
                          (canInvalidate && entryCode != null)) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (onVerifyReturn != null && entryCode != null)
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.of(dialogContext).pop();
                                  onVerifyReturn(entry);
                                },
                                icon: const Icon(
                                  Icons.verified_outlined,
                                  size: 16,
                                ),
                                label: const Text('Verificar en Hacienda'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            if (canInvalidate && entryCode != null)
                              FilledButton(
                                onPressed: () {
                                  Navigator.of(dialogContext).pop();
                                  onInvalidateReturn(entry);
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFDC2626),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  minimumSize: const Size(0, 40),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(actionLabel),
                              ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
      ),
    );
  }

  static Future<void> showPublicVerification(
    BuildContext context, {
    required Future<Map<String, dynamic>> result,
    required String generationCode,
    Uri? portalUri,
    VoidCallback? onViewDetail,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => HaciendaVerificationDialog(
        result: result,
        generationCode: generationCode,
        portalUri: portalUri,
        onViewDetail: onViewDetail,
      ),
    );
  }
}
