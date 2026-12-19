import 'package:flutter/material.dart';
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';
import 'package:frenzos/modules/clientes/Modals/ClienteFormDialog.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:frenzos/modules/punto_de_venta/Models/VentaModel.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/POSProductList.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/POSSerach.dart';
import 'package:frenzos/modules/punto_de_venta/Widgets/POSTicket.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/modules/clientes/Modals/crearcliente.dart';
import 'package:frenzos/modules/punto_de_venta/Views/VentasView.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:frenzos/modules/clientes/ViwModel/ViewModel.dart';

void main() {
  testWidgets('La caja compacta alterna catálogo y ticket sin desbordar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(340, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await http.runWithClient(() async {
      final scheme = ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.dark,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: sandriTheme(scheme: scheme),
          home: const Scaffold(body: VentasScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ticket (0)'));
      await tester.pumpAndSettle();
      expect(find.text('Finalizar venta'), findsOneWidget);
      expect(find.text('F12'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => MockClient((_) async => http.Response('{"data":[]}', 200)));
  });

  testWidgets(
    'El formulario de cliente conserva las acciones en una ventana estrecha',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(340, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ClientesViewModel(),
          child: MaterialApp(
            theme: sandriTheme(),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => CrearClienteModal(onClienteCreado: () {}),
                  ),
                  child: const Text('Abrir formulario'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir formulario'));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo cliente'), findsOneWidget);
      await tester.tap(find.text('Guardar cliente'));
      await tester.pumpAndSettle();
      expect(find.text('Campo requerido'), findsWidgets);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo cliente'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'POSTicket cambia entre Consumidor Final (DTE-01) y Crédito Fiscal (DTE-03) conservando importes y carrito',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final cf = ClienteModel(
        id: 0,
        nombre: 'CONSUMIDOR FINAL',
        nit: '',
        direccion: 'SAN MIGUEL',
        tipoCliente: 'NATURAL',
      );
      final ccf = ClienteModel(
        id: 2,
        nombre: 'EMPRESA PRUEBA S.A.',
        nit: '0614-120390-101-2',
        nrc: '123456-7',
        direccion: 'SAN SALVADOR',
        tipoCliente: 'JURIDICO',
      );
      final items = [
        VentaItemModel(
          id: '1',
          sku: 'SKU-01',
          nombre: 'CUADERNO ESPIRAL',
          precioUnitario: 11.30,
          cantidad: 2,
          esManual: false,
        ),
      ];

      ClienteModel currentClient = cf;
      String currentType = 'CONSUMIDOR_FINAL';

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return Column(
                    children: [
                      TextButton(
                        onPressed: () => setState(() {
                          currentClient = ccf;
                          currentType = 'CREDITO_FISCAL';
                        }),
                        child: const Text('Cambiar a CCF'),
                      ),
                      Expanded(
                        child: POSTicket(
                          cliente: currentClient,
                          items: items,
                          tipoFactura: currentType,
                          metodoPago: '01',
                          actividadEconomica: 'PRIMARIA',
                          onActividadChanged: (_) {},
                          onSelectClient: () {},
                          onInvoiceTypeChanged: (_) {},
                          onMetodoPagoChanged: (_, {referencia}) {},
                          onRemoveItem: (_) {},
                          onProcessSale: () {},
                          onUpdateItem: (_, _) {},
                          onAddManualItem: () {},
                          isProcessing: false,
                          onContingencyModeChanged: (_) {},
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('DTE-01'), findsWidgets);
      expect(find.text(r'$22.60'), findsWidgets);

      await tester.tap(find.text('Cambiar a CCF'));
      await tester.pumpAndSettle();

      expect(find.textContaining('DTE-03'), findsWidgets);
      expect(find.text('EMPRESA PRUEBA S.A.'), findsOneWidget);
      expect(find.text(r'$22.60'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'POSSearchBar oculta filtros de categoría y conserva búsqueda y movimiento reducido',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      bool entered = false;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: POSSearchBar(
                controller: controller,
                onEnterPressed: () => entered = true,
                categories: const ['TODOS', 'LIBRERIA', 'PAPELERIA'],
                selectedCategory: 'TODOS',
                onCategorySelected: (_) {},
                isListNavigationActive: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('LIBRERIA'), findsNothing);
      expect(find.text('PAPELERIA'), findsNothing);
      await tester.enterText(find.byType(TextField), 'CUADERNO');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(entered, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProductListTile muestra nombres largos completos en 2 niveles sin overflow',
    (tester) async {
      final producto = ProductoModel(
        id: '10',
        sku: 'LAP-0001',
        nombre: 'CAJA DE LAPICEROS AZUL PUNTA FINA CON 12 UNIDADES ESCOLARES',
        categoria: 'LIBRERIA',
        precio: 3.60,
        stock: 0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 310,
              child: ProductListTile(
                producto: producto,
                isSelected: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('CAJA DE LAPICEROS AZUL PUNTA FINA CON 12 UNIDADES ESCOLARES'),
        findsOneWidget,
      );
      expect(find.text('Agotado'), findsOneWidget);
      expect(find.text(r'$3.60'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ClienteFormDialog alterna visualmente entre Consumidor final y Crédito fiscal',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => ClienteFormDialog(onSaved: (_) {}),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.text('Persona natural'), findsOneWidget);
      expect(find.text('Contribuyente'), findsOneWidget);
      expect(find.text('NRC'), findsNothing);

      await tester.tap(find.text('Crédito fiscal'));
      await tester.pumpAndSettle();

      expect(find.text('NRC'), findsWidgets);
      expect(find.text('NIT o DUI fiscal'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SandriDropdownSelector mantiene el ancho del campo activador y selecciona opciones',
    (tester) async {
      String selected = '01';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return SandriDropdownSelector<String>(
                      selectedValue: selected,
                      options: const [
                        SandriDropdownOption(value: '01', label: 'EFECTIVO'),
                        SandriDropdownOption(
                          value: '05',
                          label: 'TRANSFERENCIA',
                        ),
                      ],
                      onSelected: (v) => setState(() => selected = v),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final triggerSize = tester.getSize(
        find.byType(SandriDropdownSelector<String>),
      );
      expect(triggerSize.width, 240);

      await tester.tap(find.text('EFECTIVO'));
      await tester.pumpAndSettle();

      expect(find.text('TRANSFERENCIA'), findsOneWidget);
      final menuWidth = tester.getSize(find.byType(ListView)).width;
      expect(menuWidth, 240);

      await tester.tap(find.text('TRANSFERENCIA'));
      await tester.pumpAndSettle();

      expect(selected, '05');
      expect(tester.takeException(), isNull);
    },
  );
}
