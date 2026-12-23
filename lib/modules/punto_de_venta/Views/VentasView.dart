import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/core/constants/ApiClient.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:provider/provider.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:frenzos/modules/clientes/Modals/ClienteFormDialog.dart';
import 'package:frenzos/modules/punto_de_venta/Models/VentaModel.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/POSProductList.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/POSSerach.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/POSTicket.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/ProductDetailModal.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/ContingencyDateModal.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:frenzos/modules/inventario/Repository/ProductosRepository.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/ClientSearchModal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pos_printer_platform_image_3/flutter_pos_printer_platform_image_3.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';

class VentasScreen extends StatefulWidget {
  final VoidCallback? onIrAHistorial;
  final ValueChanged<String>? onFacturaEmitida;
  final bool active;
  const VentasScreen({
    super.key,
    this.onIrAHistorial,
    this.onFacturaEmitida,
    this.active = true,
  });

  @override
  State<VentasScreen> createState() => _VentasScreenState();
}

class _VentasScreenState extends State<VentasScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  void _recalcularTipoFactura(ClienteModel cliente) {
    final tieneNRC =
        cliente.nrc != null && cliente.nrc!.isNotEmpty && cliente.nrc != "0";
    final tieneNitValido =
        cliente.nit.isNotEmpty &&
        cliente.nit != "00000000" &&
        cliente.nit != "0";

    setState(() {
      _tipoFactura = (tieneNRC && tieneNitValido)
          ? 'CREDITO_FISCAL'
          : 'CONSUMIDOR_FINAL';
    });
  }

  bool _isListNavigationActive = false;

  bool _tieneItemsManualesDuplicados() {
    final nombresManuales = _carrito
        .where((item) => item.esManual)
        .map((item) => item.nombre.trim().toUpperCase())
        .where((nombre) => nombre.isNotEmpty)
        .toList();

    final nombresUnicos = nombresManuales.toSet();
    return nombresManuales.length != nombresUnicos.length;
  }

  // --- ESTADO DE LA VENTA ---
  ClienteModel? _cliente;
  final List<VentaItemModel> _carrito = [];
  String _tipoFactura = 'CONSUMIDOR_FINAL';
  String _metodoPago = '01'; // 01=Efectivo, 02=Tarjeta, 03=Cheque, etc.
  String? _operacionId;
  String? _operacionPayload;
  String? _referenciaPago;
  bool _modoContingencia = false;
  String _actividadEconomica = 'PRIMARIA';

  // --- ESTADO DEL CATÁLOGO (API) ---
  List<ProductoModel> _productosCatalogo = [];
  bool _isLoadingCatalog = false;
  String _categoriaSeleccionada = 'TODOS';
  final _productService = ProductoService();
  int _catalogRequest = 0;
  (String, String)? _catalogFilter;
  final _globalFocusNode = FocusNode(debugLabel: 'Caja');
  int _compactPane = 0;

  String? _ticketValidationError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _searchController.addListener(_onSearchChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _cargarProductosDesdeApi();
      _globalFocusNode.requestFocus();
    });
  }

  @override
  void didUpdateWidget(covariant VentasScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _cargarProductosDesdeApi(query: _searchController.text);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Cuando la app vuelve a primer plano, asegurar el foco
    if (state == AppLifecycleState.resumed && mounted && widget.active) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted && widget.active) _globalFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _globalFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // --- NUEVO: Calcular categorías dinámicamente ---
    final Set<String> dynamicCategories = {
      'TODOS', 
      'GENERAL', 
      'PAPELERIA', 
      'UTILES', 
      'CUADERNOS', 
      'LIBROS', 
      'SERVICIOS'
    };
    
    // Sumar categorías reales que vengan de la base de datos
    for (var p in _productosCatalogo) {
      if (p.categoria.isNotEmpty) {
        dynamicCategories.add(p.categoria.toUpperCase());
      }
    }
    
    final categoriesList = dynamicCategories.toList()..sort();
    // Asegurar que 'TODOS' siempre sea el primer elemento de la lista para la UI
    categoriesList.remove('TODOS');
    categoriesList.insert(0, 'TODOS');
    // ------------------------------------------------
    final catalog = WorkSurface(
      child: FocusScope(
                  debugLabel: 'POSCatalogScope',
                  canRequestFocus: true,
                  child: Column(
                    children: [
                      POSSearchBar(
                        controller: _searchController,
                        onEnterPressed: () {
                          if (!_isListNavigationActive &&
                              _productosCatalogo.isNotEmpty) {
                            setState(() => _isListNavigationActive = true);
                          } else {
                            setState(() => _isListNavigationActive = false);
                          }
                        },
                        categories: categoriesList  ,
                        selectedCategory: _categoriaSeleccionada,
                        onCategorySelected: _seleccionarCategoria,
                        isListNavigationActive: _isListNavigationActive,
                        onBarcodeScanned: _manejarCodigoBarrasEscaneado,
                      ),

                      POSProductList(
                        productos: _productosCatalogo,
                        isDisabled: _actividadEconomica == 'SECUNDARIA', // 🔴 NUEVO PARÁMETRO
                        onProductTap: _agregarAlCarrito,
                        isLoading: _isLoadingCatalog,
                        isNavigationActive: _isListNavigationActive,
                        onExitNavigation: () {
                          setState(() => _isListNavigationActive = false);
                        },
                        onActivateNavigation: () {
                          if (_productosCatalogo.isNotEmpty) {
                            setState(() => _isListNavigationActive = true);
                          }
                        },
                        onRefresh:
                            _refrescarProductos, // NUEVO: Callback para refrescar
                      ),
                    ],
                  ),
                ),
    );
    final ticket = WorkSurface(
      child: POSTicket(
                  cliente: _cliente,
                  items: _carrito,
                  tipoFactura: _tipoFactura,
                  metodoPago: _metodoPago,
                  referenciaPago: _referenciaPago,
                  onSelectClient: _seleccionarCliente,
                  onInvoiceTypeChanged: _cambiarTipoFactura,
                  onMetodoPagoChanged: _cambiarMetodoPago,
                  onRemoveItem: _removerItem,
                  isProcessing: _cargandoMh,
                  onUpdateItem: _actualizarItem,
                  onProcessSale: _procesarVenta,
                  onAddManualItem: _agregarItemManual,
                  onNotification: (msg, {isError = false, isInfo = false}) {
                    _showTopToast(msg, isError: isError, isInfo: isInfo);
                  },
                  isContingency: _modoContingencia,
                  onContingencyModeChanged: (value) {
                    setState(() => _modoContingencia = value);
                  },
                  onClienteUpdated: _actualizarClienteSeleccionado,
                  actividadEconomica: _actividadEconomica,
                  validationError: _ticketValidationError,
                  onActividadChanged: (String nuevaActividad) {
                    // 🔴 BLINDAJE NUEVO: EVITAR MUTACIÓN CORRUPTA
                    if (nuevaActividad == 'SECUNDARIA' && _carrito.any((item) => !item.esManual)) {
                      _showTopToast("Debe vaciar los productos del catálogo antes de cambiar a Encomiendas.", isError: true);
                      return;
                    }
                    
                    setState(() {
                      _actividadEconomica = nuevaActividad;
                      // Si pasamos a encomiendas, forzamos las medidas existentes a LIBRAS
                      if (nuevaActividad == 'SECUNDARIA') {
                        for (var item in _carrito) {
                          item.unidadMedida = 'LIBRAS';
                        }
                      }
                    });
                  },
                ),
    );

    return RawKeyboardListener(
      focusNode: _globalFocusNode,
      onKey: _handleGlobalKeyPress,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 920) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: constraints.maxWidth >= 1200 ? 3 : 35,
                  child: catalog,
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: constraints.maxWidth >= 1200 ? 7 : 65,
                  child: ticket,
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<int>(
                segments: [
                  const ButtonSegment(value: 0, label: Text('Catálogo')),
                  ButtonSegment(value: 1, label: Text('Ticket (${_carrito.length})')),
                ],
                showSelectedIcon: false,
                selected: {_compactPane},
                onSelectionChanged: (values) => setState(() => _compactPane = values.single),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: IndexedStack(
                  index: _compactPane,
                  sizing: StackFit.expand,
                  children: [
                    ExcludeFocus(excluding: _compactPane != 0, child: catalog),
                    ExcludeFocus(excluding: _compactPane != 1, child: ticket),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==========================================================
  // NUEVO: MÉTODO PARA REFRESCAR PRODUCTOS
  // ==========================================================
  Future<void> _refrescarProductos() => _cargarProductosDesdeApi(
    query: _searchController.text,
    force: true,
  );

  void _actualizarClienteSeleccionado(ClienteModel cliente) {
    setState(() => _cliente = cliente);
    _recalcularTipoFactura(cliente);
    _showTopToast("Cliente actualizado correctamente", isInfo: true);
  }

  // ==========================================================
  // 1. HELPERS VISUALES (TOASTS PREMIUM ACTUALIZADOS)
  // ==========================================================

  void _showTopToast(
    String message, {
    bool isError = false,
    bool isInfo = false,
  }) {
    if (!mounted) return;
    if (isError) {
      ToastService.showError(context, message);
    } else if (isInfo) {
      ToastService.showInfo(context, message);
    } else {
      ToastService.showSuccess(context, message);
    }
  }

  Future<void> _abrirModalEditarCliente() async {
    final actual = _cliente;
    if (actual == null || !mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ClienteFormDialog(
        initial: actual,
        onSaved: (updated) {
          if (!mounted) return;
          setState(() {
            _cliente = updated;
            _operacionId = null;
            _operacionPayload = null;
          });
          _showTopToast('Datos del cliente actualizados.', isInfo: false);
        },
      ),
    );
  }

  Future<void> _mostrarErrorClienteConEdicion({
    required String title,
    required String content,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
          if (_cliente != null)
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                unawaited(_abrirModalEditarCliente());
              },
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Editar cliente'),
            ),
        ],
      ),
    );
  }

  void _mostrarModalRechazoBloqueante(String mensajeHacienda) {
    final bool esCredito = _tipoFactura == 'CREDITO_FISCAL';
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colors = theme.colorScheme;
        return WorkDialog(
          title: 'Factura rechazada',
          subtitle: 'El documento no fue aprobado.',
          icon: Icons.gpp_bad_outlined,
          closeLabel: 'Cerrar',
          onClose: () {
            Navigator.of(ctx).pop();
            widget.onIrAHistorial?.call();
          },
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Estado del documento',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  AppStatusBadge(label: 'Rechazado', color: colors.error),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tipo de comprobante',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    esCredito ? 'Crédito Fiscal · DTE-03' : 'Factura · DTE-01',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.errorContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Motivo del rechazo',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      mensajeHacienda,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Revisa las observaciones antes de continuar con la operación.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.onIrAHistorial?.call();
              },
              child: Text(
                widget.onIrAHistorial == null
                    ? 'Entendido'
                    : 'Revisar en historial',
              ),
            ),
          ],
        );
      },
    );
  }

  void _showPremiumAlert({
    required String title,
    required String content,
    bool isError = false,
    bool isWarning = false,
    VoidCallback? onConfirm,
  }) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final colors = Theme.of(ctx).colorScheme;
        return AlertDialog(
          scrollable: true,
          icon: Icon(
            isError
                ? Icons.error_outline_rounded
                : isWarning
                ? Icons.warning_amber_rounded
                : Icons.check_circle_outline_rounded,
            color: isError ? colors.error : colors.primary,
          ),
          title: Text(title),
          content: Text(content),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                onConfirm?.call();
              },
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================
  // PRODUCTOS (USANDO MVVM CORRECTAMENTE)
  // ==========================================================

  Future<void> _cargarProductosDesdeApi({
    String query = '',
    bool force = false,
  }) async {
    if (!mounted) return;
    final request = ++_catalogRequest;
    final category = _categoriaSeleccionada == 'TODOS'
        ? 'TODAS'
        : _categoriaSeleccionada;
    final filter = (query, category);
    if (_catalogFilter != filter) setState(() => _isLoadingCatalog = true);

    try {
      await for (final result in _productService.watchProducts(
        q: query,
        category: category,
        limit: 13,
        force: force,
      )) {
        if (!mounted || request != _catalogRequest) return;
        final products = (result['data'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ProductoModel.fromJson)
            .toList();
        setState(() {
          _productosCatalogo = products;
          _catalogFilter = filter;
          _isLoadingCatalog = false;
        });
      }
    } catch (e) {
      debugPrint("Error al cargar el catálogo: $e");
      if (mounted && request == _catalogRequest) {
        setState(() {
          if (_catalogFilter != filter) _productosCatalogo = [];
          _isLoadingCatalog = false;
        });
      }
    }
  }

  void _onSearchChanged() {
    _catalogRequest++;
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 600),
      () => _cargarProductosDesdeApi(query: _searchController.text),
    );
  }

  void _seleccionarCategoria(String categoria) {
    setState(() {
      _categoriaSeleccionada = categoria;
      _searchController.clear();
    });
    _cargarProductosDesdeApi();
  }

  Future<void> _agregarAlCarrito(ProductoModel producto) async {
    print('🛒 Iniciando _agregarAlCarrito en VentasScreen');
    print('📦 Producto: ${producto.nombre} (SKU: ${producto.sku})');
    print('📦 Stock actual: ${producto.stock} unidades');
    print('📦 Precio base: \$${producto.precio.toStringAsFixed(2)}');

    if (producto.stock <= 0) {
      _showTopToast("${producto.nombre}: Producto agotado", isError: true);
      return;
    }

    // ============================================
    // VERIFICAR SI YA EXISTE EN EL CARRITO (+1)
    // ============================================
    final bool tieneSkuValido =
        producto.sku != null && producto.sku!.isNotEmpty && producto.sku != '0';
    final String nombreNormalizado = producto.nombre.trim().toUpperCase();
    bool esMismoProducto(VentaItemModel item) {
      if (tieneSkuValido) {
        return item.sku == producto.sku;
      }
      return item.nombre.trim().toUpperCase() == nombreNormalizado;
    }

    final int existingIndex = _carrito.indexWhere(esMismoProducto);
    if (existingIndex != -1) {
      final itemExistente = _carrito[existingIndex];
      final int incrementoReales =
          itemExistente.unidadMedida == 'DOCENA' ? 12 : 1;
      final int totalUsado = _carrito
          .where(esMismoProducto)
          .fold<int>(
            0,
            (sum, i) =>
                sum + (i.unidadMedida == 'DOCENA' ? i.cantidad * 12 : i.cantidad),
          );

      if ((totalUsado + incrementoReales) > producto.stock) {
        _showTopToast(
          "Stock máximo alcanzado para ${producto.nombre} (${producto.stock} disp.)",
          isError: true,
        );
        return;
      }

      setState(() {
        itemExistente.cantidad += 1;
        itemExistente.cantidadUnidadesReales =
            itemExistente.unidadMedida == 'DOCENA'
                ? itemExistente.cantidad * 12
                : itemExistente.cantidad;
      });

      final String unidadLabel =
          itemExistente.unidadMedida == 'DOCENA' ? 'docena(s)' : 'und.';
      _showTopToast(
        "+1 ${producto.nombre} (En ticket: ${itemExistente.cantidad} $unidadLabel)",
        isInfo: true,
      );
      return;
    }

    // ============================================
    // CASO ESPECIAL: STOCK MENOR A 12 UNIDADES
    // ============================================
    if (producto.stock < 12) {
      print(
        '⚠️ Stock bajo (${producto.stock} < 12) - Agregando como UNIDAD automáticamente',
      );

      setState(() {
        _carrito.add(
          VentaItemModel.fromProducto(producto)
            ..cantidad = 1
            ..precioUnitario = producto.precio
            ..precioPorUnidad = producto
                .precio // ¡IMPORTANTE! Guardar precio base
            ..nombre = producto.nombre
            ..unidadMedida = 'UNIDAD'
            ..cantidadUnidadesReales = 1, // 1 unidad real
        );

        _showTopToast(
          "${producto.nombre}: Agregado al ticket (modo unidad por stock bajo)",
        );
      });

      print('✅ Producto agregado automáticamente como UNIDAD');
      return;
    }

    // ============================================
    // MOSTRAR MODAL PARA SELECCIONAR CANTIDAD/TIPO
    // ============================================
    print('📱 Mostrando ProductDetailModal para selección');

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ProductDetailModal(producto: producto),
      barrierDismissible: false,
    );

    // Si el usuario canceló
    if (result == null) {
      print('❌ Usuario canceló la selección');
      return;
    }

    // ============================================
    // EXTRAER DATOS DEL MODAL (¡CON VALORES POR DEFECTO!)
    // ============================================
    int cantidadSeleccionada = result['cantidad'] ?? 1;
    String tipoUnidad = result['tipo'] ?? 'UNIDAD';
    double precioVenta = result['precio'] ?? producto.precio;
    double precioPorUnidad =
        result['precioPorUnidad'] ?? producto.precio; // ¡NUEVO!
    int unidadesReales =
        result['unidadesReales'] ??
        (tipoUnidad == 'DOCENA'
            ? cantidadSeleccionada * 12
            : cantidadSeleccionada); // ¡NUEVO!

    // ============================================
    // DEBUG: VERIFICAR DATOS RECIBIDOS DEL MODAL
    // ============================================
    print('📦 DATOS RECIBIDOS DEL MODAL:');
    print('   - Cantidad visual: $cantidadSeleccionada');
    print('   - Tipo unidad: $tipoUnidad');
    print('   - Precio venta: \$${precioVenta.toStringAsFixed(2)}');
    print('   - Precio por unidad: \$${precioPorUnidad.toStringAsFixed(2)}');
    print('   - Unidades reales a descontar: $unidadesReales');
    print('   - Stock actual del producto: ${producto.stock}');

    // ============================================
    // AGREGAR AL CARRITO CON TODOS LOS DATOS
    // ============================================
    setState(() {
      String nombreItem = tipoUnidad == 'DOCENA'
          ? "${producto.nombre} "
          : producto.nombre;

      print('➕ Agregando al carrito: $nombreItem');
      print('   - Cantidad: $cantidadSeleccionada $tipoUnidad');
      print(
        '   - Precio unitario de venta: \$${precioVenta.toStringAsFixed(2)}',
      );
      print(
        '   - Precio base por unidad: \$${precioPorUnidad.toStringAsFixed(2)}',
      );
      print('   - Unidades a restar del stock: $unidadesReales');

      _carrito.add(
        VentaItemModel.fromProducto(producto)
          ..cantidad = cantidadSeleccionada
          ..precioUnitario = precioVenta
          ..precioPorUnidad =
              precioPorUnidad // ¡GUARDAR PRECIO BASE!
          ..nombre = nombreItem
          ..unidadMedida = tipoUnidad
          ..cantidadUnidadesReales =
              unidadesReales, // ¡GUARDAR UNIDADES REALES!
      );

      _showTopToast("${producto.nombre}: Agregado al ticket");
    });

    print('✅ Producto agregado exitosamente al carrito');
    print('📊 Total items en carrito: ${_carrito.length}');
  }

  void _agregarItemManual() {
    // Verificar si ya existe un item manual VACÍO (sin nombre)
    final existeManualVacio = _carrito.any(
      (item) => item.esManual == true && item.nombre.isEmpty,
    );

    if (existeManualVacio) {
      _showTopToast("Ya hay una línea vacía pendiente de llenar", isInfo: true);
      return;
    }

    setState(() {
      _carrito.add(
        VentaItemModel(
          id: 'MANUAL_${DateTime.now().millisecondsSinceEpoch}',
          sku: '0',
          nombre: '', // ← Vacío intencionalmente para identificar eliminables
          cantidad: 1,
          precioUnitario: 0.0,
          descuento: 0.0,
          esManual: true,
          stockMaximo: null,
        ),
      );
    });
  }

  void _eliminarItemsManualesVacios() {
    // Buscar índices de items manuales vacíos (nombre vacío)
    final indicesAEliminar = <int>[];
    for (int i = 0; i < _carrito.length; i++) {
      if (_carrito[i].esManual == true && _carrito[i].nombre.isEmpty) {
        indicesAEliminar.add(i);
      }
    }

    if (indicesAEliminar.isEmpty) {
      _showTopToast("No hay líneas vacías pendientes", isInfo: true);
      return;
    }

    // Eliminar desde el último índice hacia el primero para no afectar índices
    for (int i = indicesAEliminar.length - 1; i >= 0; i--) {
      final index = indicesAEliminar[i];
      setState(() {
        _carrito.removeAt(index);
      });
    }

    _showTopToast(
      "Eliminadas ${indicesAEliminar.length} línea(s) vacía(s)",
      isInfo: false,
    );
  }

  void _actualizarItem(int index, VentaItemModel newItem) {
    setState(() => _carrito[index] = newItem);
  }

  void _removerItem(int index) {
    setState(() => _carrito.removeAt(index));
  }

  void _cambiarTipoFactura(String nuevoTipo) {
    setState(() => _tipoFactura = nuevoTipo);
  }

  void _cambiarMetodoPago(String codigo, {String? referencia}) {
    setState(() {
      _metodoPago = codigo;
      if (referencia != null) _referenciaPago = referencia;
    });
  }

  String _obtenerDescripcionPago() {
    switch (_metodoPago) {
      case '01':
        return "EFECTIVO";
      case '02':
        return "TARJETA${_referenciaPago != null ? '-$_referenciaPago' : ''}";
      case '03':
        return "CHEQUE${_referenciaPago != null ? '-$_referenciaPago' : ''}";
      case '05':
        return "TRANSFERENCIA${_referenciaPago != null ? '-$_referenciaPago' : ''}";
      case '04':
        return "CRÉDITO";
      case '06':
        return "OTRO${_referenciaPago != null ? '-$_referenciaPago' : ''}";
      default:
        return "EFECTIVO";
    }
  }

  Future<void> _seleccionarCliente() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const ClientSearchModal(),
      useRootNavigator: true,
      barrierDismissible: false,
    );

    if (mounted && result != null && result['cliente'] != null) {
      final cliente = result['cliente'] as ClienteModel;

      final tieneNitValido =
          cliente.nit.isNotEmpty &&
          cliente.nit != "00000000" &&
          cliente.nit != "0";

      if (mounted) {
        setState(() {
          _cliente = cliente;
          _tipoFactura = (cliente.esCreditoFiscal && tieneNitValido)
              ? 'CREDITO_FISCAL'
              : 'CONSUMIDOR_FINAL';

          // BLINDAJE 3: Si el nuevo cliente es Consumidor Final, limpiar estados exclusivos de CCF
          if (_tipoFactura != 'CREDITO_FISCAL') {
            _actividadEconomica = 'PRIMARIA';
          }
        });

        // Feedback
        _showTopToast("Cliente seleccionado: ${cliente.nombre}", isInfo: true);
      }
    }
  }

  // ==========================================================
  // 3. PROCESAR VENTA - MODIFICADO PARA INCLUIR REFRESCO
  // ==========================================================
  Future<void> _procesarVenta() async {
    // ✅ VERIFICACIÓN CRÍTICA - SI YA ESTÁ PROCESANDO, SALIR INMEDIATAMENTE
    if (_cargandoMh) {
      print("⏳ Venta ya en proceso, ignorando click adicional");
      _showTopToast(
        "Procesando venta anterior... espere un momento",
        isInfo: true,
      );
      return;
    }

    // 1. VALIDACIONES INICIALES
    if (_carrito.isEmpty) {
      _showTopToast("El ticket está vacío", isError: true);
      return;
    }

    if (_carrito.any(
      (item) => item.precioUnitario <= 0 || item.nombre.isEmpty,
    )) {
      setState(() {
        _ticketValidationError =
            'Completa los datos del producto: revisa los campos marcados antes de finalizar la venta.';
      });
      return;
    }
    if (_ticketValidationError != null) {
      setState(() => _ticketValidationError = null);
    }

    // 🔴 BLINDAJE NUEVO: DETENER SI HAY MANUALES DUPLICADOS
    if (_tieneItemsManualesDuplicados()) {
      _showTopToast("Existen líneas manuales con el mismo nombre. Por favor, consolide las cantidades en una sola línea.", isError: true);
      return;
    }

    // 2. VALIDACIÓN DE PAGO CON TARJETA/CHEQUE
    if (_metodoPago == '02' || _metodoPago == '03') {
      if (_referenciaPago == null || _referenciaPago!.isEmpty) {
        _showPremiumAlert(
          title: "Referencia Requerida",
          content:
              "Para pagos con ${_metodoPago == '02' ? 'tarjeta' : 'cheque'} debe ingresar una referencia.",
          isError: true,
        );
        return;
      }
    }

    // Desactivar botón inmediatamente antes de cualquier operación asíncrona
    setState(() => _cargandoMh = true);

    try {
      // NUEVA LÓGICA: Si modo contingencia está activado, procesar directo
      if (_modoContingencia) {
        await _procesarEnContingenciaManual();
        return;
      }

      // Verificar conexión rápida (sin esperar 5 s a Google HTTP)
      final bool tieneInternet = await _verificarConexionInternet();

      if (!tieneInternet) {
        _showTopToast("No estás conectado a internet", isError: true);
        return;
      }

      // 5. SI HAY INTERNET, CONTINUAR CON FLUJO NORMAL EXISTENTE
      await _procesarVentaOnline();
    } finally {
      if (mounted && _cargandoMh) {
        setState(() => _cargandoMh = false);
      }
    }
  }

  // ==========================================================
  // 4. FUNCIONES AUXILIARES PARA CONTINGENCIA
  // ==========================================================

  // Verificación rápida de conectividad DNS (sin petición HTTP completa)
  Future<bool> _verificarConexionInternet() async {
    try {
      final result = await InternetAddress.lookup('dns.google')
          .timeout(const Duration(milliseconds: 1500));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // Validar ventana de 24 horas
  bool _validarVentana24Horas(String fecha, String hora) {
    try {
      final ventaDateTime = DateTime.parse('${fecha}T$hora');
      final ahora = DateTime.now();
      final diferencia = ahora.difference(ventaDateTime).inHours;

      return diferencia >= 0 && diferencia <= 24;
    } catch (e) {
      return false;
    }
  }

  // Obtener tiempo restante
  String _obtenerTiempoRestante(String fecha, String hora) {
    try {
      final ventaDateTime = DateTime.parse('${fecha}T$hora');
      final limiteDateTime = ventaDateTime.add(const Duration(hours: 24));
      final ahora = DateTime.now();
      final diferencia = limiteDateTime.difference(ahora);

      if (diferencia.isNegative) return 'TIEMPO EXCEDIDO';

      final horas = diferencia.inHours;
      final minutos = diferencia.inMinutes % 60;

      if (horas > 0) {
        return '$horas hora${horas > 1 ? 's' : ''} $minutos min';
      } else {
        return '$minutos minutos';
      }
    } catch (e) {
      return 'ERROR EN CÁLCULO';
    }
  }

  // Calcular total del carrito
  double _calcularTotal() {
    double total = 0;
    for (var item in _carrito) {
      total += (item.precioUnitario * item.cantidad) - item.descuento;
    }
    return total;
  }

  // Procesar en contingencia

  bool _debeEmitirCreditoFiscal() {
    if (_cliente == null) return false;

    final tieneNitValido =
        _cliente!.nit.isNotEmpty &&
        _cliente!.nit != "00000000" &&
        _cliente!.nit != "0";

    return _cliente!.esCreditoFiscal && tieneNitValido;
  }

  // Procesar venta en contingencia
  // 1. Agregamos tipoContingencia como parámetro requerido
  Future<void> _procesarContingencia({
    required String fecha,
    required String hora,
    required int tipoContingencia, // <--- Recibimos el 3 o 4 del modal
  }) async {
    setState(() {
      _cargandoMh = true;
      _modoContingencia = true;
    });

    try {
      final bool esCreditoFiscal = _debeEmitirCreditoFiscal();

      // ============================================
      // 1. DETERMINAR MOTIVO SEGÚN EL CÓDIGO (CAT-005)
      // ============================================
      String motivoTextoMH = "";
      if (tipoContingencia == 4) {
        motivoTextoMH =
            "FALLA EN EL SUMINISTRO DE ENERGÍA ELÉCTRICA DEL EMISOR QUE IMPIDA LA TRANSMISIÓN DE LOS DTE";
      } else {
        motivoTextoMH =
            "FALLA EN EL SUMINISTRO DE SERVICIO DE INTERNET DEL EMISOR";
      }

      // ... (Tu lógica de preparación de clienteData se mantiene igual) ...
      Map<String, dynamic> clienteData = {};
      if (_cliente != null) {
        if (esCreditoFiscal) {
          final nitLimpio = _cliente!.nit.replaceAll(RegExp(r'[^0-9]'), '');
          final nrcLimpio =
              _cliente!.nrc?.replaceAll(RegExp(r'[^0-9]'), '') ?? "";
          clienteData = {
            "nit": nitLimpio,
            "nrc": nrcLimpio,
            "nombre": _cliente!.nombre.toUpperCase(),
            "codActividad": _cliente!.codActividad ?? "",
            "descActividad": _cliente!.descActividad ?? "",
            "nombreComercial":
                _cliente!.nombreComercial?.toUpperCase() ??
                _cliente!.nombre.toUpperCase(),
            "telefono": _cliente!.telefono ?? "",
            "correo": _cliente!.email ?? "",
            "direccion": {
              "departamento": _cliente!.departamento ?? "12",
              "municipio": _cliente!.municipio ?? "22",
              if (_cliente!.distrito != null && _cliente!.distrito!.isNotEmpty)
                "distrito": _cliente!.distrito,
              "complemento": _cliente!.direccion?.toUpperCase() ?? "SAN MIGUEL",
            },
          };
        } else {
          final documento = (_cliente!.dui ?? _cliente!.nit)
              .replaceAll(RegExp(r'[^0-9]'), '');
          clienteData = {
            "nombre": _cliente!.nombre.toUpperCase(),
            "telefono": _cliente!.telefono ?? "",
            "correo": _cliente!.email ?? "",
            "direccion": _cliente!.direccion?.toUpperCase() ?? "SAN MIGUEL",
            "dui": documento.length == 9
                ? "${documento.substring(0, 8)}-${documento.substring(8)}"
                : documento,
          };
        }
      }

      // ... (Preparación de productosList sanitizada) ...
      final List<Map<String, dynamic>> productosList = _carrito.map((item) {
        // 🔴 BLINDAJE: Sanitizamos el nombre eliminando cualquier "(DOCENA)" redundante
        final String nombreLimpio = item.nombre
            .toUpperCase()
            .replaceAll(RegExp(r'\s*\(DOCENA\)\s*'), '')
            .trim();

        return {
          "nombre": nombreLimpio,
          "cantidad": item.cantidad,
          "precio": item.precioUnitario,
          "descuento": item.descuento,
          "sku": item.sku ?? "GEN-2026-0000",
          // 🔴 USAMOS LA PROPIEDAD DEL MODELO
          "unidadMedida": item.unidadMedida ?? "UNIDAD",
        };
      }).toList();

      // ============================================
      // 3. ARMADO DEL PAYLOAD (ACTUALIZADO CON TIPO)
      // ============================================
      final Map<String, dynamic> payload = {
        "vendedor": "FRENZOS",
        "pago": {
          "metodo": _metodoPago,
          "referencia": _referenciaPago ?? "EFECTIVO",
        },
        "productos": productosList,
        "tipoContingencia": tipoContingencia, // <--- ENVIAMOS EL 3 O 4
        "motivoContingencia": motivoTextoMH, // <--- ENVIAMOS EL TEXTO OFICIAL
        "fechaEmision": fecha,
        "horaEmision": hora,
      };

      if (esCreditoFiscal) {
        payload["receptor"] = clienteData;
        payload["tipoDte"] = "03";
      } else {
        payload["cliente"] = clienteData;
        payload["tipoDte"] = "01";
      }

      _showTopToast(
        "Registrando venta en contingencia (${tipoContingencia == 3 ? 'Internet' : 'Energía'})...",
        isInfo: true,
      );

      // ============================================
      // 4. ENVÍO AL BACKEND
      // ============================================
      String endpointUrl = esCreditoFiscal ? "" : "";

      if (endpointUrl.trim().isEmpty) {
        _showTopToast(
          "La contingencia se gestiona automáticamente o desde el módulo de Contingencia.",
          isInfo: true,
        );
        if (mounted) {
          setState(() {
            _cargandoMh = false;
            _modoContingencia = false;
          });
        }
        return;
      }

      final response = await apiClient
          .post(
            Uri.parse(endpointUrl),
            headers: ApiConstants.defaultHeaders,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));

      final respData = jsonDecode(response.body);

      if (response.statusCode == 200 || respData['ok'] == true) {
        _mostrarExitoContingencia(respData, fecha, hora, esCreditoFiscal);
        _limpiarVenta();
      } else {
        throw Exception(respData['mensaje'] ?? "Error en el servidor");
      }
    } catch (e) {
      print("❌ ERROR CRÍTICO EN CONTINGENCIA: $e");
      _showPremiumAlert(
        title: "Error en Contingencia",
        content: "No se pudo registrar la venta:\n\n$e",
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _cargandoMh = false;
          _modoContingencia = false;
        });
      }
    }
  }

  // Mostrar éxito en contingencia
  void _mostrarExitoContingencia(
    Map<String, dynamic> respData,
    String fecha,
    String hora,
    bool esCreditoFiscal,
  ) {
    final tiempoRestante = _obtenerTiempoRestante(fecha, hora);
    final total = NumberFormat.currency(locale: 'en_US', symbol: r'$').format(_calcularTotal());
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final colors = theme.colorScheme;
        return AlertDialog(
          scrollable: true,
          icon: Icon(Icons.cloud_off_outlined, color: colors.primary),
          title: Text(esCreditoFiscal ? 'Crédito fiscal en contingencia' : 'Factura en contingencia'),
          content: SizedBox(
            width: 410,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card.filled(
                  margin: EdgeInsets.zero,
                  color: colors.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Total', style: TextStyle(color: colors.onPrimaryContainer)),
                        Text(total, style: theme.textTheme.headlineSmall?.copyWith(color: colors.onPrimaryContainer)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                for (final (label, value) in [
                  ('N.º de control', respData['numeroControl'] ?? '—'),
                  ('UUID', respData['codigoGeneracion'] ?? '—'),
                  ('Emisión', '$fecha $hora'),
                  ('Tipo DTE', esCreditoFiscal ? 'DTE-03' : 'DTE-01'),
                ]) ...[
                  Text(label, style: theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant)),
                  SelectableText(value.toString()),
                  const SizedBox(height: 8),
                ],
                Text('Transmisión pendiente. Tiempo restante: $tiempoRestante.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurface)),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }

  bool _cargandoMh = false;
  bool _isProcessingOnline = false;
  bool _isPrinting = false;

  Future<void> _procesarVentaOnline() async {
    // ✅ BLOQUEO #1: Evitar múltiples ejecuciones
    if (_isProcessingOnline) {
      print("⏳ Ya hay un proceso online en ejecución, ignorando...");
      _showTopToast(
        "Procesando venta anterior... espere un momento",
        isInfo: true,
      );
      return;
    }
    _isProcessingOnline = true;
    final totalStopwatch = Stopwatch()..start();
    Stopwatch? httpStopwatch;

    // --- FUNCIÓN INTERNA PARA LIMPIAR DOCUMENTOS ---
    String limpiarDocumentoParaHacienda(String documento) {
      if (documento.isEmpty) return "";
      String limpio = documento.replaceAll(RegExp(r'[^0-9]'), '');
      if (limpio == "000000000" ||
          limpio == "00000000" ||
          limpio == "0" ||
          limpio.isEmpty) {
        return "";
      }
      if (limpio.length == 9 || limpio.length == 14) return limpio;
      return limpio;
    }

    // --- VALIDACIONES ESPECÍFICAS PARA CRÉDITO FISCAL ---
    if (_tipoFactura == 'CREDITO_FISCAL') {
      if (_cliente == null) {
        _showPremiumAlert(
          title: "Cliente Requerido",
          content:
              "Para Crédito Fiscal debe seleccionar un cliente registrado.",
          isError: true,
        );
        _isProcessingOnline = false;
        return;
      }

      final faltantes = <String>[];
      final nitLimpio = limpiarDocumentoParaHacienda(_cliente!.nit);
      if (nitLimpio.length != 9 && nitLimpio.length != 14) {
        faltantes.add('• NIT o DUI válido (9 o 14 dígitos)');
      }
      if (_cliente!.nrc == null ||
          _cliente!.nrc!.trim().isEmpty ||
          _cliente!.nrc == "0") {
        faltantes.add('• NRC (Registro de Contribuyente)');
      }
      if (_cliente!.codActividad == null ||
          _cliente!.codActividad!.trim().isEmpty ||
          _cliente!.descActividad == null ||
          _cliente!.descActividad!.trim().isEmpty) {
        faltantes.add('• Actividad económica');
      }
      if ((_cliente!.departamento ?? '').trim().isEmpty ||
          (_cliente!.municipio ?? '').trim().isEmpty ||
          (_cliente!.complemento ?? _cliente!.direccion ?? '').trim().isEmpty) {
        faltantes.add('• Dirección completa (departamento, municipio y complemento)');
      }
      final telCcf = (_cliente!.telefono ?? '').replaceAll(RegExp(r'[^0-9]'), '');
      if (telCcf.isNotEmpty && !RegExp(r'^[267]\d{7}$').hasMatch(telCcf)) {
        faltantes.add('• Teléfono válido (8 dígitos iniciando con 2, 6 o 7)');
      }
      final mailCcf = (_cliente!.email ?? '').trim();
      if (mailCcf.isNotEmpty && (mailCcf.contains(RegExp(r'\s')) || !mailCcf.contains('@'))) {
        faltantes.add('• Correo electrónico válido');
      }

      if (faltantes.isNotEmpty) {
        _isProcessingOnline = false;
        unawaited(
          _mostrarErrorClienteConEdicion(
            title: "Datos del cliente incompletos",
            content:
                "Faltan o son inválidos los siguientes datos para emitir Crédito Fiscal:\n\n"
                "${faltantes.join('\n')}\n\n"
                "Edita el cliente para completar su información.",
          ),
        );
        return;
      }
    }

    // ACTIVAR BLOQUEO DE BOTÓN UI
    setState(() => _cargandoMh = true);

    Map<String, dynamic> ventaPayload;
    String endpointUrl;
    String tipoDte = _tipoFactura == 'CREDITO_FISCAL' ? '03' : '01';

    try {
      // 1. Mapeo ÚNICO de productos para satisfacer el contrato de facturación
      final List<Map<String, dynamic>> productosZod = _carrito
          .map(
            (item) {
              // 🔴 BLINDAJE 1: Detección a prueba de balas.
              // Lee la propiedad formal, o detecta el rastro en el nombre si la UI falló en setearla.
              final bool esDocenaReal = item.unidadMedida == 'DOCENA' ||
                  item.nombre.toUpperCase().contains('DOCENA');

              // 🔴 BLINDAJE 2: Limpieza destructiva.
              // Borramos la palabra para que el backend nunca la reciba como parte de la descripción.
              final String nombreLimpio = item.nombre
                  .toUpperCase()
                  .replaceAll(RegExp(r'\s*\(DOCENA\)\s*'), '')
                  .trim();

              final String skuTrim = item.sku.trim();
              final String? skuLimpio =
                  (skuTrim.isEmpty || skuTrim == '000') ? null : skuTrim;

              // El backend divide internamente entre 1.13 al procesar DTE-03.
              final double precioSanitizado =
                  double.parse(item.precioUnitario.toStringAsFixed(2));

              return {
                "cantidad": item.cantidad,
                "sku": skuLimpio,
                "descripcion": nombreLimpio, // Nombre inmaculado
                "precioUni": precioSanitizado,
                "isDocena": esDocenaReal, // 👈 Booleano perfecto
              };
            },
          )
          .toList();

      {
        if (_tipoFactura == 'CREDITO_FISCAL') {
          // ==============================================
          // PAYLOAD PARA CRÉDITO FISCAL (DTE 03)
          // ==============================================
          final rawFiscalDoc = _cliente!.nit.trim().isNotEmpty
              ? _cliente!.nit
              : (_cliente!.dui ?? '');
          final nitLimpio = limpiarDocumentoParaHacienda(rawFiscalDoc);

          ventaPayload = {
            "metodoPago": _metodoPago,
            "receptor": {"nit": nitLimpio},
            "productos": productosZod,
          };

          endpointUrl =
              "${ApiConstants.facturacion}/procesar-credito-fiscal";
        } else {
          // ==============================================
          // PAYLOAD PARA CONSUMIDOR FINAL (DTE 01)
          // ==============================================
          Map<String, dynamic> receptorPayload;

          if (_cliente != null) {
            final telLimpio =
                (_cliente!.telefono ?? '').replaceAll(RegExp(r'[^0-9]'), '');
            if (telLimpio.isNotEmpty &&
                !RegExp(r'^[267]\d{7}$').hasMatch(telLimpio)) {
              _isProcessingOnline = false;
              if (mounted) setState(() => _cargandoMh = false);
              unawaited(
                _mostrarErrorClienteConEdicion(
                  title: "Teléfono Inválido",
                  content:
                      "El teléfono del cliente debe tener 8 dígitos e iniciar con 2, 6 o 7. Edita el cliente para corregirlo.",
                ),
              );
              return;
            }

            final correoLimpio = (_cliente!.email ?? '').trim();
            if (correoLimpio.isNotEmpty &&
                (correoLimpio.contains(RegExp(r'\s')) ||
                    !correoLimpio.contains('@'))) {
              _isProcessingOnline = false;
              if (mounted) setState(() => _cargandoMh = false);
              unawaited(
                _mostrarErrorClienteConEdicion(
                  title: "Correo Inválido",
                  content:
                      "El correo del cliente no debe contener espacios y debe incluir '@'. Edita el cliente para corregirlo.",
                ),
              );
              return;
            }

            final duiRaw = (_cliente!.dui ?? '').trim();
            final nitRaw = _cliente!.nit.trim();
            final docLimpio = limpiarDocumentoParaHacienda(
              duiRaw.isNotEmpty ? duiRaw : nitRaw,
            );
            String? tipoDocumento;
            String? numDocumento;
            if (docLimpio.length == 9) {
              tipoDocumento = "13";
              numDocumento = docLimpio;
            } else if (docLimpio.length == 14) {
              tipoDocumento = "36";
              numDocumento = docLimpio;
            }

            final dep = (_cliente!.departamento ?? '').trim();
            final mun = (_cliente!.municipio ?? '').trim();
            final dist = (_cliente!.distrito ?? '').trim();
            final comp =
                (_cliente!.complemento ?? _cliente!.direccion ?? '').trim();
            final Map<String, dynamic>? direccionPayload =
                dep.isNotEmpty &&
                    mun.isNotEmpty &&
                    dist.isNotEmpty &&
                    comp.isNotEmpty
                ? {
                    "departamento": dep,
                    "municipio": mun,
                    "distrito": dist,
                    "complemento": comp,
                  }
                : null;

            receptorPayload = {
              "nombre": _cliente!.nombre.trim().isNotEmpty
                  ? _cliente!.nombre.trim().toUpperCase()
                  : null,
              "telefono": telLimpio.isNotEmpty ? telLimpio : null,
              "correo": correoLimpio.isNotEmpty ? correoLimpio : null,
              "tipoDocumento": tipoDocumento,
              "numDocumento": numDocumento,
              if (direccionPayload != null) "direccion": direccionPayload,
            };
          } else {
            receptorPayload = {
              "nombre": null,
              "telefono": null,
              "correo": null,
              "tipoDocumento": null,
              "numDocumento": null,
            };
          }

          ventaPayload = {
            "metodoPago": _metodoPago,
            "receptor": receptorPayload, // El bloque siempre viaja
            "productos": productosZod,
          };

          endpointUrl =
              "${ApiConstants.facturacion}/procesar-consumidor";
        }

        final puestoId = context.read<AuthController>().puestoId;
        if (puestoId == null) {
          _showPremiumAlert(
            title: 'Puesto requerido',
            content: 'Esta cuenta no tiene un punto de emisión autorizado.',
            isError: true,
          );
          _isProcessingOnline = false;
          if (mounted) setState(() => _cargandoMh = false);
          return;
        }
        ventaPayload['puestoId'] = puestoId;
        final solicitudActual = jsonEncode(ventaPayload);
        if (_operacionPayload != solicitudActual) {
          _operacionPayload = solicitudActual;
          _operacionId = null;
        }
        _operacionId ??= '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
        ventaPayload['operacionId'] = _operacionId;
        _showTopToast("Transmitiendo DTE a Hacienda...", isInfo: true);
        httpStopwatch = Stopwatch()..start();

        // ✅ TIMEOUT CON MANEJO EXPLÍCITO
        final response = await apiClient
            .post(
              Uri.parse(endpointUrl),
              headers: ApiConstants.defaultHeaders,
              body: jsonEncode(ventaPayload),
            )
            .timeout(
              const Duration(seconds: 20),
              onTimeout: () {
                print("⏰ TIMEOUT: El servidor no respondió en 20 segundos");
                throw TimeoutException("El servidor no respondió a tiempo");
              },
            );
        httpStopwatch.stop();
        debugPrint(
          '[TIMER] Envío DTE-$tipoDte (HTTP/Hacienda): '
          '${(httpStopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s '
          '(${httpStopwatch.elapsedMilliseconds} ms)',
        );

        final respData = jsonDecode(response.body);

        // --- MANEJO DE RESPUESTAS EXITOSAS (200 Y 202) ---
        if (response.statusCode == 200 || response.statusCode == 201) {
          final dteData = respData['dteJson'] ?? respData['dte'];
          final sello = respData['selloRecepcion'] ?? respData['sello'];

          if (respData['ok'] == true && respData['estado'] != 'CONTINGENCIA') {
            final identification = dteData is Map ? dteData['identificacion'] : null;
            final code = identification is Map ? identification['codigoGeneracion'] : null;
            if (code is String && code.isNotEmpty) widget.onFacturaEmitida?.call(code);
            _imprimirFactura(
              {...respData, 'dteJson': dteData, 'selloRecepcion': sello},
              tipoDte: tipoDte,
            );

            final elapsedSec =
                (totalStopwatch.elapsedMilliseconds / 1000).toStringAsFixed(1);
            _showTopToast(
              tipoDte == '03'
                  ? 'Crédito fiscal aprobado (${elapsedSec}s) — La venta se realizó correctamente.'
                  : 'Factura aprobada (${elapsedSec}s) — La venta se realizó correctamente.',
              isInfo: false,
            );

            _limpiarVenta();
            _operacionId = null;
            _operacionPayload = null;
            unawaited(_refrescarProductos());
          } else if (respData['estado'] == 'CONTINGENCIA') {
            _imprimirFactura(
              {...respData, 'dteJson': dteData, 'selloRecepcion': sello},
              tipoDte: tipoDte,
              esContingencia: true,
            );

            String? extraerTexto(dynamic val) {
              if (val == null) return null;
              if (val is List) {
                final joined = val
                    .map((e) => e?.toString().trim() ?? '')
                    .where((s) => s.isNotEmpty)
                    .join(', ');
                return joined.isNotEmpty ? joined : null;
              }
              final text = val.toString().trim();
              return text.isNotEmpty ? text : null;
            }

            final rawMotivo = extraerTexto(respData['motivo']);
            final rawObs = (dteData is Map && dteData['resumen'] is Map)
                ? extraerTexto(dteData['resumen']['observaciones'])
                : null;
            final rawMotivoContin =
                (dteData is Map && dteData['identificacion'] is Map)
                    ? extraerTexto(dteData['identificacion']['motivoContin'])
                    : null;

            final motivoReal = [rawMotivo, rawObs, rawMotivoContin].firstWhere(
              (m) => m != null && m.isNotEmpty,
              orElse: () => 'Sin conexión',
            );

            _showPremiumAlert(
              title: "Modo Contingencia",
              isWarning: true,
              content:
                  "El documento pasó a contingencia.\nMotivo: $motivoReal\n\n"
                  "Se imprimió ticket de contingencia legal.\n"
                  "Debe enviar este documento en máximo 24 horas.",
            );
            _limpiarVenta();
            _operacionId = null;
            _operacionPayload = null;
          }
        }
        // --- MANEJO DE ERRORES DE VALIDACIÓN O RECHAZO MH (400 / 409) ---
        else if (response.statusCode == 400 || response.statusCode == 409) {
          _operacionId = null;
          _operacionPayload = null;
          final String msgError = (respData['message'] ??
                  respData['mensaje'] ??
                  respData['error'] ??
                  'Error del servidor')
              .toString();
          String mensajeHacienda = msgError;

          final List? listaErrores =
              (respData['errores'] ?? respData['observaciones']) as List?;
          if (listaErrores != null && listaErrores.isNotEmpty) {
            mensajeHacienda += "\n\nObservaciones:";
            for (var i = 0;
                i < (listaErrores.length > 2 ? 2 : listaErrores.length);
                i++) {
              mensajeHacienda += "\n• ${listaErrores[i]}";
            }
            if (listaErrores.length > 2) {
              mensajeHacienda += "\n• ... y ${listaErrores.length - 2} más";
            }
          }

          final lowerMsg = mensajeHacienda.toLowerCase();
          final esErrorCliente = _cliente != null &&
              (lowerMsg.contains('receptor') ||
                  lowerMsg.contains('cliente') ||
                  lowerMsg.contains('nit') ||
                  lowerMsg.contains('nrc') ||
                  lowerMsg.contains('actividad') ||
                  lowerMsg.contains('direccion') ||
                  lowerMsg.contains('distrito') ||
                  lowerMsg.contains('municipio') ||
                  lowerMsg.contains('departamento') ||
                  lowerMsg.contains('correo') ||
                  lowerMsg.contains('telefono'));
          if (esErrorCliente) {
            unawaited(
              _mostrarErrorClienteConEdicion(
                title: 'Datos del cliente rechazados',
                content: '$mensajeHacienda\n\nPuedes editar el cliente ahora mismo y volver a intentar.',
              ),
            );
          } else {
            _mostrarModalRechazoBloqueante(mensajeHacienda);
          }
        }
        // --- ERRORES GENERALES DE SERVIDOR (500, 404, etc) ---
        else {
          _operacionId = null;
          _operacionPayload = null;
          final String msgError = (respData['message'] ??
                  respData['mensaje'] ??
                  respData['error'] ??
                  'Error del servidor')
              .toString();
          final String msgCorto = msgError.length > 80
              ? '${msgError.substring(0, 80)}...'
              : msgError;
          _showTopToast(
            "Error del servidor (Código ${response.statusCode})\n$msgCorto",
            isError: true,
          );
        }
      }
    } on TimeoutException catch (e) {
      print("⏰ TIMEOUT: $e");

      _showPremiumAlert(
        title: "Transacción en Limbo (Timeout)",
        isWarning: true,
        content:
            "El servidor tardó demasiado en responder, pero la venta PODRÍA estar registrada en Hacienda.\n\n"
            "1. NO vuelva a cobrar al cliente aún.\n"
            "2. Verifique en el portal del sistema si el DTE se generó.\n"
            "3. Los productos siguen en pantalla para evitar pérdidas.",
      );

      try {
        Map<String, dynamic> fallbackResp = {
          "dte": {
            "identificacion": {
              "codigoGeneracion":
                  "ESTADO-DESCONOCIDO-${DateTime.now().millisecondsSinceEpoch}",
              "numeroControl":
                  "TIMEOUT-${DateTime.now().millisecondsSinceEpoch}",
              "fecEmi": DateFormat('yyyy-MM-dd').format(DateTime.now()),
              "horEmi": DateFormat('HH:mm:ss').format(DateTime.now()),
            },
            "receptor": {"nombre": _cliente?.nombre ?? "VERIFICAR EN SISTEMA"},
            "resumen": {"totalPagar": _calcularTotal()},
          },
          "sello": "ESTADO PENDIENTE DE VERIFICACIÓN",
        };

        _imprimirFactura(fallbackResp, tipoDte: tipoDte, esContingencia: true);
      } catch (printError) {
        print("❌ Error imprimiendo fallback: $printError");
      }
    } catch (e) {
      _operacionId = null;
      _operacionPayload = null;
      print("🛑 Error de conexión: $e");

      String errorMsg = e.toString();
      if (errorMsg.contains("SocketException") ||
          errorMsg.contains("Network is unreachable") ||
          errorMsg.contains("Failed host lookup")) {
        _showPremiumAlert(
          title: "Sin Conexión a Internet",
          content:
              "No hay red disponible para contactar al servidor.\nActive el modo contingencia manual si el problema persiste.",
          isError: true,
        );
      } else {
        _showTopToast(
          "Error de comunicación\n${e.toString().substring(0, 60)}...",
          isError: true,
        );
      }
    } finally {
      httpStopwatch?.stop();
      totalStopwatch.stop();
      debugPrint(
        '[TIMER] Proceso completo de envío DTE: '
        '${(totalStopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s '
        '(${totalStopwatch.elapsedMilliseconds} ms)',
      );
      _isProcessingOnline = false;
      if (mounted) {
        setState(() {
          _cargandoMh = false;
        });
      }
    }
  }

  String _numeroALetras(double numero) {
    final List<String> unidades = [
      "",
      "UN",
      "DOS",
      "TRES",
      "CUATRO",
      "CINCO",
      "SEIS",
      "SIETE",
      "OCHO",
      "NUEVE",
    ];
    final List<String> decenas = [
      "",
      "DIEZ",
      "VEINTE",
      "TREINTA",
      "CUARENTA",
      "CINCUENTA",
      "SESENTA",
      "SETENTA",
      "OCHENTA",
      "NOVENTA",
    ];
    final List<String> especiales = [
      "DIEZ",
      "ONCE",
      "DOCE",
      "TRECE",
      "CATORCE",
      "QUINCE",
      "DIECISEIS",
      "DIECISIETE",
      "DIECIOCHO",
      "DIECINUEVE",
    ];

    String convertir(int n) {
      if (n < 10) return unidades[n];
      if (n < 20) return especiales[n - 10];
      if (n < 100) {
        String res = decenas[n ~/ 10];
        if (n % 10 != 0) res += " Y " + unidades[n % 10];
        return res;
      }
      if (n < 1000) {
        if (n == 100) return "CIEN";
        String res = (n ~/ 100 == 1)
            ? "CIENTO"
            : (unidades[n ~/ 100] + "CIENTOS");
        if (n % 100 != 0) res += " " + convertir(n % 100);
        return res;
      }
      if (n < 1000000) {
        String res = (n ~/ 1000 == 1) ? "MIL" : (convertir(n ~/ 1000) + " MIL");
        if (n % 1000 != 0) res += " " + convertir(n % 1000);
        return res;
      }
      return n.toString();
    }

    int entero = numero.toInt();
    int centavos = ((numero - entero) * 100).round();
    return "${convertir(entero)} CON ${centavos.toString().padLeft(2, '0')}/100";
  }

  // ==========================================================
  // CANDADOS Y CACHÉ ESTÁTICA DE HARDWARE (NIVEL GLOBAL)
  // ==========================================================
  static PrinterDevice? _impresoraCacheada;

  // ==========================================================
  // 6. IMPRIMIR FACTURA (BLINDADA PARA WINDOWS USB)
  // ==========================================================
  Future<void> _imprimirFactura(
    Map<String, dynamic> respData, {
    String tipoDte = '01',
    bool esContingencia = false,
  }) async {
    if (_isPrinting) return;
    _isPrinting = true;
    try {
      print("\n[DEBUG] --- Iniciando Proceso de Impresión ---");

      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);
      List<int> bytes = [];

      // 🔴 CORRECCIÓN CRÍTICA: Extraer llaves correctas del backend (o fallback local)
      final dte = respData['dteJson'] ?? respData['dte'] ?? {};
      final sello = respData['selloRecepcion'] ?? respData['sello'] ?? '';
      final identificacion = dte['identificacion'] ?? {};
      final receptor = dte['receptor'] ?? {};
      final resumen = dte['resumen'] ?? {};

      bytes += generator.reset();

      // 1. LOGO
      try {
        final ByteData data = await rootBundle.load('assets/logo.jpg');
        final Uint8List imageBytes = data.buffer.asUint8List();
        final img.Image? originalImage = img.decodeImage(imageBytes);
        if (originalImage != null) {
          final img.Image resizedImage = img.copyResize(
            originalImage,
            width: 420, 
          );
          bytes += generator.image(resizedImage);
        }
      } catch (e) {
        print("[DEBUG] ⚠️ Logo no cargado.");
      }

      // 2. RÓTULO DE CONTINGENCIA
      if (esContingencia) {
        bytes += generator.feed(1);
        bytes += generator.text(
          "DOCUMENTO EN CONTINGENCIA",
          styles: const PosStyles(
            align: PosAlign.center,
            bold: true,
            reverse: true,
          ),
        );
        bytes += generator.text(
          "PENDIENTE DE TRANSMISION AL MH",
          styles: const PosStyles(align: PosAlign.center, bold: true),
        );
        bytes += generator.feed(1);
      }

      // 3. ENCABEZADO EMPRESA
      bytes += generator.text(
        "FRENZO'S",
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size1,
        ),
      );
      bytes += generator.text(
        "ZELAYA PEREZ, FREDDY ALBERTO",
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      bytes += generator.text(
        "NIT: 1118-240389-101-3 | NRC: 328443-0",
        styles: const PosStyles(align: PosAlign.center),
      );
      
      // DIRECCIÓN DIVIDIDA INTELIGENTEMENTE (Ticket de 80mm)
      bytes += generator.text(
        "7A AV. SUR, BO. EL CALVARIO, #62,",
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.text(
        "FTE. A ESC. EDMUNDO CANESSA,",
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.text(
        "SANTA ELENA, USULUTÁN",
        styles: const PosStyles(align: PosAlign.center),
      );

      // --- ACTIVIDADES ECONOMICAS ---
      bytes += generator.feed(1);
      
      // Giro 1
      bytes += generator.text(
        "VENTA AL POR MENOR DE LIBROS,",
        styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
      );
      bytes += generator.text(
        "REVISTAS, PAPEL Y CARTON USADOS",
        styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
      );

      // Giro 2
      bytes += generator.text(
        "ACTIVIDADES DE CORREO DISTINTAS A",
        styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
      );
      bytes += generator.text(
        "LAS ACTIVIDADES POSTALES NACIONALES",
        styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
      );

      // Giro 3
      bytes += generator.text(
        "VENTA AL POR MENOR DE OTROS",
        styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
      );
      bytes += generator.text(
        "PRODUCTOS N.C.P",
        styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
      );

      bytes += generator.hr(ch: '=');

      // 4. DATOS DTE
      bytes += generator.text(
        tipoDte == '01' ? "FACTURA ELECTRONICA" : "CREDITO FISCAL ELECTRONICO",
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      bytes += generator.feed(1);
      bytes += generator.text(
        "NUMERO DE CONTROL:",
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      bytes += generator.text(
        "${identificacion['numeroControl'] ?? ''}",
        styles: const PosStyles(
          align: PosAlign.center,
          fontType: PosFontType.fontA,
        ),
      );
      bytes += generator.feed(1);
      bytes += generator.text(
        "CODIGO DE GENERACION:",
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      bytes += generator.text(
        "${identificacion['codigoGeneracion'] ?? ''}",
        styles: const PosStyles(
          align: PosAlign.center,
          fontType: PosFontType.fontA,
        ),
      );

      if (!esContingencia && sello.toString().isNotEmpty) {
        bytes += generator.feed(1);
        bytes += generator.text(
          "SELLO DE RECEPCION MH:",
          styles: const PosStyles(align: PosAlign.center, bold: true),
        );
        bytes += generator.text(
          sello,
          styles: const PosStyles(
            align: PosAlign.center,
            fontType: PosFontType.fontA,
          ),
        );
      }

      bytes += generator.hr();

      // 5. FECHA Y CLIENTE
      bytes += generator.row([
        PosColumn(
          text: "FECHA: ${identificacion['fecEmi'] ?? ''}",
          width: 7,
          styles: const PosStyles(bold: true),
        ),
        PosColumn(
          text:
              "HORA: ${identificacion['horEmi']?.toString().substring(0, 5) ?? ''}",
          width: 5,
          styles: const PosStyles(align: PosAlign.right, bold: true),
        ),
      ]);

      bytes += generator.feed(1);
      bytes += generator.text(
        "CLIENTE: ${receptor['nombre'] ?? 'CONSUMIDOR FINAL'}".toUpperCase(),
        styles: const PosStyles(bold: true),
      );
      if (receptor['numDocumento'] != null && receptor['numDocumento'].toString().isNotEmpty) {
        bytes += generator.text(
          "DOC: ${receptor['numDocumento']}",
          styles: const PosStyles(bold: true),
        );
      }
      bytes += generator.hr(ch: '-');

      // 6. DETALLE DE PRODUCTOS
      bytes += generator.row([
        PosColumn(
          text: "DESCRIPCION",
          width: 7,
          styles: const PosStyles(bold: true),
        ),
        PosColumn(
          text: "CANT",
          width: 2,
          styles: const PosStyles(align: PosAlign.center, bold: true),
        ),
        PosColumn(
          text: "SUBT",
          width: 3,
          styles: const PosStyles(align: PosAlign.right, bold: true),
        ),
      ]);
      bytes += generator.hr();

      if (dte['cuerpoDocumento'] != null) {
        for (var item in dte['cuerpoDocumento']) {
          bytes += generator.text("${item['descripcion']}".toUpperCase());
          double cant =
              double.tryParse(item['cantidad']?.toString() ?? '0') ?? 0.0;
          double pUni =
              double.tryParse(item['precioUni']?.toString() ?? '0') ?? 0.0;
          double vGrav =
              double.tryParse(item['ventaGravada']?.toString() ?? '0') ?? 0.0;

          bytes += generator.row([
            PosColumn(
              text: "  ${cant.toInt()} x \$${pUni.toStringAsFixed(2)}",
              width: 8,
            ),
            PosColumn(
              text: "\$${vGrav.toStringAsFixed(2)}",
              width: 4,
              styles: const PosStyles(align: PosAlign.right),
            ),
          ]);
        }
      }
      bytes += generator.hr();

      // 7. TOTALES
      final double totalGravada =
          double.tryParse(resumen['totalGravada']?.toString() ?? '0') ?? 0.0;
      final double totalPagarBruto =
          double.tryParse(resumen['totalPagar']?.toString() ?? '0') ?? 0.0;

      double valorIva = 0;
      double valorRetencion =
          double.tryParse(resumen['reteRenta']?.toString() ?? '0') ?? 0.0;

      if (tipoDte == '03' &&
          resumen['tributos'] != null &&
          resumen['tributos'] is List) {
        final List tributos = resumen['tributos'];
        for (var t in tributos) {
          if (t is Map && t['codigo'] == '20') {
            valorIva = double.tryParse(t['valor']?.toString() ?? '0') ?? 0.0;
            break;
          }
        }
      }

      // Impresión de bloque de totales
      if (tipoDte == '03') {
        bytes += generator.row([
          PosColumn(text: "SUMA GRAVADA:", width: 8),
          PosColumn(
            text: "\$${totalGravada.toStringAsFixed(2)}",
            width: 4,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
        bytes += generator.row([
          PosColumn(text: "13% IVA (+):", width: 8),
          PosColumn(
            text: "\$${valorIva.toStringAsFixed(2)}",
            width: 4,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);

        if (valorRetencion > 0) {
          bytes += generator.row([
            PosColumn(text: "RENTA 10% (-):", width: 8),
            PosColumn(
              text: "\$${valorRetencion.toStringAsFixed(2)}",
              width: 4,
              styles: const PosStyles(align: PosAlign.right),
            ),
          ]);
        }
      } else {
        bytes += generator.row([
          PosColumn(text: "SUBTOTAL:", width: 8),
          PosColumn(
            text: "\$${totalPagarBruto.toStringAsFixed(2)}",
            width: 4,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }

      bytes += generator.hr(ch: '=');

      // --- 1. CÁLCULO DEL NETO REAL ---
      final double totalNeto = totalPagarBruto - valorRetencion;

      // --- 2. IMPRESIÓN DEL TOTAL A PAGAR ---
      bytes += generator.row([
        PosColumn(
          text: "TOTAL A PAGAR:",
          width: 7,
          styles: const PosStyles(bold: true, height: PosTextSize.size2),
        ),
        PosColumn(
          text: "\$${totalNeto.toStringAsFixed(2)}",
          width: 5,
          styles: const PosStyles(
            align: PosAlign.right,
            bold: true,
            height: PosTextSize.size2,
          ),
        ),
      ]);

      String metodoPago = "EFECTIVO";
      if (resumen['pagos'] != null && resumen['pagos'].isNotEmpty) {
        final cod = resumen['pagos'][0]['codigo'];
        metodoPago = cod == '01'
            ? "EFECTIVO"
            : cod == '02'
            ? "TARJETA"
            : "OTRO";
      }

      bytes += generator.row([
        PosColumn(
          text: "FORMA DE PAGO:",
          width: 7,
          styles: const PosStyles(bold: true),
        ),
        PosColumn(
          text: metodoPago,
          width: 5,
          styles: const PosStyles(align: PosAlign.right, bold: true),
        ),
      ]);

      if (resumen['totalLetras'] != null) {
        String letrasNetas = _numeroALetras(totalNeto);

        bytes += generator.feed(1);
        bytes += generator.text(
          "SON: ${letrasNetas.toUpperCase()} USD",
          styles: const PosStyles(
            align: PosAlign.center,
            bold: true,
            fontType: PosFontType.fontB,
          ),
        );
      }

      // 8. QR
      if (!esContingencia) {
        bytes += generator.feed(1);
        final urlQR =
            "https://admin.factura.gob.sv/consultaPublica?ambiente=${identificacion['ambiente']}&codGen=${identificacion['codigoGeneracion']}&fechaEmi=${identificacion['fecEmi']}";
        bytes += generator.qrcode(urlQR, size: QRSize.size5);
      }

      // 9. PIE
      bytes += generator.feed(1);
      bytes += generator.text(
        "¡GRACIAS POR TU COMPRA!",
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      bytes += generator.feed(3);
      bytes += generator.cut();

      // ==========================================================
      // 10. COMUNICACIÓN USB NATIVA (DESCUBRIMIENTO AGRESIVO)
      // ==========================================================
      if (_impresoraCacheada == null) {
        List<PrinterDevice> dispositivosEncontrados = [];
        StreamSubscription? discoverySub;

        print("[DEBUG] Escaneando puertos USB...");
        try {
          discoverySub = PrinterManager.instance
              .discovery(type: PrinterType.usb)
              .listen((device) {
                dispositivosEncontrados.add(device);
              });

          // Darle tiempo al OS para listar periféricos
          await Future.delayed(const Duration(milliseconds: 1500));
        } finally {
          await discoverySub?.cancel();
        }

        if (dispositivosEncontrados.isNotEmpty) {
          try {
            // 1. Intentar coincidencia por nombres comunes del mercado
            _impresoraCacheada = dispositivosEncontrados.firstWhere((d) {
              final n = d.name.toUpperCase();
              return n.contains('POS') ||
                  n.contains('USB') ||
                  n.contains('PRINTER') ||
                  n.contains('THERMAL') ||
                  n.contains('GENERIC') ||
                  n.contains('TEXT');
            });
            print(
              "[DEBUG] ✅ Impresora detectada por nombre: ${_impresoraCacheada!.name}",
            );
          } catch (_) {
            // 2. RESPALDO CRÍTICO: Si no coincide el nombre, pero hay dispositivos USB,
            // forzamos la conexión al primer dispositivo encontrado.
            _impresoraCacheada = dispositivosEncontrados.first;
            print(
              "[DEBUG] ⚠️ Impresora detectada por respaldo (Fuerza Bruta): ${_impresoraCacheada!.name}",
            );
          }
        }
      }

      // Validación final tras el escaneo
      if (_impresoraCacheada == null) {
        if (mounted) {
          _showTopToast("Impresora USB no detectada en esta PC", isError: true);
        }
        return;
      }

      print("[DEBUG] Conectando a puerto: ${_impresoraCacheada!.name}");
      bool isConnected = false;
      try {
        isConnected = await PrinterManager.instance.connect(
          type: PrinterType.usb,
          model: UsbPrinterInput(
            name: _impresoraCacheada!.name,
            productId: _impresoraCacheada!.productId,
            vendorId: _impresoraCacheada!.vendorId,
          ),
        );

        if (isConnected) {
          await PrinterManager.instance.send(type: PrinterType.usb, bytes: bytes);
          print("[DEBUG] 🚀 Ticket impreso exitosamente vía USB.");
        } else {
          throw Exception("Fallo de conexión nativa al puerto USB.");
        }
      } finally {
        if (isConnected) {
          try {
            await PrinterManager.instance.disconnect(type: PrinterType.usb);
          } catch (_) {}
        }
      }
    } catch (e) {
      print("[DEBUG CRÍTICO] ❌ Error en impresión: $e");
      if (mounted) {
        _showTopToast("Error de hardware: Revise conexión USB", isError: true);
      }
    } finally {
      _isPrinting = false;
    }
  }
  
  Future<void> _procesarEnContingenciaManual() async {
    final Map<String, dynamic>? resultadoModal =
        await showDialog<Map<String, dynamic>>(
          context: context,
          builder: (context) => const ContingencyDateModal(
            esForzadoPorUsuario:
                true, // Esto cambia el color a Azul en el Modal
          ),
          barrierDismissible: false,
        );

    if (resultadoModal == null) {
      _showTopToast("Venta cancelada por el usuario", isInfo: true);
      return;
    }

    // 1. Extraemos los 3 valores que devuelve el modal corregido
    final String fecha = resultadoModal['fecha'];
    final String hora = resultadoModal['hora'];
    final int motivo = resultadoModal['motivo']; // <--- El 3 o 4 seleccionado

    // 2. Procesar enviando el motivo a la función corregida
    await _procesarContingencia(
      fecha: fecha,
      hora: hora,
      tipoContingencia: motivo, // <--- Se lo pasamos aquí
    );
  }

  // ==========================================================
  // 7. NUEVO: LIMPIAR VENTA CON REFRESCO AUTOMÁTICO
  // ==========================================================
  void _limpiarVenta() {
    setState(() {
      _carrito.clear();
      _cliente = null;
      _tipoFactura = 'CONSUMIDOR_FINAL';
      _metodoPago = '01';
      _referenciaPago = null;
      _modoContingencia = false;
      _actividadEconomica = 'PRIMARIA';
    });

    if (widget.active) _cargarProductosDesdeApi(query: _searchController.text);
  }

  // ==========================================================
  // 9. MÉTODO PARA MANEJAR CÓDIGOS DE BARRAS ESCANEADOS
  // ==========================================================
  ProductoModel? _buscarProductoPorSKU(String sku) {
    try {
      return _productosCatalogo.firstWhere((producto) {
        final productoSku = producto.sku;
        if (productoSku == null || productoSku.isEmpty) return false;
        return productoSku.trim().toUpperCase() == sku.trim().toUpperCase();
      });
    } catch (e) {
      return null;
    }
  }

  bool _esCodigoDeBarrasValido(String input) {
    final limpio = input.trim();
    if (limpio.isEmpty) return false;

    if (RegExp(r'^[0-9]{13}$').hasMatch(limpio)) return true;
    if (RegExp(r'^[0-9]{8}$').hasMatch(limpio)) return true;
    if (RegExp(r'^[0-9]{12}$').hasMatch(limpio)) return true;
    if (limpio.length >= 3 && limpio.length <= 20) return true;

    return false;
  }

  void _manejarCodigoBarrasEscaneado(String codigoBarras) {
    // Validar que sea un código de barras válido
    if (!_esCodigoDeBarrasValido(codigoBarras)) {
      _showTopToast('Código inválido: $codigoBarras', isError: true);
      return;
    }

    // Buscar producto por SKU
    final producto = _buscarProductoPorSKU(codigoBarras);

    if (producto != null) {
      // Agregar automáticamente al carrito
      _agregarAlCarrito(producto);

      // Feedback visual
      _showTopToast('✓ ${producto.nombre}: Agregado al carrito', isInfo: false);
    } else {
      // Producto no encontrado
      _showTopToast('✗ Producto no encontrado: $codigoBarras', isError: true);

      // Mostrar modal para agregar producto manualmente
      _mostrarModalProductoNoEncontrado(codigoBarras);
    }
  }

  void _mostrarModalProductoNoEncontrado(String sku) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              Icons.search_off_rounded,
              color: Colors.orange.shade700,
              size: 28,
            ),
            const SizedBox(width: 12),
            const Text('¡Ups! No encontrado'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'El código que escaneaste no coincide con ningún producto registrado:',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 15),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                sku,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.primary,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              '¿Deseas registrarlo como un producto nuevo ahora mismo?',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 15,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'OMITIR',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _agregarProductoManualPorSKU(sku);
            },
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('NUEVO PRODUCTO'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  void _agregarProductoManualPorSKU(String sku) {
    // Buscar producto para verificar stock
    final producto = _buscarProductoPorSKU(sku);

    // NUEVO: Si el producto existe pero está agotado, mostrar mensaje
    if (producto != null && producto.stock <= 0) {
      _showTopToast(
        "${producto.nombre}: No se puede agregar manualmente - Stock agotado",
        isError: true,
      );
      return;
    }

    setState(() {
      _carrito.add(
        VentaItemModel(
          id: 'MANUAL_${DateTime.now().millisecondsSinceEpoch}',
          sku: sku,
          nombre: producto != null
              ? '${producto.nombre} (MANUAL)'
              : 'PRODUCTO ESCANEADO ($sku)',
          cantidad: 1,
          precioUnitario: producto?.precio ?? 0.0,
          descuento: 0.0,
          esManual: true,
          stockMaximo: producto?.stock,
        ),
      );
    });

    _showTopToast(
      producto != null
          ? '${producto.nombre}: Agregado manualmente al ticket'
          : 'Producto manual agregado',
      isInfo: true,
    );
  }

  // ==========================================================
  // MODO DESARROLLADOR Y PRUEBAS (SANDBOX)
  // ==========================================================
  void _abrirSandboxDesarrollador() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => WillPopScope(
        onWillPop: () async {
          // El tercer blindaje: Confirmar antes de cerrar por error
          return await showDialog(
                context: ctx,
                builder: (context) => AlertDialog(
                  title: const Text("¿Salir de pruebas?"),
                  content: const Text(
                    "Volverás a la caja registradora principal.",
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text("CANCELAR"),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text("SALIR"),
                    ),
                  ],
                ),
              ) ??
              false;
        },
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            width: 450,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.developer_mode,
                  size: 50,
                  color: Colors.blueGrey,
                ),
                const SizedBox(height: 16),
                const Text(
                  "ENTORNO DE PRUEBAS DE HARDWARE",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  "Selecciona el DTE falso que deseas inyectar a la tiquetera:",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.receipt_long),
                    label: const Text("TEST: IMPRIMIR CONSUMIDOR FINAL"),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.blue[700],
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _generarFacturaFalsa('01'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.business),
                    label: const Text("TEST: IMPRIMIR CRÉDITO FISCAL"),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.purple[700],
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _generarFacturaFalsa('03'),
                  ),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => Navigator.maybePop(ctx),
                  child: const Text(
                    "CERRAR ENTORNO DE PRUEBAS",
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _generarFacturaFalsa(String tipoDte) {
    // Generación de un payload idéntico al que devuelve el servidor
    final mockRespData = {
      "dte": {
        "identificacion": {
          "numeroControl":
              "DTE-TEST-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}",
          "codigoGeneracion": "TEST0000-0000-0000-0000-000000000000",
          "fecEmi": DateFormat('yyyy-MM-dd').format(DateTime.now()),
          "horEmi": DateFormat('HH:mm:ss').format(DateTime.now()),
          "ambiente": "00",
        },
        "receptor": {
          "nombre": tipoDte == '01'
              ? "CLIENTE DE PRUEBA CF"
              : "EMPRESA DE PRUEBA SA DE CV",
          "numDocumento": tipoDte == '01' ? "00000000-0" : "0000-000000-000-0",
        },
        "cuerpoDocumento": [
          {
            "descripcion": "ARTÍCULO FALSO DE PRUEBA 1",
            "cantidad": 2,
            "precioUni": 5.00,
            "ventaGravada": 10.00,
          },
          {
            "descripcion": "ARTÍCULO FALSO DE PRUEBA 2",
            "cantidad": 1,
            "precioUni": 15.50,
            "ventaGravada": 15.50,
          },
        ],
        "resumen": {
          "totalGravada": 42.50,
          "tributos": [
            {"codigo": "20", "valor": 5.52},
          ],
          "reteRenta": 4.25, // <--- 10% EXACTO DE 42.50 (Llave corregida)
          "totalPagar": 43.77, // <--- (42.50 + 5.52) - 4.25
          "pagos": [
            {"codigo": "01"},
          ],
          "totalLetras": "CUARENTA Y TRES CON 77/100",
        },
      },
      "sello": "SELLO-TEST-HARDWARE-NO-VALIDO",
    };

    _imprimirFactura(mockRespData, tipoDte: tipoDte, esContingencia: false);
    _showTopToast("Enviando prueba a la cola de impresión...", isInfo: true);
  }

  // ==========================================================
  // CANDADO DE SEGURIDAD PARA MODO DESARROLLADOR
  // ==========================================================
  void _mostrarDialogoAutenticacionDesarrollador() {
    final TextEditingController passController = TextEditingController();
    bool obscureText = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateModal) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.lock_person_rounded,
                  color: Colors.red[800],
                  size: 28,
                ),
                const SizedBox(width: 10),
                const Text(
                  "Acceso Restringido",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Este entorno es exclusivo para diagnóstico y configuración de hardware.",
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passController,
                  obscureText: obscureText,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: "Contraseña de Administrador",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.red[800]!, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureText ? Icons.visibility_off : Icons.visibility,
                        color: Colors.grey,
                      ),
                      onPressed: () {
                        setStateModal(() {
                          obscureText = !obscureText;
                        });
                      },
                    ),
                  ),
                  onSubmitted: (value) {
                    // Permitir autenticar presionando Enter
                    _procesarAutenticacionDesarrollador(ctx, value);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  "CANCELAR",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[800],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => _procesarAutenticacionDesarrollador(
                  ctx,
                  passController.text,
                ),
                child: const Text(
                  "AUTENTICAR",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _procesarAutenticacionDesarrollador(BuildContext ctx, String input) {
    if (input == "adapta123") {
      Navigator.pop(ctx);
      _abrirSandboxDesarrollador();
    } else {
      Navigator.pop(ctx);
      _showTopToast("Acceso denegado: Credenciales incorrectas", isError: true);
    }
  }

  // ==========================================================
  // 10. MANEJADOR DE TECLAS GLOBAL (ACTUALIZADO CON F5)
  // ==========================================================
  void _handleGlobalKeyPress(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      // F2 para agregar manual
      if (event.logicalKey == LogicalKeyboardKey.f2) {
        setState(() => _compactPane = 1);
        _agregarItemManual();
      }
      // F5 para refrescar productos
      if (event.logicalKey == LogicalKeyboardKey.f5) {
        _refrescarProductos();
      }
      // SUPRIMIR (Delete) para eliminar líneas vacías agregadas con F2
      if (event.logicalKey == LogicalKeyboardKey.delete) {
        _eliminarItemsManualesVacios();
      }
      // F12 para procesar venta
      if (event.logicalKey == LogicalKeyboardKey.f12) {
        _procesarVenta();
      }
      // NUEVO: F9 Disparador con candado para el entorno de pruebas
      if (event.logicalKey == LogicalKeyboardKey.f9) {
        _mostrarDialogoAutenticacionDesarrollador();
      }
    }
  }
}


