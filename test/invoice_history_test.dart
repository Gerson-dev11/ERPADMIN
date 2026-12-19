import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/modules/historial/presentation/pages/daily_book_view.dart';
import 'package:frenzos/modules/historial/presentation/modals/credit_note_modal.dart';
import 'package:frenzos/modules/historial/presentation/modals/invalidation_modal.dart';
import 'package:frenzos/core/widgets/AnimatedNewItem.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _history({
  String client = 'Cliente de prueba',
  String page = '1',
}) {
  return http.Response(
    jsonEncode({
      'ok': true,
      'data': {
        'facturas': [
          {
            'tipoDte': '01',
            'cliente': client,
            'fecha': '2026-06-09T12:00:00',
            'numero_control': 'DTE-01-M001P001-000000000000001',
            'codigo_generacion': 'UUID-DE-FACTURA',
            'total': 20,
            'estado': 'RETORNADO',
            'detalles_productos': [
              {
                'descripcion': 'Cuaderno',
                'cantidad': 1,
                'precioUni': 20,
                'ventaGravada': 20,
              },
            ],
            'retornos': [
              {
                'codigo_generacion': 'UUID-DE-RETORNO',
                'total_pagar': '20.00',
                'estado': 'PROCESADO',
              },
            ],
          },
        ],
        'notas_credito': [
          {
            'tipoDte': '05',
            'cliente': client,
            'fecha': '2026-06-09T12:00:00',
            'numero_control': 'DTE-05-M001P001-000000000000001',
            'codigo_generacion': 'UUID-DE-NOTA',
            'total': 10.25,
            'estado': 'PROCESADO',
            'revertio_stock': 1,
            'detalles_productos': [],
          },
        ],
      },
      'pagination': {
        'page': page,
        'totalPages': 2,
        'totalsByType': {'01': 21, '03': 0, '05': 1},
      },
    }),
    200,
    headers: {'Content-Type': 'application/json; charset=utf-8'},
  );
}

void main() {
  for (final width in [1100.0, 286.0]) {
    testWidgets('Historial y detalle con ancho $width', (tester) async {
      final requests = <Uri>[];
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(home: Scaffold(body: DailyBookView())),
          );
          await tester.pumpAndSettle();
          expect(requests.single.path, '/api/historial/detalle');
          expect(find.text('Cliente de prueba'), findsOneWidget);
          expect(find.text('Retornado'), findsOneWidget);
          expect(
            find.text('GRAVADO'),
            width > 840 ? findsOneWidget : findsNothing,
          );

          await tester.tap(find.byTooltip('Ver detalles'));
          await tester.pumpAndSettle();
          expect(
            find.text('Factura de consumidor final · DTE-01'),
            findsOneWidget,
          );
          await tester.ensureVisible(find.text('Retornos (1)'));
          await tester.tap(find.text('Retornos (1)'));
          await tester.pumpAndSettle();
          expect(find.text('UUID: UUID-DE-RETORNO'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.byTooltip('Cerrar detalle'));
          await tester.pumpAndSettle();

          await tester.tap(find.byTooltip('Más acciones'));
          await tester.pumpAndSettle();
          expect(find.text('Copiar UUID'), findsOneWidget);
          expect(find.text('Ver retornos para invalidar'), findsOneWidget);
          await tester.tapAt(const Offset(4, 4));
          await tester.pumpAndSettle();

          await tester.tap(find.byTooltip('Página siguiente'));
          await tester.pumpAndSettle();
          expect(requests.last.queryParameters['page'], '2');
          await tester.ensureVisible(find.text('Notas de crédito'));
          await tester.tap(find.text('Notas de crédito'));
          await tester.pumpAndSettle();
          expect(requests.last.queryParameters['page'], '1');
          expect(find.byTooltip('Página siguiente'), findsNothing);

          await tester.tap(find.byTooltip('Ver detalles'));
          await tester.pumpAndSettle();
          expect(find.text(r'$10.25'), findsWidgets);
          expect(find.text('Inventario revertido'), findsOneWidget);
          await tester.tap(find.byTooltip('Cerrar detalle'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Desde'));
          await tester.pumpAndSettle();
          final picker = find.byType(DatePickerDialog);
          expect(
            Localizations.localeOf(tester.element(picker)),
            const Locale('es', 'SV'),
          );
          await tester.tap(find.text('Aplicar'));
          await tester.pumpAndSettle();
          expect(requests.last.queryParameters['desde'], isNotEmpty);
          await tester.tap(find.byTooltip('Quitar filtro de fechas'));
          await tester.pumpAndSettle();
          expect(requests.last.queryParameters['desde'], isNull);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          requests.add(request.url);
          return _history(page: request.url.queryParameters['page'] ?? '1');
        }),
      );
    });
  }

  testWidgets('El detalle de escritorio abre al lado y conserva la lista', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var requests = 0;

    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: DailyBookView())),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Ver detalles'));
        await tester.pumpAndSettle();
        expect(
          find.text('Factura de consumidor final · DTE-01'),
          findsOneWidget,
        );
        expect(find.text('Cuaderno'), findsOneWidget);
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byTooltip('Copiar UUID'), findsOneWidget);
        expect(find.text('Total pagado'), findsOneWidget);
        await tester.tap(find.byTooltip('Cerrar detalle'));
        await tester.pumpAndSettle();
        expect(find.text('Cliente de prueba'), findsOneWidget);
        expect(requests, 1);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((_) async {
        requests++;
        return _history();
      }),
    );
  });

  testWidgets(
    'La invalidación móvil valida en el formulario y conserva el motivo fiscal',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(340, 650);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      (String, String, String, String)? confirmed;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => InvalidationModal(
                    tipoLabel: 'Factura · DTE-01',
                    numeroControl: 'DTE-01-M001P001-000000000000001',
                    clienteNombre: 'Consumidor final',
                    total: 20,
                    uuid: 'Factura-original',
                    onConfirm: (id, reason, name, document) =>
                        confirmed = (id, reason, name, document),
                  ),
                ),
                child: const Text('Abrir invalidación'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir invalidación'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar invalidación'));
      await tester.pumpAndSettle();
      expect(confirmed, isNull);
      expect(
        find.text('Escribe el nombre del responsable.', skipOffstage: false),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Otro motivo'));
      await tester.tap(find.text('Otro motivo'));
      await tester.pumpAndSettle();

      final inputs = find.byType(TextFormField);
      for (final (index, value) in [
        'Error de captura',
        'Ana Pérez',
        '123456789',
      ].indexed) {
        await tester.ensureVisible(inputs.at(index));
        await tester.enterText(inputs.at(index), value);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Confirmar invalidación'));
      await tester.pumpAndSettle();
      expect(confirmed, (
        'Factura-original',
        '(03) ERROR DE CAPTURA',
        'ANA PÉREZ',
        '123456789',
      ));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('El retorno móvil mantiene el importe y el botón en el pie', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(340, 650);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    List<Map<String, dynamic>>? returned;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => CreditNoteModal(
                  docOriginal: {
                    'cliente': 'Consumidor final',
                    'detalles_json': jsonEncode({
                      'cuerpoDocumento': [
                        {
                          'numItem': 1,
                          'codigo': 'P01',
                          'descripcion': 'Cuaderno',
                          'cantidad': 3,
                          'precioUni': 10,
                          'uniMedida': 59,
                        },
                      ],
                    }),
                  },
                  esRetorno18: true,
                  onConfirm: (items, _, _) => returned = items,
                ),
              ),
              child: const Text('Abrir retorno'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir retorno'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '1');
    await tester.pumpAndSettle();
    expect(find.text('Total devolución'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Emitir retorno'));
    await tester.pumpAndSettle();
    expect(returned?.single['cantidad'], 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Al volver al historial aparecen arriba las facturas nuevas', (
    tester,
  ) async {
    final next = Completer<http.Response>();
    var requests = 0;

    Widget screen(bool active) => MaterialApp(
      home: Scaffold(body: DailyBookView(active: active)),
    );

    await http.runWithClient(
      () async {
        await tester.pumpWidget(screen(true));
        await tester.pumpAndSettle();
        expect(find.text('Cliente de prueba'), findsOneWidget);

        await tester.pumpWidget(screen(false));
        await tester.pumpWidget(screen(true));
        await tester.pump();
        expect(requests, 2);
        expect(find.text('Cliente de prueba'), findsOneWidget);

        final body = jsonDecode(_history().body) as Map;
        final invoices = body['data']['facturas'] as List;
        invoices.add({
          ...invoices.first as Map,
          'id': 2,
          'codigo_generacion': 'UUID-NUEVO',
          'numero_control': 'DTE-01-M001P001-000000000000002',
          'cliente': 'Cliente nuevo',
          'fecha': '2026-06-09T13:00:00',
        });
        next.complete(http.Response(jsonEncode(body), 200));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.text('Cliente nuevo')).dy,
          lessThan(tester.getTopLeft(find.text('Cliente de prueba')).dy),
        );
        expect(
          tester
              .widget<AnimatedNewItem>(find.byKey(const ValueKey('UUID-NUEVO')))
              .isNew,
          isTrue,
        );
      },
      () => MockClient((_) async => ++requests == 1 ? _history() : next.future),
    );
  });

  testWidgets('La búsqueda ignora respuestas anteriores y permite reintentar', (
    tester,
  ) async {
    final earlier = Completer<http.Response>();
    final later = Completer<http.Response>();
    final queries = <String?>[];

    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: DailyBookView())),
        );
        await tester.pumpAndSettle();
        final search = find.byType(TextField);

        await tester.enterText(search, 'primera');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.enterText(search, 'segunda');
        await tester.pump(const Duration(milliseconds: 400));
        expect(queries, [null, 'primera', 'segunda']);
        later.complete(_history(client: 'Resultado vigente'));
        await tester.pumpAndSettle();
        earlier.complete(_history(client: 'Resultado anterior'));
        await tester.pumpAndSettle();
        expect(find.text('Resultado vigente'), findsOneWidget);
        expect(find.text('Resultado anterior'), findsNothing);

        await tester.enterText(search, 'error');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.text('No se pudo cargar el historial.'), findsOneWidget);
        await tester.tap(find.text('Reintentar'));
        await tester.pumpAndSettle();
        expect(find.text('Cliente de prueba'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        final query = request.url.queryParameters['search'];
        queries.add(query);
        if (query == 'primera') return earlier.future;
        if (query == 'segunda') return later.future;
        if (query == 'error' &&
            queries.where((value) => value == query).length == 1) {
          return http.Response('', 503);
        }
        return _history();
      }),
    );
  });
}
