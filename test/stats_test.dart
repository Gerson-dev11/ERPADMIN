import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/modules/admin/AdminPages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final size in const [
    Size(1280, 720),
    Size(1366, 768),
    Size(1920, 1080),
  ]) {
    testWidgets(
      'AdminStatsPage renderiza KPIs, barras, PieChart, desglose y cambio de mes en ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var requests = 0;

        await http.runWithClient(
          () async {
            await tester.pumpWidget(
              const MaterialApp(
                locale: Locale('es'),
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: [Locale('es'), Locale('en')],
                home: Scaffold(body: AdminStatsPage()),
              ),
            );
            await tester.pumpAndSettle();

            expect(requests, 1);
            expect(find.text('Venta neta'), findsOneWidget);
            expect(find.text('Venta bruta'), findsWidgets);
            expect(find.text('Ajustes'), findsOneWidget);
            expect(find.text('Ticket promedio'), findsOneWidget);

            expect(find.text(r'$85.00'), findsWidgets); // 100 - 15
            expect(find.text(r'$100.00'), findsWidgets); // 60 + 40
            expect(find.text(r'-$15.00'), findsWidgets); // ajuste
            expect(find.byType(PieChart), findsOneWidget);
            expect(find.text('Desglose tributario'), findsOneWidget);

            // Cambiar al mes anterior
            await tester.tap(find.byTooltip('Mes anterior'));
            await tester.pumpAndSettle();
            expect(requests, 2);
            expect(find.text(r'$0.00'), findsWidgets);
            expect(tester.takeException(), isNull);
          },
          () => MockClient((request) async {
            requests++;
            if (requests == 1) {
              return http.Response(
                jsonEncode({
                  'ok': true,
                  'data': [
                    {'tipo': '01', 'documentos': 3, 'importe': 60.0},
                    {'tipo': '03', 'documentos': 1, 'importe': 40.0},
                    {'tipo': '05', 'documentos': 1, 'importe': 15.0},
                    {'tipo': '18', 'documentos': 0, 'importe': 0.0},
                  ],
                }),
                200,
              );
            }
            return http.Response(jsonEncode({'ok': true, 'data': []}), 200);
          }),
        );
      },
    );
  }
}
