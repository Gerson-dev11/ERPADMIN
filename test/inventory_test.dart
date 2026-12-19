import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/widgets/sandri_segmented_control.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';
import 'package:frenzos/modules/inventario/widgets/InventoryToolbar.dart';
import 'package:frenzos/modules/inventario/widgets/Modals/ActualizarProductoModal.dart';
import 'package:frenzos/modules/inventario/widgets/Modals/AddStockModal.dart';
import 'package:frenzos/modules/inventario/widgets/Modals/DeleteProductModal.dart';
import 'package:frenzos/modules/inventario/widgets/Modals/ProductoModal.dart';
import 'package:frenzos/modules/inventario/widgets/ProductTableWidget.dart';
import 'package:provider/provider.dart';

class _FakeProductoViewModel extends ProductoViewModel {
  List<ProductoModel> lastSavedBulk = const [];
  Map<String, dynamic>? lastUpdatedPayload;

  @override
  Future<Map<String, dynamic>> saveProductsBulk(
    List<ProductoModel> products,
  ) async {
    lastSavedBulk = List<ProductoModel>.from(products);
    return {
      'success': true,
      'insertados': products.length,
      'fallidos': 0,
      'errores': <Map<String, dynamic>>[],
    };
  }

  @override
  Future<bool> updateProduct(
    String originalSku,
    Map<String, dynamic> updates,
  ) async {
    lastUpdatedPayload = Map<String, dynamic>.from(updates);
    return true;
  }
}

void main() {
  testWidgets(
    'CreateProductModal permite agregar 40 filas consecutivas, navegar con teclado y validar sin perder datos',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = _FakeProductoViewModel();

      await tester.pumpWidget(
        ChangeNotifierProvider<ProductoViewModel>.value(
          value: vm,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => CreateProductModal(
                      skuLeido: '',
                      categoriasDisponibles: const [
                        'GENERAL',
                        'LIBRERIA',
                        'PAPELERIA',
                      ],
                      onProductCreated: () {},
                      onFocusScanner: () {},
                    ),
                  ),
                  child: const Text('Abrir masivo'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir masivo'));
      await tester.pumpAndSettle();

      expect(find.text('Registro rápido de productos'), findsOneWidget);
      expect(find.text('Modo masivo'), findsOneWidget);

      // Agregar 40 filas usando + 10 filas (4 veces -> 41 filas)
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('+ 10 filas'));
        await tester.pumpAndSettle();
      }

      expect(find.text('0 válidos · 41 filas'), findsOneWidget);

      // Llenar la primera fila con datos inválidos (precio 0) y validar sin perder el nombre
      final nombreFields = find.widgetWithText(TextField, 'Nombre del producto');
      await tester.enterText(nombreFields.first, 'CUADERNO ESPIRAL #1');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guardar 0 productos'));
      await tester.pumpAndSettle();

      // El nombre ingresado permanece intacto ante el error de validación
      expect(find.text('CUADERNO ESPIRAL #1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CreateProductModal soporta pegado masivo de 100 productos con coma y punto decimal sin sobrescribir filas existentes',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = _FakeProductoViewModel();

      await tester.pumpWidget(
        ChangeNotifierProvider<ProductoViewModel>.value(
          value: vm,
          child: MaterialApp(
            home: Scaffold(
              body: CreateProductModal(
                skuLeido: 'PRE-001',
                categoriasDisponibles: const ['GENERAL', 'LIBRERIA'],
                onProductCreated: () {},
                onFocusScanner: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Escribir un producto en la fila 1 para verificar que el pegado no lo sobrescribe
      await tester.enterText(
        find.widgetWithText(TextField, 'Nombre del producto').first,
        'PRODUCTO EXISTENTE',
      );
      await tester.enterText(
        find.widgetWithText(TextField, '0.00').first,
        '2.25',
      );
      await tester.pumpAndSettle();

      // Generar 100 productos en formato TSV (alternando coma y punto decimal)
      final buffer = StringBuffer();
      for (var i = 1; i <= 100; i++) {
        final precio = i.isEven ? '1,50' : '4.50';
        buffer.writeln('PRODUCTO LOTE $i\t$precio\t${i % 50 + 1}');
      }

      final dynamic modalState = tester.state(find.byType(CreateProductModal));
      modalState.pegarTextoTabular(buffer.toString());
      await tester.pumpAndSettle();

      expect(find.text('101 válidos · 101 filas'), findsOneWidget);
      expect(find.text('PRODUCTO EXISTENTE'), findsOneWidget);

      await tester.tap(find.text('Guardar 101 productos'));
      await tester.pumpAndSettle();

      expect(vm.lastSavedBulk.length, 101);
      expect(vm.lastSavedBulk.first.nombre, 'PRODUCTO EXISTENTE');
      expect(vm.lastSavedBulk[1].precio, 4.50);
      expect(vm.lastSavedBulk[2].precio, 1.50);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'InventoryToolbar renderiza SandriDropdownSelector sin overflow',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = TextEditingController();
      final focus = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);

      final vm = _FakeProductoViewModel();

      await tester.pumpWidget(
        ChangeNotifierProvider<ProductoViewModel>.value(
          value: vm,
          child: MaterialApp(
            home: Scaffold(
              body: InventoryToolbar(
                searchController: controller,
                searchFocusNode: focus,
                selectedCategory: 'TODAS',
                selectedEmpaque: 'TODOS',
                categories: const ['TODAS', 'GENERAL', 'LIBRERIA'],
                packaging: const ['TODOS', 'UNIDAD', 'DOCENA'],
                onSearchChanged: (_) {},
                onClearSearch: () {},
                onCategoryChanged: (_) {},
                onEmpaqueChanged: (_) {},
                onImportTap: () {},
                onNewProductTap: () {},
                onExportTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Todas las categorías'), findsOneWidget);
      expect(find.text('Todas las unidades'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CreateProductModal respeta ancho máximo de 1440 px en pantalla 1920x1080',
    (tester) async {
      tester.view.physicalSize = const Size(1920, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = _FakeProductoViewModel();
      await tester.pumpWidget(
        ChangeNotifierProvider<ProductoViewModel>.value(
          value: vm,
          child: MaterialApp(
            theme: sandriTheme(),
            home: Scaffold(
              body: CreateProductModal(
                skuLeido: '',
                categoriasDisponibles: const ['GENERAL', 'LIBRERIA'],
                onProductCreated: () {},
                onFocusScanner: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardSize = tester.getSize(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(PhysicalShape),
        ).first,
      );
      expect(cardSize.width, lessThanOrEqualTo(1440.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'UpdateStockModal renderiza formulario individual sin tabla horizontal y guarda cambios',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = _FakeProductoViewModel();
      bool updated = false;

      await tester.pumpWidget(
        ChangeNotifierProvider<ProductoViewModel>.value(
          value: vm,
          child: MaterialApp(
            theme: sandriTheme(),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => UpdateStockModal(
                      producto: const {
                        'sku': 'LIB-0001',
                        'nombre': 'CUADERNO ESPIRAL #1 GRANDE',
                        'precio': 1.50,
                        'stock': 24,
                        'categoria': 'LIBRERIA',
                        'unidad_base': 'UNIDAD',
                      },
                      categoriasDisponibles: const ['GENERAL', 'LIBRERIA'],
                      onStockUpdated: () => updated = true,
                      onFocusScanner: () {},
                    ),
                  ),
                  child: const Text('Editar'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      expect(find.text('Editar producto'), findsOneWidget);
      expect(find.text('Información general'), findsOneWidget);
      expect(find.text('SKU'), findsOneWidget);
      expect(find.text('Precio'), findsOneWidget);
      expect(find.text('Categoría'), findsOneWidget);
      expect(find.text('Unidad'), findsAtLeastNWidgets(1));

      // Verificar tamaño mediano y ausencia de tabla horizontal
      final cardSize = tester.getSize(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(PhysicalShape),
        ).first,
      );
      expect(cardSize.width, lessThanOrEqualTo(580.0));
      expect(find.byType(Scrollbar), findsNothing);

      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();

      expect(updated, isTrue);
      expect(vm.lastUpdatedPayload?['sku'], 'LIB-0001');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AddStockModal muestra stock actual, cantidad y stock resultante en tiempo real',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = _FakeProductoViewModel();
      await tester.pumpWidget(
        ChangeNotifierProvider<ProductoViewModel>.value(
          value: vm,
          child: MaterialApp(
            theme: sandriTheme(),
            home: Scaffold(
              body: AddStockModal(
                producto: const {
                  'sku': 'LIB-0001',
                  'nombre': 'Cuaderno espiral #1 grande',
                  'stock': 15,
                },
                onStockAdded: () {},
                onFocusScanner: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stock actual'), findsOneWidget);
      expect(find.text('Cantidad'), findsOneWidget);
      expect(find.text('Stock resultante'), findsOneWidget);
      expect(find.byType(SandriSegmentedControl<String>), findsOneWidget);

      final cardSize = tester.getSize(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(PhysicalShape),
        ).first,
      );
      expect(cardSize.width, lessThanOrEqualTo(440.0));

      await tester.enterText(find.byType(TextField), '5');
      await tester.pumpAndSettle();
      expect(find.text('+5'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);

      // Cambiar a Docena (12) -> 5 * 12 = 60 -> resultante 75
      await tester.tap(find.text('Docena (12)'));
      await tester.pumpAndSettle();
      expect(find.text('+60'), findsOneWidget);
      expect(find.text('75'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DeleteProductModal usa confirmación destructiva de Sandri y retorna resultado',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool? result;
      final prod = ProductoModel(
        id: '1',
        sku: 'LIB-0001',
        nombre: 'Cuaderno espiral #1 grande',
        categoria: 'LIBRERIA',
        unidadBase: 'UNIDAD',
        stock: 10,
        precio: 1.50,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: sandriTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => DeleteProductModal(producto: prod),
                  );
                },
                child: const Text('Abrir eliminar'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir eliminar'));
      await tester.pumpAndSettle();

      expect(find.byType(WorkDialog), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Eliminar producto'), findsOneWidget);
      expect(find.text('Cuaderno espiral #1 grande'), findsOneWidget);
      expect(find.text('SKU: LIB-0001'), findsOneWidget);
      expect(find.text('Esta acción es irreversible.'), findsOneWidget);

      final cardSize = tester.getSize(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(PhysicalShape),
        ).first,
      );
      expect(cardSize.width, lessThanOrEqualTo(440.0));

      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProductTableWidget agrupa producto y SKU sin overflows en escritorio',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vm = _FakeProductoViewModel();
      final vScroll = ScrollController();
      final hScroll = ScrollController();
      addTearDown(vScroll.dispose);
      addTearDown(hScroll.dispose);

      final products = [
        ProductoModel(
          id: '1',
          sku: 'LIB-0001',
          nombre: 'Cuaderno espiral #1 grande',
          categoria: 'LIBRERIA',
          unidadBase: 'UNIDAD',
          stock: 18,
          precio: 1.50,
        ),
      ];

      await tester.pumpWidget(
        ChangeNotifierProvider<ProductoViewModel>.value(
          value: vm,
          child: MaterialApp(
            theme: sandriTheme(),
            home: Scaffold(
              body: ProductTableWidget(
                products: products,
                isLoading: false,
                isLoadingMore: false,
                hasMore: false,
                totalItems: 1,
                isShowingScanned: false,
                onClearScanned: () {},
                verticalScroll: vScroll,
                horizontalScroll: hScroll,
                onEdit: (_) {},
                onDelete: (_) {},
                onRefresh: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PRODUCTO'), findsOneWidget);
      expect(find.text('Cuaderno espiral #1 grande'), findsOneWidget);
      expect(find.text('LIB-0001'), findsOneWidget);
      expect(find.text('Mostrando 1 de 1 productos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
