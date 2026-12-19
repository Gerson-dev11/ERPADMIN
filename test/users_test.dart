import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/modules/admin/AdminPages.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class _FakeAuthController extends AuthController {
  @override
  BusinessUser? get user => const BusinessUser(
    id: 1,
    name: 'ADMIN',
    role: AccountRole.administrador,
    active: true,
  );
}

void main() {
  for (final size in const [
    Size(1280, 720),
    Size(1366, 768),
    Size(1920, 1080),
  ]) {
    testWidgets(
      'AdminUsersPage renderiza resumen, filtros, protección de sesión y modales sin overflow en ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final usersPayload = [
          {'id': 1, 'nombre': 'ADMIN', 'rol': 'administrador', 'activo': true},
          {'id': 2, 'nombre': 'GERENTE', 'rol': 'gerente', 'activo': true},
          {'id': 3, 'nombre': 'VENDEDOR', 'rol': 'vendedor', 'activo': true},
          {'id': 4, 'nombre': 'INACTIVO', 'rol': 'vendedor', 'activo': false},
        ];

        await http.runWithClient(
          () async {
            final auth = _FakeAuthController();
            addTearDown(auth.dispose);
            await tester.pumpWidget(
              ChangeNotifierProvider<AuthController>.value(
                value: auth,
                child: const MaterialApp(
                  home: Scaffold(body: AdminUsersPage()),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('4'), findsOneWidget);
            expect(find.text('Usuarios'), findsOneWidget);
            expect(find.text('3'), findsOneWidget);
            expect(find.text('Activos'), findsWidgets);
            expect(find.text('1'), findsOneWidget);
            expect(find.text('Inactivos'), findsWidgets);

            expect(find.text('Sesión actual'), findsOneWidget);
            expect(find.text('Mostrando 4 de 4 usuarios'), findsOneWidget);

            // Filtrar por Inactivos
            await tester.tap(find.text('Inactivos').last);
            await tester.pumpAndSettle();
            expect(find.text('Mostrando 1 de 4 usuarios'), findsOneWidget);
            expect(find.text('INACTIVO'), findsOneWidget);

            // Volver a Todos
            await tester.tap(find.text('Todos'));
            await tester.pumpAndSettle();
            expect(find.text('Mostrando 4 de 4 usuarios'), findsOneWidget);

            // Abrir modal Nueva cuenta de acceso
            await tester.tap(find.text('Crear usuario'));
            await tester.pumpAndSettle();

            expect(find.text('Nueva cuenta de acceso'), findsOneWidget);
            expect(find.text('0 / 12 caracteres mínimos'), findsOneWidget);

            await tester.enterText(
              find.widgetWithText(TextFormField, 'Ej. CARLOS MENDOZA'),
              'NUEVO',
            );
            await tester.enterText(
              find.widgetWithText(TextFormField, 'Mínimo 12 caracteres'),
              'ClaveSegura1234',
            );
            await tester.pumpAndSettle();
            expect(find.text('15 / 12 caracteres mínimos'), findsOneWidget);

            await tester.tap(find.text('Cancelar'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await tester.pump(const Duration(seconds: 4));
          },
          () => MockClient((request) async {
            if (request.method == 'POST') {
              return http.Response(
                jsonEncode({
                  'ok': true,
                  'data': {
                    'usuario': {
                      'id': 1,
                      'nombre': 'ADMIN',
                      'rol': 'administrador',
                      'activo': true,
                    },
                    'token': 'test-token',
                    'expiraEn': DateTime.now()
                        .add(const Duration(hours: 8))
                        .toIso8601String(),
                  },
                }),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }
            if (request.method == 'GET' &&
                request.url.path.endsWith('/admin/users')) {
              return http.Response(
                jsonEncode({'ok': true, 'data': usersPayload}),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              );
            }
            return http.Response(jsonEncode({'ok': true}), 200);
          }),
        );
      },
    );
  }
}
