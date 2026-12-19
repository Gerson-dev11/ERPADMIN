import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/utils/CustomToast.dart';

Future<void> showRetransmitDteModal({
  required BuildContext context,
  required Map<String, dynamic> document,
  required VoidCallback onSuccess,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _RetransmitDteDialog(
      document: document,
      onSuccess: onSuccess,
    ),
  );
}

class _RetransmitDteDialog extends StatefulWidget {
  const _RetransmitDteDialog({
    required this.document,
    required this.onSuccess,
  });

  final Map<String, dynamic> document;
  final VoidCallback onSuccess;

  @override
  State<_RetransmitDteDialog> createState() => _RetransmitDteDialogState();
}

class _RetransmitDteDialogState extends State<_RetransmitDteDialog> {
  final _formKey = GlobalKey<FormState>();

  late final bool _esCcf;
  late final String _codigoGeneracion;
  late final Map<String, dynamic>? _errorHacienda;

  late final TextEditingController _nombreCtrl;
  late final TextEditingController _docCtrl;
  late final TextEditingController _nrcCtrl;
  late final TextEditingController _codActCtrl;
  late final TextEditingController _descActCtrl;
  late final TextEditingController _deptoCtrl;
  late final TextEditingController _muniCtrl;
  late final TextEditingController _distritoCtrl;
  late final TextEditingController _complementoCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _correoCtrl;

  late List<({
    TextEditingController desc,
    TextEditingController cant,
    TextEditingController precio,
    String? sku,
    bool isDocena,
  })> _items;

  bool _regenerarNc = false;
  bool _editarReceptor = false;
  bool _editarProductos = false;
  bool _sending = false;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    final doc = widget.document;
    _esCcf = (doc['tipoDte'] ?? '').toString() == '03';
    _codigoGeneracion = (doc['codigo_generacion'] ?? '').toString().toUpperCase();
    _errorHacienda = doc['error_hacienda'] is Map
        ? Map<String, dynamic>.from(doc['error_hacienda'] as Map)
        : null;

    final rec = doc['receptorJson'] is Map
        ? Map<String, dynamic>.from(doc['receptorJson'] as Map)
        : <String, dynamic>{};
    final dir = rec['direccion'] is Map
        ? Map<String, dynamic>.from(rec['direccion'] as Map)
        : <String, dynamic>{};

    _nombreCtrl = TextEditingController(text: (rec['nombre'] ?? '').toString());
    _docCtrl = TextEditingController(
      text: (_esCcf ? (rec['nit'] ?? '') : (rec['numDocumento'] ?? '')).toString(),
    );
    _nrcCtrl = TextEditingController(text: (rec['nrc'] ?? '').toString());
    _codActCtrl = TextEditingController(text: (rec['codActividad'] ?? '').toString());
    _descActCtrl = TextEditingController(text: (rec['descActividad'] ?? '').toString());
    _deptoCtrl = TextEditingController(text: (dir['departamento'] ?? '').toString());
    _muniCtrl = TextEditingController(text: (dir['municipio'] ?? '').toString());
    _distritoCtrl = TextEditingController(text: (dir['distrito'] ?? '').toString());
    _complementoCtrl = TextEditingController(text: (dir['complemento'] ?? '').toString());
    _telCtrl = TextEditingController(text: (rec['telefono'] ?? '').toString());
    _correoCtrl = TextEditingController(text: (rec['correo'] ?? '').toString());

    final rawItems = (doc['detalles_productos'] as List?) ?? const [];
    _items = rawItems.map((raw) {
      final m = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      final cantidad = (num.tryParse((m['cantidad'] ?? 1).toString()) ?? 1).toInt();
      final isDocena = (m['uniMedida']?.toString() == '58') ||
          (m['descripcion'] ?? '').toString().toUpperCase().contains('(DOCENA)');
      final desc = (m['descripcion'] ?? '')
          .toString()
          .replaceAll(RegExp(r'\s*\(DOCENA\)\s*'), '')
          .trim();
      final rawPrecio = num.tryParse((m['precioUni'] ?? 0).toString()) ?? 0;
      final precioBruto = _esCcf
          ? double.parse((rawPrecio * 1.13).toStringAsFixed(2))
          : double.parse(rawPrecio.toStringAsFixed(2));
      return (
        desc: TextEditingController(text: desc),
        cant: TextEditingController(text: cantidad.toString()),
        precio: TextEditingController(text: precioBruto.toStringAsFixed(2)),
        sku: m['codigo']?.toString(),
        isDocena: isDocena,
      );
    }).toList();

    final codMsg = (_errorHacienda?['codigoMsg'] ?? '').toString();
    final errText = _buildErrorText(_errorHacienda).toLowerCase();
    _regenerarNc = codMsg == '004' ||
        errText.contains('numerocontrol') ||
        errText.contains('ya existe');
    _editarReceptor = _esCcf ||
        errText.contains('receptor') ||
        errText.contains('nit') ||
        errText.contains('nrc') ||
        errText.contains('actividad') ||
        errText.contains('direccion') ||
        errText.contains('distrito') ||
        errText.contains('municipio') ||
        errText.contains('departamento') ||
        errText.contains('correo') ||
        errText.contains('telefono');
    _editarProductos = errText.contains('cuerpodocumento') ||
        errText.contains('descripcion') ||
        errText.contains('precio') ||
        errText.contains('cantidad') ||
        errText.contains('resumen');
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _docCtrl.dispose();
    _nrcCtrl.dispose();
    _codActCtrl.dispose();
    _descActCtrl.dispose();
    _deptoCtrl.dispose();
    _muniCtrl.dispose();
    _distritoCtrl.dispose();
    _complementoCtrl.dispose();
    _telCtrl.dispose();
    _correoCtrl.dispose();
    for (final item in _items) {
      item.desc.dispose();
      item.cant.dispose();
      item.precio.dispose();
    }
    super.dispose();
  }

  String _buildErrorText(Map<String, dynamic>? err) {
    if (err == null) return '';
    final parts = <String>[];
    final cod = (err['codigoMsg'] ?? '').toString().trim();
    final desc = (err['descripcionMsg'] ?? '').toString().trim();
    if (cod.isNotEmpty || desc.isNotEmpty) {
      parts.add([if (cod.isNotEmpty) '[$cod]', if (desc.isNotEmpty) desc].join(' '));
    }
    final obs = err['observaciones'];
    if (obs is List && obs.isNotEmpty) {
      for (final o in obs) {
        final t = o?.toString().trim() ?? '';
        if (t.isNotEmpty) parts.add('• $t');
      }
    }
    return parts.join('\n');
  }

  Future<void> _submit() async {
    if (_sending || !_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _inlineError = null;
    });

    try {
      final docClean = _docCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      final telClean = _telCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      final correoClean = _correoCtrl.text.trim();

      final Map<String, dynamic> receptorPayload;
      if (_esCcf) {
        receptorPayload = {
          'nit': docClean,
          'nrc': _nrcCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
          'nombre': _nombreCtrl.text.trim(),
          'codActividad': _codActCtrl.text.trim(),
          'descActividad': _descActCtrl.text.trim(),
          'direccion': {
            'departamento': _deptoCtrl.text.trim().padLeft(2, '0'),
            'municipio': _muniCtrl.text.trim().padLeft(2, '0'),
            'distrito': _distritoCtrl.text.trim().padLeft(2, '0'),
            'complemento': _complementoCtrl.text.trim(),
          },
          if (telClean.isNotEmpty) 'telefono': telClean,
          if (correoClean.isNotEmpty) 'correo': correoClean,
        };
      } else {
        receptorPayload = {
          'nombre': _nombreCtrl.text.trim().isEmpty
              ? 'CONSUMIDOR FINAL'
              : _nombreCtrl.text.trim().toUpperCase(),
          'tipoDocumento': docClean.length == 9
              ? '13'
              : (docClean.length == 14 ? '36' : null),
          'numDocumento': docClean.isEmpty ? null : docClean,
          'telefono': telClean.isEmpty ? null : telClean,
          'correo': correoClean.isEmpty ? null : correoClean,
          if (_complementoCtrl.text.trim().isNotEmpty)
            'direccion': {
              'departamento': _deptoCtrl.text.trim().padLeft(2, '0'),
              'municipio': _muniCtrl.text.trim().padLeft(2, '0'),
              'distrito': _distritoCtrl.text.trim().padLeft(2, '0'),
              'complemento': _complementoCtrl.text.trim(),
            },
        };
      }

      final payload = <String, dynamic>{
        'codigoGeneracion': _codigoGeneracion,
        'regenerarNumeroControl': _regenerarNc,
        if (_editarReceptor) 'receptor': receptorPayload,
        if (_editarProductos && _items.isNotEmpty)
          'productos': _items
              .map(
                (it) => {
                  'cantidad': int.tryParse(it.cant.text.trim()) ?? 1,
                  'sku': (it.sku == null || it.sku!.trim().isEmpty)
                      ? null
                      : it.sku!.trim(),
                  'descripcion': it.desc.text.trim(),
                  'precioUni': double.tryParse(it.precio.text.trim()) ?? 0.01,
                  'isDocena': it.isDocena,
                },
              )
              .toList(),
      };

      final response = await apiClient
          .post(
            Uri.parse('${ApiConstants.facturacion}/retransmitir'),
            headers: ApiConstants.defaultHeaders,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 25));

      final body = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        Navigator.of(context).pop();
        ToastService.showSuccess(
          context,
          'Documento retransmitido y aprobado correctamente.',
        );
        widget.onSuccess();
        return;
      }

      final msg = (body['mensaje'] ?? body['error'] ?? 'Rechazado por Hacienda')
          .toString();
      final obs = body['observaciones'];
      final extra = obs is List && obs.isNotEmpty
          ? '\n${obs.map((e) => '• $e').join('\n')}'
          : '';
      if (mounted) {
        setState(() => _inlineError = '$msg$extra');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _inlineError = 'Error al retransmitir: $e');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final errorSummary = _inlineError ?? _buildErrorText(_errorHacienda);

    return WorkDialog(
      title: 'Retransmitir documento',
      subtitle:
          '${_esCcf ? 'Crédito Fiscal (DTE-03)' : 'Consumidor Final (DTE-01)'} · $_codigoGeneracion',
      icon: Icons.send_rounded,
      width: 660,
      busy: _sending,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (errorSummary.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.errorContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.error.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Respuesta / Error de Hacienda',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onErrorContainer,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      errorSummary,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Regenerar número de control'),
              subtitle: const Text(
                'Actívalo si Hacienda indicó número de control duplicado (código 004).',
              ),
              value: _regenerarNc,
              onChanged: _sending
                  ? null
                  : (v) => setState(() => _regenerarNc = v),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Editar datos del receptor / cliente'),
              value: _editarReceptor,
              onChanged: _sending
                  ? null
                  : (v) => setState(() => _editarReceptor = v),
            ),
            if (_editarReceptor) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _nombreCtrl,
                      enabled: !_sending,
                      decoration: const InputDecoration(labelText: 'Nombre / Razón social'),
                      validator: (v) => _esCcf && (v == null || v.trim().length < 2)
                          ? 'Requerido'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _docCtrl,
                      enabled: !_sending,
                      decoration: InputDecoration(
                        labelText: _esCcf ? 'NIT / DUI' : 'DUI / NIT',
                      ),
                      validator: (v) {
                        if (!_esCcf) return null;
                        final d = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                        return (d.length != 9 && d.length != 14)
                            ? '9 o 14 dígitos'
                            : null;
                      },
                    ),
                  ),
                ],
              ),
              if (_esCcf) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _nrcCtrl,
                        enabled: !_sending,
                        decoration: const InputDecoration(labelText: 'NRC'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Requerido'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _codActCtrl,
                        enabled: !_sending,
                        decoration: const InputDecoration(labelText: 'Cód. Actividad'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Requerido'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _descActCtrl,
                        enabled: !_sending,
                        decoration: const InputDecoration(labelText: 'Descripción actividad'),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Requerido'
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _deptoCtrl,
                      enabled: !_sending,
                      decoration: const InputDecoration(labelText: 'Depto (ej. 11)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _muniCtrl,
                      enabled: !_sending,
                      decoration: const InputDecoration(labelText: 'Muni (ej. 25)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _distritoCtrl,
                      enabled: !_sending,
                      decoration: const InputDecoration(labelText: 'Distrito (ej. 20)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _complementoCtrl,
                enabled: !_sending,
                decoration: const InputDecoration(labelText: 'Complemento de dirección'),
                validator: (v) => _esCcf && (v == null || v.trim().isEmpty)
                    ? 'Requerido'
                    : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _telCtrl,
                      enabled: !_sending,
                      decoration: const InputDecoration(labelText: 'Teléfono'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _correoCtrl,
                      enabled: !_sending,
                      decoration: const InputDecoration(labelText: 'Correo electrónico'),
                    ),
                  ),
                ],
              ),
            ],
            if (_items.isNotEmpty) ...[
              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Editar productos / ítems del documento'),
                value: _editarProductos,
                onChanged: _sending
                    ? null
                    : (v) => setState(() => _editarProductos = v),
              ),
              if (_editarProductos)
                ..._items.map(
                  (it) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            controller: it.desc,
                            enabled: !_sending,
                            decoration: const InputDecoration(labelText: 'Descripción'),
                            validator: (v) => (v == null || v.trim().length < 5)
                                ? 'Mín. 5 caracteres'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 72,
                          child: TextFormField(
                            controller: it.cant,
                            enabled: !_sending,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Cant.'),
                            validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                                ? '>0'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 96,
                          child: TextFormField(
                            controller: it.precio,
                            enabled: !_sending,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(labelText: 'Precio'),
                            validator: (v) =>
                                (double.tryParse(v ?? '') ?? 0) <= 0
                                ? '>0'
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _sending ? null : _submit,
          icon: const Icon(Icons.send_rounded, size: 18),
          label: Text(_sending ? 'Retransmitiendo…' : 'Retransmitir a Hacienda'),
        ),
      ],
    );
  }
}
