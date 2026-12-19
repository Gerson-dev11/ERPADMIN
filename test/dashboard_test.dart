import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/modules/dashboard/Dasboard.dart';
import 'package:frenzos/modules/dashboard/DashboardViewModel.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const payload = {
  'ok': true,
  'data': {
    'kpis': {
      'hoy': -10,
      'mes': '523.00',
      'anio': 4023.53,
      'facturasHoy': 2,
      'creditosHoy': 1,
      'documentosHoy': 3,
      'ticketPromedioHoy': 24.50,
      'contingencia': 1,
      'stockCriticoCount': 1,
    },
    'graficaSemanal': [
      {'fecha': '2026-01-01', 'total': 20},
      {'fecha': '2026-01-02', 'total': -10},
    ],
    'ventasRecientes': [
      {
        'tipo': '03',
        'numero_control': 'DTE-03-M001P001-000000000001234',
        'estado': 'CONTINGENCIA',
        'total': '15.00',
        'fecha': '2026-01-01',
        'hora': '16:00:00',
      },
    ],
    'productosMasVendidos': [
      {'sku': 'C-01', 'nombre': 'Cuaderno', 'unidades': 24},
    ],
    'alertasStock': [
      {'sku': 'C-02', 'nombre': 'Lápiz', 'stock': 3},
    ],
  },
};

void main() {
  for (final width in [1200.0, 335.0]) {
    testWidgets('Dashboard completo con ancho $width', (tester) async {
      var requests = 0;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            ChangeNotifierProvider(
              create: (_) => DashboardViewModel(),
              child: const MaterialApp(home: Scaffold(body: DashboardModule())),
            ),
          );
          await tester.pumpAndSettle();
          expect(requests, 1);
          expect(find.text(r'-$10.00'), findsOneWidget);
          expect(find.text(r'$4,023.53'), findsOneWidget);
          final chart = tester.widget<LineChart>(find.byType(LineChart));
          expect(chart.data.minY, lessThan(-10));
          await tester.tap(find.text('Barras'));
          await tester.pumpAndSettle();
          final bars = tester.widget<BarChart>(find.byType(BarChart));
          expect(bars.data.barGroups.last.barRods.single.toY, -10);
          await tester.tap(find.text('Línea'));
          await tester.pumpAndSettle();
          expect(find.byType(LineChart), findsOneWidget);

          final mainScrollable = find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first;
          expect(find.text('24 u.'), findsOneWidget);
          final scrollable = find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first;
          final pos = tester.state<ScrollableState>(scrollable).position;
          pos.jumpTo(pos.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(
            find.textContaining('DTE-03-M001P001-000000000001234'),
            findsOneWidget,
          );
          expect(find.text('Lápiz'), findsOneWidget);
          expect(tester.takeException(), isNull);
          tester.state<ScrollableState>(scrollable).position.jumpTo(0);
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Actualizar dashboard'));
          await tester.pumpAndSettle();
          expect(requests, 2);
          expect(find.text('Error al actualizar'), findsOneWidget);
          expect(find.text(r'-$10.00'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          requests++;
          expect(request.url.path, '/api/historial/dashboard');
          expect(
            request.url.queryParameters['inicioMes'],
            matches(r'^\d{4}-\d{2}-01$'),
          );
          return http.Response(
            jsonEncode(payload),
            requests == 1 ? 200 : 503,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
    });
  }

  test(
    'Contrato anterior conserva los datos disponibles sin estimar conteos',
    () async {
      final vm = DashboardViewModel();
      addTearDown(vm.dispose);
      await http.runWithClient(
        vm.cargarDashboard,
        () => MockClient((_) async {
          return http.Response(
            jsonEncode({
              'ok': true,
              'data': {
                'kpis': {'hoy': 75, 'mes': 300, 'anio': 1200},
                'graficaSemanal': [
                  {'fecha': '2026-01-03', 'total': '75.00'},
                ],
              },
            }),
            200,
          );
        }),
      );
      expect(vm.hasData, isTrue);
      expect(vm.documentosHoy, isNull);
      expect(vm.ticketPromedioHoy, isNull);
      expect(vm.productosMasVendidos, isNull);
      expect(vm.topProductosAnio, isNull);
      expect(vm.ventasRecientes, isNull);
      expect(vm.puntosGrafico.single.y, 75);
      expect(vm.chartPointsFor(DashboardPeriod.daily), isEmpty);
      expect(vm.chartPointsFor(DashboardPeriod.annual), isEmpty);
    },
  );

  testWidgets(
    'Contrato actualizado, selector de períodos, ranking y movimiento reducido',
    (tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var requests = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: ChangeNotifierProvider(
                create: (_) => DashboardViewModel(),
                child: const MaterialApp(home: Scaffold(body: DashboardModule())),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(requests, 1);

          expect(find.text('Ventas de hoy'), findsOneWidget);
          expect(find.text('Ventas del mes'), findsOneWidget);
          expect(find.text('Ventas del año'), findsOneWidget);
          expect(find.text('Stock crítico'), findsOneWidget);

          expect(find.textContaining('Mensual —'), findsOneWidget);
          expect(find.text('PRODUCTO MENSUAL'), findsOneWidget);

          await tester.tap(find.text('Por día'));
          await tester.pumpAndSettle();
          expect(requests, 1);
          expect(find.textContaining('Histórico diario'), findsOneWidget);
          expect(find.textContaining('Mensual —'), findsOneWidget);

          await tester.tap(find.text('Anual'));
          await tester.pumpAndSettle();
          expect(requests, 1);
          expect(find.textContaining('Acumulado mensual 2026'), findsOneWidget);
          expect(find.text('Anual — 2026'), findsOneWidget);
          expect(
            find.textContaining('CUADERNO ESPIRAL #1 GRANDE'),
            findsOneWidget,
          );

          await tester.tap(find.text('Barras'));
          await tester.pumpAndSettle();
          expect(find.byType(BarChart), findsOneWidget);
          expect(requests, 1);

          await tester.tap(find.text('Línea'));
          await tester.pumpAndSettle();
          expect(find.byType(LineChart), findsOneWidget);
          expect(requests, 1);

          await tester.tap(find.text('Ver importes por mes'));
          await tester.pumpAndSettle();
          expect(find.text('Enero de 2026'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          requests++;
          return http.Response(
            jsonEncode({
              'ok': true,
              'data': {
                'kpis': {
                  'hoy': 0,
                  'mes': '0.00',
                  'anio': 34.2,
                  'facturasHoy': 0,
                  'ticketPromedioHoy': 0,
                  'contingencia': 1,
                  'stockCriticoCount': 4,
                },
                'alertasStock': [
                  {'nombre': 'BORRADOR', 'sku': 'SKU-1', 'stock': 0},
                  {'nombre': 'REGLA', 'sku': 'SKU-2', 'stock': -2},
                ],
                'graficaSemanal': [
                  {'fecha': '2026-11-27', 'total': '0'},
                  {'fecha': '2026-11-28', 'total': 0},
                ],
                'ventasPorDia': [
                  {'fecha': '2026-10-22', 'total': '25.20', 'facturas': 5},
                  {'fecha': '2026-10-23', 'total': '-1.50', 'facturas': 0},
                ],
                'ventasPorMes': [
                  {'mes': 10, 'total': '23.70', 'facturas': 5},
                  {'mes': 11, 'total': '10.50', 'facturas': 4},
                ],
                'topProductos': [
                  {
                    'descripcion': 'PRODUCTO MENSUAL',
                    'cantidad': '2',
                    'total': '5.00',
                  },
                ],
                'topProductosAnio': [
                  {
                    'descripcion':
                        'CUADERNO ESPIRAL #1 GRANDE CON DESCRIPCION EXTENSA PARA VALIDAR ELIPSIS',
                    'cantidad': 8,
                    'total': '12.00',
                  },
                ],
                'ultimasVentas': [
                  {
                    'tipo_dte': '01',
                    'numero_control': 'DTE-01-0001',
                    'receptor': 'Cliente',
                    'total_pagar': '7.50',
                    'estado': 'APROBADO',
                    'fecha': '2026-11-29T10:00:00Z',
                  },
                ],
              },
            }),
            200,
          );
        }),
      );
    },
  );
}
