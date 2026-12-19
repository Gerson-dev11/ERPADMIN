import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frenzos/modules/historial/presentation/modals/fiscal_dialog_shell.dart';
import 'package:frenzos/modules/historial/presentation/modals/document_detail_modal.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';

class CreditNoteModal extends StatefulWidget {
  final dynamic docOriginal;
  final Future<String?> Function(
    List<Map<String, dynamic>> itemsDevolver,
    double totalDevolucion,
    String motivo,
  )
  onConfirm;
  final bool esRetorno18;

  const CreditNoteModal({
    super.key,
    required this.docOriginal,
    required this.onConfirm,
    this.esRetorno18 = false,
  });

  @override
  State<CreditNoteModal> createState() => _CreditNoteModalState();
}

class _CreditNoteModalState extends State<CreditNoteModal> {
  // Datos procesados
  Map<String, dynamic> _receptor = {};
  String _codigoGeneracion = "";
  String _selloRecepcion = "";
  String _fechaEmision = "";

  // Lógica de productos
  List<Map<String, dynamic>> _productos = [];
  final List<TextEditingController> _cantidadControllers = [];
  final List<FocusNode> _cantidadFocusNodes = [];
  double _totalDevolucion = 0.0;
  String _motivoSeleccionado = "01";
  bool _submitting = false;
  String? _submitError;

  final List<Map<String, String>> _motivos = [
    {"codigo": "01", "descripcion": "Devolución de mercadería"},
    {"codigo": "02", "descripcion": "Descuento otorgado"},
    {"codigo": "03", "descripcion": "Rebaja o bonificación"},
    {"codigo": "04", "descripcion": "Ajuste de precio"},
    {"codigo": "05", "descripcion": "Ajuste por error facturación"},
    {"codigo": "06", "descripcion": "Diferencia en cantidades"},
    {"codigo": "07", "descripcion": "Productos defectuosos"},
  ];

  @override
  void initState() {
    super.initState();
    _procesarDocumentoOriginal();
  }

  void _procesarDocumentoOriginal() {
    try {
      Map<String, dynamic> detalles = {};
      final rawDetalles =
          widget.docOriginal['detalles_json'] ?? widget.docOriginal['detalles'];

      if (rawDetalles != null) {
        if (rawDetalles is String) {
          detalles = json.decode(rawDetalles);
        } else if (rawDetalles is Map) {
          detalles = Map<String, dynamic>.from(rawDetalles);
        }
      }

      Map<String, dynamic> dteReal = detalles.containsKey('dte')
          ? Map<String, dynamic>.from(detalles['dte'])
          : detalles;

      setState(() {
        _receptor = dteReal['receptor'] ?? {};

        _codigoGeneracion =
            widget.docOriginal['codigo_generacion'] ??
            dteReal['identificacion']?['codigoGeneracion'] ??
            "N/A";

        _selloRecepcion =
            widget.docOriginal['sello_recepcion'] ?? "CONTINGENCIA";

        String? fechaSugerida =
            widget.docOriginal['fecha']?.toString() ??
            dteReal['identificacion']?['fecEmi']?.toString();

        if (fechaSugerida != null &&
            fechaSugerida.isNotEmpty &&
            fechaSugerida != "Pendiente") {
          _fechaEmision = fechaSugerida;
        } else {
          _fechaEmision = DateTime.now().toIso8601String();
        }

        if (dteReal['cuerpoDocumento'] != null) {
          List<dynamic> itemsRaw = dteReal['cuerpoDocumento'];

          _cantidadControllers.clear();
          _cantidadFocusNodes.clear();

          _productos = itemsRaw.asMap().entries.map((entry) {
            final item = entry.value;
            final controller = TextEditingController(text: "0");
            final focusNode = FocusNode();

            controller.addListener(() => _actualizarTotal());
            _cantidadControllers.add(controller);
            _cantidadFocusNodes.add(focusNode);

            // 🔴 2. LECTURA DE LA CANTIDAD DEVUELTA
            // NOTA: Ajusta 'cantidad_devuelta' por el nombre exacto de la llave
            // que tu compañero de backend decida enviarte (lo verás en el debugPrint).
            final double devueltos =
                double.tryParse(
                  item['cantidad_devuelta']?.toString() ??
                      item['devueltos']?.toString() ??
                      '0',
                ) ??
                0.0;

            return {
              'index': entry.key,
              'numItem': item['numItem'],
              'codigo': item['codigo']?.toString() ?? '',
              'descripcion':
                  item['descripcion']?.toString().toUpperCase() ??
                  'SIN DESCRIPCIÓN',
              'precioUni':
                  double.tryParse(item['precioUni']?.toString() ?? '0') ?? 0.0,
              'cantidadOriginal':
                  double.tryParse(item['cantidad']?.toString() ?? '0') ?? 0.0,
              'cantidadDevuelta': devueltos, // Almacenamos el nuevo valor
              'unidadMedida': _obtenerUnidadMedidaTexto(item['uniMedida']),
              'uniMedida': item['uniMedida'] ?? 59,
            };
          }).toList();
        }
      });
    } catch (e, stack) {
      debugPrint("🔥 Error procesando DTE: $e");
      debugPrint("Stack: $stack");
      _fechaEmision = DateTime.now().toIso8601String();
    }
  }

  String _obtenerUnidadMedidaTexto(dynamic uniMedida) {
    if (uniMedida == null) return "UNIDAD";
    if (uniMedida == 58 || uniMedida == "58") return "DOCENA";
    return "UNIDAD";
  }

  void _actualizarCantidad(int index, String value) {
    if (value.isEmpty) {
      _actualizarTotal();
      return;
    }

    double nuevaCantidad = double.tryParse(value) ?? 0;

    // 🔴 3. LÓGICA DE NEGOCIO RESTRICTIVA: (Vendido - Ya devuelto)
    final double vendidoOriginal = _productos[index]['cantidadOriginal'];
    final double yaDevuelto = _productos[index]['cantidadDevuelta'];
    double maximoPermitido = vendidoOriginal - yaDevuelto;
    if (maximoPermitido < 0) {
      maximoPermitido = 0; // Prevenir negativos por errores de backend
    }

    final bool esDocena = _productos[index]['unidadMedida'] == 'DOCENA';

    if (esDocena && nuevaCantidad % 1 != 0) {
      _cantidadControllers[index].text = nuevaCantidad.toInt().toString();
      ToastService.showInfo(context, "Las docenas deben ser números enteros");
      nuevaCantidad = nuevaCantidad.toInt().toDouble();
    }

    if (nuevaCantidad < 0) {
      _cantidadControllers[index].text = "0";
    } else if (nuevaCantidad > maximoPermitido) {
      _cantidadControllers[index].text = _formatQuantity(maximoPermitido);
      if (yaDevuelto > 0) {
        ToastService.showInfo(
          context,
          "Máximo disponible: ${_formatQuantity(maximoPermitido)} (Ya se devolvieron ${_formatQuantity(yaDevuelto)})",
        );
      } else {
        ToastService.showInfo(
          context,
          "Máximo disponible: ${_formatQuantity(maximoPermitido)}",
        );
      }
    }

    _actualizarTotal();
  }

  String _formatQuantity(double quantity) {
    return quantity % 1 == 0
        ? quantity.toInt().toString()
        : quantity.toString();
  }

  // 1. Esta función verifica si el usuario puso las cantidades máximas en TODO
  bool _esDevolucionTotal() {
    if (_productos.isEmpty) return false;

    for (int i = 0; i < _productos.length; i++) {
      final text = _cantidadControllers[i].text;
      final cantidadIngresada = double.tryParse(text) ?? 0.0;
      final cantidadOriginal = _productos[i]['cantidadOriginal'];

      // Si en algún producto la cantidad no coincide con la original, ya no es devolución total
      if (cantidadIngresada != cantidadOriginal) {
        return false;
      }
    }
    return true;
  }

  double _subtotalGravado = 0.0;
  double _ivaCalculado = 0.0;
  void _actualizarTotal() {
    double acumuladorSubtotal = 0.0;

    // 1. Calculamos el subtotal basándonos en las cantidades ingresadas
    for (int i = 0; i < _productos.length; i++) {
      final text = _cantidadControllers[i].text;
      final cantidad = text.isEmpty ? 0.0 : (double.tryParse(text) ?? 0.0);

      if (cantidad > 0) {
        double precioSinIva = _productos[i]['precioUni'];
        // Redondeamos la venta gravada de la línea (manda la ley)
        double vGravadaItem = double.parse(
          (cantidad * precioSinIva).toStringAsFixed(6),
        );
        acumuladorSubtotal += vGravadaItem;
      }
    }

    // 2. Cálculos base con los acumuladores actuales
    double subtotalRedondeado = double.parse(
      acumuladorSubtotal.toStringAsFixed(2),
    );
    double ivaCalculado = double.parse(
      (subtotalRedondeado * 0.13).toStringAsFixed(2),
    );
    double totalFinal = double.parse(
      (subtotalRedondeado + ivaCalculado).toStringAsFixed(2),
    );

    // 3. LÓGICA DE AJUSTE: Si es devolución total, forzamos el centavo del DTE original
    if (_esDevolucionTotal()) {
      try {
        // Extraemos el resumen del documento original (usando widget.docOriginal)
        final rawDetalles =
            widget.docOriginal['detalles_json'] ??
            widget.docOriginal['detalles'];
        Map<String, dynamic> detalles = (rawDetalles is String)
            ? json.decode(rawDetalles)
            : rawDetalles;

        // Si es contingencia, bajamos un nivel a 'dte'
        Map<String, dynamic> dteReal = detalles.containsKey('dte')
            ? detalles['dte']
            : detalles;

        double totalOriginal =
            double.tryParse(
              dteReal['resumen']['montoTotalOperacion']?.toString() ?? '0',
            ) ??
            0.0;

        // Si la diferencia es de apenas centavos (margen de error de 0.05), ajustamos
        if ((totalFinal - totalOriginal).abs() <= 0.05 && totalOriginal > 0) {
          double diferenciaIva = double.parse(
            (totalOriginal - totalFinal).toStringAsFixed(2),
          );
          ivaCalculado = double.parse(
            (ivaCalculado + diferenciaIva).toStringAsFixed(2),
          );
          totalFinal = totalOriginal;
        }
      } catch (e) {
        debugPrint("No se pudo realizar el ajuste de centavo: $e");
      }
    }

    setState(() {
      _subtotalGravado = subtotalRedondeado;
      _ivaCalculado = ivaCalculado;
      _totalDevolucion = totalFinal;
    });
  }

  Future<void> _guardar() async {
    if (_submitting) return;
    final List<Map<String, dynamic>> itemsAfectados = [];

    for (int i = 0; i < _productos.length; i++) {
      final text = _cantidadControllers[i].text;
      final cantidadDevolver = text.isEmpty
          ? 0.0
          : (double.tryParse(text) ?? 0.0);

      // Solo agregar si hay cantidad a devolver
      if (cantidadDevolver > 0) {
        final double vendidoOriginal =
            (_productos[i]['cantidadOriginal'] as num?)?.toDouble() ?? 0.0;
        final double yaDevuelto =
            (_productos[i]['cantidadDevuelta'] as num?)?.toDouble() ?? 0.0;
        final double maximoPermitido = (vendidoOriginal - yaDevuelto) < 0
            ? 0.0
            : (vendidoOriginal - yaDevuelto);

        dynamic cantidadFinal = cantidadDevolver % 1 == 0
            ? cantidadDevolver.toInt()
            : cantidadDevolver;
        if (widget.esRetorno18) {
          final int cantidadInt = cantidadDevolver.toInt();
          if (cantidadInt < 1 || cantidadInt > maximoPermitido) {
            setState(() {
              _submitError =
                  "Cantidad inválida para ${_productos[i]['descripcion']}. Debe estar entre 1 y ${maximoPermitido.toInt()}.";
            });
            return;
          }
          cantidadFinal = cantidadInt;
        }

        itemsAfectados.add({
          'numItem': _productos[i]['numItem'],
          'codigo': _productos[i]['codigo'],
          'descripcion': _productos[i]['descripcion'],
          'cantidad':
              cantidadFinal, // Campo debe llamarse 'cantidad' para el backend
          'precioUni': _productos[i]['precioUni'],
          'uniMedida':
              _productos[i]['uniMedida'] ??
              59, // Usar el código numérico original
        });
      }
    }

    if (itemsAfectados.isEmpty) {
      setState(() {
        _submitError = "Seleccione al menos un producto para devolver.";
      });
      return;
    }

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    final motivoDescripcion = _motivos
        .firstWhere(
          (m) => m['codigo'] == _motivoSeleccionado,
          orElse: () => {'descripcion': 'Devolución de mercadería'},
        )['descripcion']!;

    try {
      final error = await widget.onConfirm(
        itemsAfectados,
        _totalDevolucion,
        '($_motivoSeleccionado) $motivoDescripcion',
      );
      if (!mounted) return;
      if (error == null) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _submitting = false;
          _submitError = error;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = 'Error de conexión: $e';
      });
    }
  }

  @override
  void dispose() {
    for (var controller in _cantidadControllers) {
      controller.dispose();
    }
    for (var focusNode in _cantidadFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isReturn = widget.esRetorno18;
    final actions = FiscalActions(
      cancel: () => Navigator.pop(context),
      confirm: _totalDevolucion > 0 ? _guardar : null,
      label: isReturn ? 'Emitir retorno' : 'Emitir nota de crédito',
      warning: true,
      loading: _submitting,
      loadingLabel: isReturn ? 'Emitiendo retorno...' : 'Emitiendo nota...',
    );
    final totals = DocumentTotal(
      label: 'Total devolución',
      amount: _totalDevolucion,
      supporting: {'Gravado': _subtotalGravado, 'IVA': _ivaCalculado},
    );

    final controlOriginal =
        widget.docOriginal['numero_control'] ?? _codigoGeneracion;
    final receptorNombre =
        _receptor['nombre'] ?? widget.docOriginal['cliente'];
    final receptorDoc = _receptor['numDocumento'] ?? _receptor['nit'];

    return PopScope(
      canPop: !_submitting,
      child: FiscalDialog(
      maxWidth: 1180,
      canClose: !_submitting,
      title: isReturn
          ? 'Devolución de producto · DTE-18'
          : 'Nota de crédito · DTE-05',
      subtitle: '${documentValue(controlOriginal)} · ${documentDate(_fechaEmision)}',
      icon: Icons.assignment_return_outlined,
      body: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(24),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final wideTable = constraints.maxWidth >= 720;
              final left = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'RECEPTOR',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    documentValue(receptorNombre),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  if (receptorDoc != null &&
                      documentValue(receptorDoc) != '—') ...[
                    SizedBox(height: 2),
                    Text(
                      'Doc: ${documentValue(receptorDoc)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              );
              final right = Column(
                crossAxisAlignment: constraints.maxWidth >= 460
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Color(0xFFF59E0B),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        isReturn ? 'Modo retorno' : 'Ajuste fiscal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Emitido: ${documentDate(_fechaEmision)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (constraints.maxWidth >= 460)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: left),
                        SizedBox(width: 16),
                        right,
                      ],
                    )
                  else ...[
                    left,
                    SizedBox(height: 10),
                    right,
                  ],
                  SizedBox(height: 18),
                  Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
                  SizedBox(height: 18),
                  if (!isReturn) ...[
                    Text(
                      'Motivo del ajuste',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SandriDropdownSelector<String>(
                      selectedValue: _motivoSeleccionado,
                      options: [
                        for (final reason in _motivos)
                          SandriDropdownOption(
                            value: reason['codigo']!,
                            label: reason['descripcion']!,
                          ),
                      ],
                      onSelected: (value) {
                        setState(() => _motivoSeleccionado = value);
                      },
                    ),
                    SizedBox(height: 20),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Productos a devolver',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        '${_productos.length} ${_productos.length == 1 ? 'producto' : 'productos'}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  if (_productos.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'El documento original no tiene productos disponibles.',
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    )
                  else if (wideTable)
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
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'PRODUCTO / SKU',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.4,
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 78,
                                  child: Text(
                                    'VENDIDAS',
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
                                  width: 78,
                                  child: Text(
                                    'DEVUELTAS',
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
                                  width: 86,
                                  child: Text(
                                    'DISPONIBLE',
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
                                  width: 88,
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
                                SizedBox(width: 14),
                                SizedBox(
                                  width: 148,
                                  child: Text(
                                    'A DEVOLVER',
                                    textAlign: TextAlign.center,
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
                                    'SUBTOTAL',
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
                          for (final (index, item) in _productos.indexed) ...[
                            if (index > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: Theme.of(context).colorScheme.surfaceContainerLow,
                              ),
                            _tableRow(context, item, index, isReturn),
                          ],
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final (index, item) in _productos.indexed) ...[
                          if (index > 0)
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: Theme.of(context).colorScheme.surfaceContainerLow,
                            ),
                          _adjustmentRow(context, item, index, isReturn),
                        ],
                      ],
                    ),
                  if (_selloRecepcion.isNotEmpty ||
                      _codigoGeneracion.isNotEmpty) ...[
                    SizedBox(height: 20),
                    Divider(height: 1, color: Theme.of(context).colorScheme.surfaceContainerLow),
                    const SizedBox(height: 16),
                    _CollapsibleOriginalInfo(
                      uuid: _codigoGeneracion,
                      sello: _selloRecepcion,
                      receptorDoc:
                          _receptor['numDocumento'] ?? _receptor['nit'],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_submitError != null) ...[
            FiscalErrorBanner(message: _submitError!),
            const SizedBox(height: 12),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 560) {
                return Row(
                  children: [
                    Expanded(child: totals),
                    const SizedBox(width: 16),
                    actions,
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  totals,
                  const SizedBox(height: 12),
                  actions,
                ],
              );
            },
          ),
        ],
      ),
    ),
    );
  }

  Widget _tableRow(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
    bool isReturn,
  ) {
    final sold = documentAmount(item['cantidadOriginal']);
    final returned = documentAmount(item['cantidadDevuelta']);
    final available = (sold - returned)
        .clamp(0.0, sold < 0 ? 0.0 : sold)
        .toDouble();
    final price = documentAmount(item['precioUni']);
    final currentQty =
        double.tryParse(_cantidadControllers[index].text.replaceAll(',', '.')) ??
        0.0;
    final lineSubtotal = currentQty * price;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  documentValue(item['descripcion']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (item['codigo'] != null &&
                    documentValue(item['codigo']) != '—')
                  Text(
                    documentValue(item['codigo']),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 78,
            child: Text(
              _formatQuantity(sold),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 78,
            child: Text(
              _formatQuantity(returned),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 86,
            child: Text(
              _formatQuantity(available),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: available > 0
                    ? Theme.of(context).colorScheme.onSurface
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: 88,
            child: Text(
              documentCurrency.format(price),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurface,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 148,
            child: Center(
              child: _QuantityStepper(
                controller: _cantidadControllers[index],
                focusNode: _cantidadFocusNodes[index],
                enabled: available > 0,
                isReturn: isReturn,
                maxAvailable: available,
                formatQuantity: _formatQuantity,
                onChanged: (value) => _actualizarCantidad(index, value),
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: Text(
              documentCurrency.format(lineSubtotal),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: lineSubtotal > 0
                    ? const Color(0xFF12589D)
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _adjustmentRow(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
    bool isReturn,
  ) {
    final sold = documentAmount(item['cantidadOriginal']);
    final returned = documentAmount(item['cantidadDevuelta']);
    final available = (sold - returned)
        .clamp(0.0, sold < 0 ? 0.0 : sold)
        .toDouble();
    final availableText = _formatQuantity(available);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item['codigo'] != null &&
                    documentValue(item['codigo']) != '—') ...[
                  Text(
                    'Cód. ${documentValue(item['codigo'])}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  SizedBox(height: 2),
                ],
                Text(
                  documentValue(item['descripcion']),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Disponible: $availableText ${documentValue(item['unidadMedida']).toLowerCase()} · ${documentCurrency.format(documentAmount(item['precioUni']))} c/u · Devuelto: ${_formatQuantity(returned)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: available > 0
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _QuantityStepper(
            controller: _cantidadControllers[index],
            focusNode: _cantidadFocusNodes[index],
            enabled: available > 0,
            isReturn: isReturn,
            maxAvailable: available,
            formatQuantity: _formatQuantity,
            onChanged: (value) => _actualizarCantidad(index, value),
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.isReturn,
    required this.maxAvailable,
    required this.formatQuantity,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool isReturn;
  final double maxAvailable;
  final String Function(double) formatQuantity;
  final ValueChanged<String> onChanged;

  double get _current =>
      double.tryParse(controller.text.replaceAll(',', '.')) ?? 0.0;

  void _step(double delta) {
    final next = (_current + delta).clamp(0.0, maxAvailable).toDouble();
    final formatted = next <= 0 ? '' : formatQuantity(next);
    controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    onChanged(formatted);
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;
    final canDecrement = enabled && current > 0;
    final canIncrement = enabled && current < maxAvailable;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepperButton(
          icon: Icons.remove_rounded,
          tooltip: 'Disminuir cantidad',
          onPressed: canDecrement ? () => _step(-1) : null,
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 72,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.numberWithOptions(decimal: !isReturn),
            inputFormatters: [
              if (isReturn)
                FilteringTextInputFormatter.digitsOnly
              else
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: const InputDecoration(
              labelText: 'Cant.',
              hintText: '0',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            ),
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 6),
        _StepperButton(
          icon: Icons.add_rounded,
          tooltip: 'Aumentar cantidad',
          onPressed: canIncrement ? () => _step(1) : null,
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final active = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 36,
          decoration: BoxDecoration(
            color: active ? Colors.white : Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? const Color(0xFFD1D5DB) : Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Icon(
            icon,
            size: 16,
            color: active ? Theme.of(context).colorScheme.onSurface : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _CollapsibleOriginalInfo extends StatefulWidget {
  const _CollapsibleOriginalInfo({
    required this.uuid,
    required this.sello,
    required this.receptorDoc,
  });

  final String uuid;
  final String sello;
  final Object? receptorDoc;

  @override
  State<_CollapsibleOriginalInfo> createState() =>
      _CollapsibleOriginalInfoState();
}

class _CollapsibleOriginalInfoState extends State<_CollapsibleOriginalInfo> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Identificación del original',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: DocumentDetailSection(
              title: 'Documento original',
              fields: {
                'UUID': widget.uuid,
                'Sello de recepción': widget.sello,
                'Documento del receptor': widget.receptorDoc,
              },
              copyable: const {'UUID', 'Sello de recepción'},
            ),
          ),
      ],
    );
  }
}
