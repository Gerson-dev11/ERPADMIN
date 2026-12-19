import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/modules/clientes/Clientes.dart';
import 'package:frenzos/modules/clientes/Modals/DeleteClientModal.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:frenzos/modules/clientes/ViwModel/ViewModel.dart';
import 'package:frenzos/modules/clientes/widgets/ClientsToolbar.dart';
import 'package:provider/provider.dart';

class _FakeClientesViewModel extends ClientesViewModel {
  _FakeClientesViewModel(this._clientes);

  final List<ClienteModel> _clientes;

  @override
  Stream<List<ClienteModel>> observarClientes({
    int page = 1,
    String search = '',
    bool force = false,
  }) async* {
    final q = search.trim().toLowerCase();
    if (q.isEmpty) {
      yield _clientes;
    } else {
      yield _clientes
          .where((c) => c.nombre.toLowerCase().contains(q))
          .toList();
    }
  }
}

final _sampleClientes = [
  ClienteModel(
    id: 1,
    nombre: 'Ana Martínez',
    dui: '00000001-0',
    nit: '000000010',
    direccion: 'San Miguel',
    tipoCliente: 'NATURAL',
    telefono: '7000-0001',
    email: 'ana@example.com',
  ),
  ClienteModel(
    id: 2,
    nombre: 'Pastelería San Miguel, S.A. de C.V.',
    nombreComercial: 'Pastelería San Miguel',
    nit: '0000-000000-000-0',
    nrc: '000001-0',
    direccion: 'San Miguel',
    tipoCliente: 'JURIDICO',
    telefono: '7000-0002',
    email: 'ventas@example.com',
  ),
  ClienteModel(
    id: 3,
    nombre: 'Cooperativa de Ahorro y Crédito Regional de R.L. de C.V.',
    nombreComercial: 'Cooperativa Regional',
    nit: '0000-000000-001-0',
    nrc: '000002-0',
    direccion: 'San Miguel',
    tipoCliente: 'JURIDICO',
    telefono: '7000-0003',
    email: 'facturacion@example.com',
  ),
  ClienteModel(
    id: 4,
    nombre: 'Distribuidora de Papelería S.A. de C.V.',
    nombreComercial: 'Distribuidora de Papelería',
    nit: '0000-000000-002-0',
    nrc: '000003-0',
    direccion: 'San Salvador',
    tipoCliente: 'JURIDICO',
    telefono: '7000-0004',
    email: 'contacto@example.com',
  ),
];

void main() {
  for (final size in const [
    Size(1280, 720),
    Size(1366, 768),
    Size(1920, 1080),
  ]) {
    testWidgets(
      'ClientesSearchTab y ClienteFormDialog sin overflow en ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final vm = _FakeClientesViewModel(_sampleClientes);

        await tester.pumpWidget(
          ChangeNotifierProvider<ClientesViewModel>.value(
            value: vm,
            child: const MaterialApp(
              home: Scaffold(body: ClientesSearchTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // KPIs globales (4 total, 1 consumidor final, 3 crédito fiscal)
        expect(find.text('Total de clientes'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('Mostrando 4 de 4 clientes'), findsOneWidget);
        expect(
          find.text('Cooperativa de Ahorro y Crédito Regional de R.L. de C.V.'),
          findsOneWidget,
        );

        // Filtrar por Crédito fiscal usando SandriSegmentedControl sin alterar KPIs
        await tester.tap(
          find.descendant(
            of: find.byType(ClientsToolbar),
            matching: find.text('Crédito fiscal'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mostrando 3 de 4 clientes'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('Ana Martínez'), findsNothing);

        // Abrir ClienteFormDialog horizontal y probar ambos tipos
        await tester.tap(find.text('Nuevo cliente'));
        await tester.pumpAndSettle();

        expect(find.text('Identificación'), findsOneWidget);
        expect(find.text('Dirección'), findsOneWidget);
        expect(find.text('Contacto'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Crédito fiscal'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('NRC'), findsWidgets);
        expect(find.text('Actividad económica *'), findsOneWidget);
        expect(find.text('Automático'), findsOneWidget);

        // Abrir SelectorActividadModal únicamente desde Actividad económica *
        await tester.tap(find.text('Buscar actividad económica'));
        await tester.pumpAndSettle();

        expect(find.text('DESCRIPCIÓN DE LA ACTIVIDAD'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, 'Buscar por código o descripción...'),
          '47610',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('47610').last);
        await tester.pumpAndSettle();

        expect(find.text('47610'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('DeleteClientModal muestra resumen del cliente y botones', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DeleteClientModal(cliente: _sampleClientes[1]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Eliminar cliente'), findsNWidgets(2));
    expect(find.text('Pastelería San Miguel, S.A. de C.V.'), findsOneWidget);
    expect(find.text('Fiscal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
