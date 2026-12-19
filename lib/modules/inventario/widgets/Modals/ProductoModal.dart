import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';
import 'package:provider/provider.dart';

class CreateProductModal extends StatefulWidget {
  final String skuLeido;
  final ProductoModel? productoACopiar;
  final List<String> categoriasDisponibles;
  final VoidCallback onProductCreated;
  final VoidCallback onFocusScanner;

  const CreateProductModal({
    super.key,
    required this.skuLeido,
    this.productoACopiar,
    required this.categoriasDisponibles,
    required this.onProductCreated,
    required this.onFocusScanner,
  });

  @override
  State<CreateProductModal> createState() => _CreateProductModalState();
}

class _CreateProductModalState extends State<CreateProductModal> {
  final List<_SheetRowState> _filas = [];
  bool _isGuardando = false;
  bool _showValidationErrors = false;
  final ScrollController _verticalScroll = ScrollController();

  static const int maxSkuLength = 20;
  static const int maxNombreLength = 50;
  static const int maxCategoriaLength = 30;
  static const double maxPrecio = 999.99;
  static const int maxStock = 9999;

  late final List<String> _categorias;

  @override
  void initState() {
    super.initState();
    final set = <String>{
      'GENERAL',
      'LIBRERIA',
      'PAPELERIA',
      'UTILES',
      'CUADERNOS',
      'LIBROS',
      'SERVICIOS',
      for (final c in widget.categoriasDisponibles)
        if (c.trim().isNotEmpty && c.trim().toUpperCase() != 'TODAS')
          c.trim().toUpperCase(),
    };
    _categorias = set.toList()..sort();

    _agregarFilas(1, sku: widget.skuLeido, modelo: widget.productoACopiar);
  }

  @override
  void dispose() {
    for (final fila in _filas) {
      fila.dispose();
    }
    _verticalScroll.dispose();
    super.dispose();
  }

  void _agregarFilas(
    int count, {
    String sku = '',
    ProductoModel? modelo,
    bool focusFirstNew = true,
  }) {
    final startIndex = _filas.length;
    setState(() {
      for (var i = 0; i < count; i++) {
        final cat = (i == 0 ? modelo?.categoria : null)?.trim().toUpperCase();
        _filas.add(
          _SheetRowState(
            sku: i == 0 ? sku : '',
            nombre: i == 0 ? (modelo?.nombre ?? '') : '',
            precio: i == 0 && modelo != null
                ? modelo.precio.toStringAsFixed(2)
                : '',
            categoria: (cat != null && _categorias.contains(cat))
                ? cat
                : 'GENERAL',
            unidad: i == 0 ? (modelo?.unidadBase ?? 'UNIDAD') : 'UNIDAD',
            onChanged: () {
              if (mounted) setState(() {});
            },
          ),
        );
      }
    });

    if (focusFirstNew && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || startIndex >= _filas.length) return;
        _filas[startIndex].nombreFocus.requestFocus();
        if (_verticalScroll.hasClients) {
          _verticalScroll.animateTo(
            _verticalScroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  void _duplicarFila(int index) {
    final original = _filas[index];
    setState(() {
      _filas.insert(
        index + 1,
        _SheetRowState(
          sku: '',
          nombre: original.nombreCtrl.text,
          precio: original.precioCtrl.text,
          stock: original.stockCtrl.text,
          categoria: original.categoria,
          unidad: original.unidad,
          onChanged: () {
            if (mounted) setState(() {});
          },
        ),
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && index + 1 < _filas.length) {
        _filas[index + 1].nombreFocus.requestFocus();
      }
    });
  }

  void _eliminarFila(int index) {
    if (_filas.length <= 1) {
      _filas[0].clear();
      setState(() {});
      return;
    }
    setState(() {
      final removed = _filas.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _pegarDesdePortapapeles() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text;
    if (raw == null || raw.trim().isEmpty) {
      if (mounted) {
        ToastService.showInfo(
          context,
          'El portapapeles está vacío. Copia filas desde Excel e inténtalo de nuevo.',
        );
      }
      return;
    }
    pegarTextoTabular(raw);
  }

  /// Parsea texto tabular (TSV/CSV) de Excel soportando decimales con coma o punto,
  /// sin sobrescribir filas que ya contengan datos.
  void pegarTextoTabular(String rawText) {
    final lines = rawText
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return;

    int insertCursor = _filas.indexWhere((f) => f.isEmpty);
    if (insertCursor == -1) insertCursor = _filas.length;

    setState(() {
      for (final line in lines) {
        final cols = line.contains('\t') ? line.split('\t') : line.split(';');
        if (cols.isEmpty) continue;

        String sku = '';
        String nombre = '';
        String precio = '';
        String stock = '0';
        String categoria = 'GENERAL';
        String unidad = 'UNIDAD';

        if (cols.length == 1) {
          nombre = cols[0].trim();
        } else if (cols.length == 2) {
          nombre = cols[0].trim();
          precio = _normalizeDecimal(cols[1]);
        } else if (cols.length == 3) {
          nombre = cols[0].trim();
          precio = _normalizeDecimal(cols[1]);
          stock = _normalizeInt(cols[2]);
        } else {
          // Formato 4+ columnas: SKU | Nombre | Precio | Stock | [Categoría] | [Unidad]
          // O Nombre | Precio | Stock | Categoría | Unidad (si col[1] es número)
          final col1Numeric = double.tryParse(_normalizeDecimal(cols[1])) != null;
          if (col1Numeric) {
            nombre = cols[0].trim();
            precio = _normalizeDecimal(cols[1]);
            stock = _normalizeInt(cols[2]);
            if (cols.length > 3 && cols[3].trim().isNotEmpty) {
              final cat = cols[3].trim().toUpperCase();
              if (!_categorias.contains(cat) && cat.length <= maxCategoriaLength) {
                _categorias.add(cat);
              }
              categoria = cat;
            }
            if (cols.length > 4 && cols[4].trim().isNotEmpty) {
              final u = cols[4].trim().toUpperCase();
              if (u.contains('DOC')) unidad = 'DOCENA';
            }
          } else {
            sku = cols[0].trim().toUpperCase();
            nombre = cols[1].trim();
            precio = _normalizeDecimal(cols[2]);
            stock = _normalizeInt(cols[3]);
            if (cols.length > 4 && cols[4].trim().isNotEmpty) {
              final cat = cols[4].trim().toUpperCase();
              if (!_categorias.contains(cat) && cat.length <= maxCategoriaLength) {
                _categorias.add(cat);
              }
              categoria = cat;
            }
            if (cols.length > 5 && cols[5].trim().isNotEmpty) {
              final u = cols[5].trim().toUpperCase();
              if (u.contains('DOC')) unidad = 'DOCENA';
            }
          }
        }

        // Buscar la siguiente fila vacía disponible para no sobrescribir datos existentes
        while (insertCursor < _filas.length && !_filas[insertCursor].isEmpty) {
          insertCursor++;
        }
        if (insertCursor < _filas.length) {
          _filas[insertCursor].apply(
            sku: sku,
            nombre: nombre,
            precio: precio,
            stock: stock,
            categoria: categoria,
            unidad: unidad,
          );
        } else {
          _filas.add(
            _SheetRowState(
              sku: sku,
              nombre: nombre,
              precio: precio,
              stock: stock,
              categoria: categoria,
              unidad: unidad,
              onChanged: () {
                if (mounted) setState(() {});
              },
            ),
          );
        }
        insertCursor++;
      }
    });
  }

  static String _normalizeDecimal(String raw) {
    final cleaned = raw.trim().replaceAll(r'$', '').replaceAll(' ', '');
    if (cleaned.contains(',') && !cleaned.contains('.')) {
      return cleaned.replaceAll(',', '.');
    }
    return cleaned.replaceAll(',', '');
  }

  static String _normalizeInt(String raw) {
    final parsed = int.tryParse(raw.trim().replaceAll(RegExp(r'[^0-9]'), ''));
    return parsed?.toString() ?? '0';
  }

  _RowValidation _validateRow(_SheetRowState fila) {
    if (fila.isEmpty) return const _RowValidation.empty();

    final sku = fila.skuCtrl.text.trim().toUpperCase();
    final nombre = fila.nombreCtrl.text.trim();
    final precioRaw = _normalizeDecimal(fila.precioCtrl.text);
    final stockRaw = fila.stockCtrl.text.trim();

    String? skuError;
    String? nombreError;
    String? precioError;
    String? stockError;

    if (sku.length > maxSkuLength) {
      skuError = 'Máx. $maxSkuLength caracteres';
    }
    if (nombre.isEmpty) {
      nombreError = 'Nombre requerido';
    } else if (nombre.length > maxNombreLength) {
      nombreError = 'Máx. $maxNombreLength caracteres';
    }
    final precioDouble = double.tryParse(precioRaw) ?? -1;
    if (precioRaw.isEmpty || precioDouble <= 0 || precioDouble > maxPrecio) {
      precioError = 'Mayor a 0 y máx. \$999.99';
    }
    final stockInt = stockRaw.isEmpty ? 0 : (int.tryParse(stockRaw) ?? -1);
    if (stockInt < 0 || stockInt > maxStock) {
      stockError = 'Entre 0 y 9,999';
    }

    final isValid =
        skuError == null &&
        nombreError == null &&
        precioError == null &&
        stockError == null;

    return _RowValidation(
      isEmpty: false,
      isValid: isValid,
      skuError: skuError,
      nombreError: nombreError,
      precioError: precioError,
      stockError: stockError,
    );
  }

  Future<void> _guardarTodo() async {
    setState(() => _showValidationErrors = true);

    final productosAEnviar = <ProductoModel>[];
    int invalidCount = 0;

    for (final fila in _filas) {
      final val = _validateRow(fila);
      if (val.isEmpty) continue;
      if (!val.isValid) {
        invalidCount++;
        continue;
      }
      final precioDouble = double.parse(_normalizeDecimal(fila.precioCtrl.text));
      final stockInt = fila.stockCtrl.text.trim().isEmpty
          ? 0
          : int.parse(fila.stockCtrl.text.trim());
      productosAEnviar.add(
        ProductoModel(
          sku: fila.skuCtrl.text.trim().toUpperCase(),
          nombre: fila.nombreCtrl.text.trim().toUpperCase(),
          categoria: fila.categoria.trim().toUpperCase(),
          unidadBase: fila.unidad,
          stock: stockInt,
          precio: precioDouble,
        ),
      );
    }

    if (invalidCount > 0) {
      ToastService.showError(
        context,
        'Revisa $invalidCount ${invalidCount == 1 ? 'fila marcada' : 'filas marcadas'} antes de guardar.',
      );
      return;
    }

    if (productosAEnviar.isEmpty) {
      ToastService.showError(
        context,
        'Ingresa al menos un producto válido para guardar.',
      );
      return;
    }

    setState(() => _isGuardando = true);
    final viewModel = context.read<ProductoViewModel>();

    try {
      final result = await viewModel.saveProductsBulk(productosAEnviar);
      if (!mounted) return;
      if (result['success'] == true) {
        final int fallidos = result['fallidos'] ?? 0;
        final int insertados = result['insertados'] ?? 0;
        widget.onProductCreated();
        if (fallidos > 0) {
          ToastService.showError(
            context,
            'Se guardaron $insertados productos y fallaron $fallidos.',
          );
        } else {
          ToastService.showSuccess(
            context,
            '$insertados ${insertados == 1 ? 'producto guardado' : 'productos guardados'} correctamente.',
          );
          Navigator.pop(context);
          widget.onFocusScanner();
        }
      } else {
        ToastService.showError(
          context,
          result['message']?.toString() ?? 'No se pudieron guardar los productos.',
        );
      }
    } catch (e) {
      if (mounted) {
        ToastService.showError(context, 'Error al guardar: $e');
      }
    } finally {
      if (mounted) setState(() => _isGuardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final screenSize = MediaQuery.sizeOf(context);
    final dialogWidth = math.min(1440.0, screenSize.width * 0.94);
    final maxTableHeight = math.max(260.0, screenSize.height * 0.50);

    int validCount = 0;
    for (final fila in _filas) {
      if (_validateRow(fila).isValid) validCount++;
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyV, control: true):
            _pegarDesdePortapapeles,
      },
      child: WorkDialog(
        size: WorkDialogSize.wide,
        width: dialogWidth,
        scrollBody: false,
        title: 'Registro rápido de productos',
        subtitle: 'Agrega varios artículos en una sola operación',
        icon: Icons.grid_on_rounded,
        busy: _isGuardando,
        onClose: () {
          Navigator.pop(context);
          widget.onFocusScanner();
        },
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isGuardando ? null : () => _agregarFilas(1),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Nueva fila'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isGuardando
                            ? null
                            : () => _agregarFilas(10, focusFirstNew: false),
                        icon: const Icon(Icons.playlist_add_rounded, size: 17),
                        label: const Text('+ 10 filas'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isGuardando ? null : _pegarDesdePortapapeles,
                        icon: const Icon(Icons.content_paste_rounded, size: 16),
                        label: const Text('Pegar datos'),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$validCount válidos · ${_filas.length} filas',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 10),
                      AppStatusBadge(
                        label: 'Modo masivo',
                        color: colors.primary,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  const double minSheetWidth = 820.0;
                  final double sheetWidth =
                      math.max(constraints.maxWidth, minSheetWidth);
                  final sheet = SizedBox(
                    width: sheetWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _SheetHeader(colors: colors, theme: theme),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: maxTableHeight),
                          child: FocusTraversalGroup(
                            policy: OrderedTraversalPolicy(),
                            child: ListView.separated(
                              controller: _verticalScroll,
                              shrinkWrap: true,
                              itemCount: _filas.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                color: colors.outlineVariant.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                              itemBuilder: (context, index) {
                                final fila = _filas[index];
                                final validation = _validateRow(fila);
                                return _SpreadsheetRow(
                                  key: ValueKey(fila.id),
                                  index: index,
                                  row: fila,
                                  validation: validation,
                                  showErrors: _showValidationErrors,
                                  categorias: _categorias,
                                  enabled: !_isGuardando,
                                  onDuplicate: () => _duplicarFila(index),
                                  onDelete: () => _eliminarFila(index),
                                  onNextProduct: () {
                                    if (index + 1 < _filas.length) {
                                      _filas[index + 1].nombreFocus
                                          .requestFocus();
                                    } else {
                                      _agregarFilas(1);
                                    }
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  );

                  if (constraints.maxWidth < minSheetWidth) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: sheet,
                    );
                  }
                  return sheet;
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: const [
                  _KeyHint(keyLabel: 'Tab', description: 'Siguiente campo'),
                  _KeyHint(keyLabel: 'Shift + Tab', description: 'Anterior'),
                  _KeyHint(keyLabel: 'Enter', description: 'Siguiente producto'),
                  _KeyHint(keyLabel: 'Ctrl + V', description: 'Pegar datos'),
                ],
              ),
            ],
          ),
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Registro masivo',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: const Color(0xFF087A55),
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Los SKU vacíos se generan automáticamente.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          OutlinedButton(
            onPressed: _isGuardando
                ? null
                : () {
                    Navigator.pop(context);
                    widget.onFocusScanner();
                  },
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _isGuardando ? null : _guardarTodo,
            child: Text(
              _isGuardando
                  ? 'Guardando…'
                  : 'Guardar $validCount ${validCount == 1 ? 'producto' : 'productos'}',
            ),
          ),
        ],
      ),
    );
  }
}

abstract final class _SheetCols {
  static const double index = 36;
  static const double actions = 72;
  static const int skuFlex = 2;
  static const int nombreFlex = 5;
  static const int priceFlex = 2;
  static const int stockFlex = 2;
  static const int categoryFlex = 3;
  static const int unitFlex = 2;
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.colors, required this.theme});

  final ColorScheme colors;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final style = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
      fontSize: 10.5,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _SheetCols.index,
            child: Center(child: Text('#', style: style)),
          ),
          Expanded(
            flex: _SheetCols.skuFlex,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text('SKU (OPC.)', style: style),
            ),
          ),
          Expanded(
            flex: _SheetCols.nombreFlex,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text('NOMBRE DEL PRODUCTO *', style: style),
            ),
          ),
          Expanded(
            flex: _SheetCols.priceFlex,
            child: Text('PRECIO \$', style: style, textAlign: TextAlign.right),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: _SheetCols.stockFlex,
            child: Text('STOCK', style: style, textAlign: TextAlign.right),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: _SheetCols.categoryFlex,
            child: Text('CATEGORÍA', style: style),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: _SheetCols.unitFlex,
            child: Text('UNIDAD', style: style),
          ),
          SizedBox(
            width: _SheetCols.actions,
            child: Center(child: Text('ACCIÓN', style: style)),
          ),
        ],
      ),
    );
  }
}

class _SpreadsheetRow extends StatelessWidget {
  const _SpreadsheetRow({
    super.key,
    required this.index,
    required this.row,
    required this.validation,
    required this.showErrors,
    required this.categorias,
    required this.enabled,
    required this.onDuplicate,
    required this.onDelete,
    required this.onNextProduct,
  });

  final int index;
  final _SheetRowState row;
  final _RowValidation validation;
  final bool showErrors;
  final List<String> categorias;
  final bool enabled;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onNextProduct;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasError = showErrors && !validation.isEmpty && !validation.isValid;
    final bg = hasError
        ? colors.errorContainer.withValues(alpha: 0.18)
        : (validation.isValid
              ? const Color(0xFF087A55).withValues(alpha: 0.03)
              : Colors.transparent);

    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: _SheetCols.index,
            child: Center(
              child: Text(
                '${index + 1}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: validation.isValid
                      ? const Color(0xFF087A55)
                      : colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          Expanded(
            flex: _SheetCols.skuFlex,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _SheetInput(
                controller: row.skuCtrl,
                focusNode: row.skuFocus,
                hint: 'Automático',
                enabled: enabled,
                errorText: showErrors ? validation.skuError : null,
                onSubmitted: () => row.nombreFocus.requestFocus(),
              ),
            ),
          ),
          Expanded(
            flex: _SheetCols.nombreFlex,
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _SheetInput(
                controller: row.nombreCtrl,
                focusNode: row.nombreFocus,
                hint: 'Nombre del producto',
                enabled: enabled,
                errorText: showErrors ? validation.nombreError : null,
                onSubmitted: () => row.precioFocus.requestFocus(),
              ),
            ),
          ),
          Expanded(
            flex: _SheetCols.priceFlex,
            child: _SheetInput(
              controller: row.precioCtrl,
              focusNode: row.precioFocus,
              hint: '0.00',
              enabled: enabled,
              textAlign: TextAlign.right,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}')),
              ],
              errorText: showErrors ? validation.precioError : null,
              onSubmitted: () => row.stockFocus.requestFocus(),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: _SheetCols.stockFlex,
            child: _SheetInput(
              controller: row.stockCtrl,
              focusNode: row.stockFocus,
              hint: '0',
              enabled: enabled,
              textAlign: TextAlign.right,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              errorText: showErrors ? validation.stockError : null,
              onSubmitted: onNextProduct,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: _SheetCols.categoryFlex,
            child: SandriDropdownSelector<String>(
              height: 36,
              radius: 8,
              enabled: enabled,
              selectedValue: categorias.contains(row.categoria)
                  ? row.categoria
                  : categorias.first,
              options: [
                for (final c in categorias)
                  SandriDropdownOption(value: c, label: c),
              ],
              onSelected: (val) => row.setCategoria(val),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: _SheetCols.unitFlex,
            child: SandriDropdownSelector<String>(
              height: 36,
              radius: 8,
              enabled: enabled,
              selectedValue: row.unidad,
              options: const [
                SandriDropdownOption(value: 'UNIDAD', label: 'Unidad'),
                SandriDropdownOption(value: 'DOCENA', label: 'Docena'),
              ],
              onSelected: (val) => row.setUnidad(val),
            ),
          ),
          SizedBox(
            width: _SheetCols.actions,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Duplicar fila',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.copy_rounded,
                    size: 15,
                    color: colors.primary,
                  ),
                  onPressed: enabled ? onDuplicate : null,
                ),
                IconButton(
                  tooltip: 'Eliminar fila',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: colors.error,
                  ),
                  onPressed: enabled ? onDelete : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetInput extends StatelessWidget {
  const _SheetInput({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.enabled,
    required this.onSubmitted,
    this.textAlign = TextAlign.left,
    this.keyboardType,
    this.inputFormatters,
    this.errorText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final bool enabled;
  final VoidCallback onSubmitted;
  final TextAlign textAlign;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasError = errorText != null;

    final field = SizedBox(
      height: 36,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        enabled: enabled,
        textAlign: textAlign,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textInputAction: TextInputAction.next,
        onSubmitted: (_) => onSubmitted(),
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.onSurface,
          fontWeight: FontWeight.w500,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant.withValues(alpha: 0.65),
          ),
          filled: true,
          fillColor: colors.surface,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 9,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: hasError
                  ? colors.error
                  : colors.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: hasError
                  ? colors.error
                  : colors.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: hasError ? colors.error : colors.primary,
              width: 1.6,
            ),
          ),
        ),
      ),
    );

    if (errorText == null) return field;
    return Tooltip(message: errorText!, child: field);
  }
}

class _KeyHint extends StatelessWidget {
  const _KeyHint({required this.keyLabel, required this.description});

  final String keyLabel;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.75),
            ),
          ),
          child: Text(
            keyLabel,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          description,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _RowValidation {
  const _RowValidation({
    required this.isEmpty,
    required this.isValid,
    this.skuError,
    this.nombreError,
    this.precioError,
    this.stockError,
  });

  const _RowValidation.empty()
    : isEmpty = true,
      isValid = false,
      skuError = null,
      nombreError = null,
      precioError = null,
      stockError = null;

  final bool isEmpty;
  final bool isValid;
  final String? skuError;
  final String? nombreError;
  final String? precioError;
  final String? stockError;
}

class _SheetRowState {
  _SheetRowState({
    String sku = '',
    String nombre = '',
    String precio = '',
    String stock = '',
    String categoria = 'GENERAL',
    String unidad = 'UNIDAD',
    required this.onChanged,
  }) : id = '${_nextId++}',
       categoria = categoria,
       unidad = unidad,
       skuCtrl = TextEditingController(text: sku),
       nombreCtrl = TextEditingController(text: nombre),
       precioCtrl = TextEditingController(text: precio),
       stockCtrl = TextEditingController(text: stock) {
    skuCtrl.addListener(onChanged);
    nombreCtrl.addListener(onChanged);
    precioCtrl.addListener(onChanged);
    stockCtrl.addListener(onChanged);
  }

  static int _nextId = 0;

  final String id;
  final VoidCallback onChanged;
  final TextEditingController skuCtrl;
  final TextEditingController nombreCtrl;
  final TextEditingController precioCtrl;
  final TextEditingController stockCtrl;

  final FocusNode skuFocus = FocusNode();
  final FocusNode nombreFocus = FocusNode();
  final FocusNode precioFocus = FocusNode();
  final FocusNode stockFocus = FocusNode();

  String categoria;
  String unidad;

  bool get isEmpty =>
      skuCtrl.text.trim().isEmpty &&
      nombreCtrl.text.trim().isEmpty &&
      precioCtrl.text.trim().isEmpty &&
      stockCtrl.text.trim().isEmpty;

  void setCategoria(String value) {
    categoria = value;
    onChanged();
  }

  void setUnidad(String value) {
    unidad = value;
    onChanged();
  }

  void apply({
    required String sku,
    required String nombre,
    required String precio,
    required String stock,
    required String categoria,
    required String unidad,
  }) {
    skuCtrl.text = sku;
    nombreCtrl.text = nombre;
    precioCtrl.text = precio;
    stockCtrl.text = stock;
    this.categoria = categoria;
    this.unidad = unidad;
    onChanged();
  }

  void clear() {
    skuCtrl.clear();
    nombreCtrl.clear();
    precioCtrl.clear();
    stockCtrl.clear();
    categoria = 'GENERAL';
    unidad = 'UNIDAD';
    onChanged();
  }

  void dispose() {
    skuCtrl.removeListener(onChanged);
    nombreCtrl.removeListener(onChanged);
    precioCtrl.removeListener(onChanged);
    stockCtrl.removeListener(onChanged);
    skuCtrl.dispose();
    nombreCtrl.dispose();
    precioCtrl.dispose();
    stockCtrl.dispose();
    skuFocus.dispose();
    nombreFocus.dispose();
    precioFocus.dispose();
    stockFocus.dispose();
  }
}
