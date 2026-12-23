import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/megaadmin/MegaadminAdminsPage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

http.Response _json(int status, Map<String, dynamic> body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

class _FakeMegaAdminAuth extends AuthController {
  BusinessUser _current = const BusinessUser(
    id: 46,
    name: 'MEGAADMIN',
    role: AccountRole.megaadmin,
    active: true,
    permisos: {'*'},
  );

  @override
  BusinessUser? get user => _current;

  @override
  bool get isMegaadmin => true;

  @override
  void updateCurrentUserName(String nombre) {
    _current = BusinessUser(
      id: _current.id,
      name: nombre.trim(),
      role: _current.role,
      active: _current.active,
      permisos: _current.permisos,
    );
    notifyListeners();
  }
}

void main() {
  testWidgets(
    'MegaadminAdminsPage lista, crea y cambia usuario y contraseña',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Map<String, dynamic>? createdPayload;
      Map<String, dynamic>? patchedPayload;
      String? patchedPath;

      await http.runWithClient(
        () async {
          final auth = _FakeMegaAdminAuth();
          addTearDown(auth.dispose);

          await tester.pumpWidget(
            ChangeNotifierProvider<AuthController>.value(
              value: auth,
              child: const MaterialApp(
                home: Scaffold(body: MegaadminAdminsPage()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('MEGAADMIN'), findsOneWidget);
          expect(find.text('ADMIN.DOS'), findsOneWidget);
          expect(find.text('Sesión actual'), findsOneWidget);
          // Solo el otro megaadmin muestra botón eliminar
          expect(find.byTooltip('Eliminar Mega Admin'), findsOneWidget);

          // Crear nuevo megaadmin
          await tester.tap(find.text('Crear Mega Admin'));
          await tester.pumpAndSettle();
          final createFields = find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(TextFormField),
          );
          await tester.enterText(createFields.at(0), 'ADMIN.TRES');
          await tester.enterText(createFields.at(1), 'ClaveSegura123');
          await tester.enterText(createFields.at(2), 'ClaveSegura123');
          await tester.tap(
            find.descendant(
              of: find.byType(Dialog),
              matching: find.text('Crear Mega Admin'),
            ),
          );
          await tester.pumpAndSettle();

          expect(createdPayload, isNotNull);
          expect(createdPayload!['nombre'], 'ADMIN.TRES');
          expect(createdPayload!['clave'], 'ClaveSegura123');
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();

          // Cambiar usuario y contraseña de la sesión actual
          await tester.tap(
            find.byTooltip('Cambiar usuario y contraseña').first,
          );
          await tester.pumpAndSettle();
          final credFields = find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(TextFormField),
          );
          await tester.enterText(credFields.at(0), 'SUPER.MEGAADMIN');
          await tester.enterText(credFields.at(1), 'NuevaClave987');
          await tester.enterText(credFields.at(2), 'NuevaClave987');
          await tester.tap(find.text('Guardar cambios'));
          await tester.pumpAndSettle();

          expect(patchedPath, endsWith('/megaadmin/admins/46'));
          expect(patchedPayload, isNotNull);
          expect(patchedPayload!['nombre'], 'SUPER.MEGAADMIN');
          expect(patchedPayload!['clave'], 'NuevaClave987');
          expect(auth.user?.name, 'SUPER.MEGAADMIN');
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
        },
        () => MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/megaadmin/admins')) {
            return _json(200, {
              'ok': true,
              'data': [
                {
                  'id': 46,
                  'nombre': 'MEGAADMIN',
                  'rol': 'megaadmin',
                  'activo': true,
                  'creado_en': '2026-12-01T12:00:00.000Z',
                },
                {
                  'id': 47,
                  'nombre': 'ADMIN.DOS',
                  'rol': 'megaadmin',
                  'activo': true,
                  'creado_en': '2026-12-10T12:00:00.000Z',
                },
              ],
              'pagination': {'page': 1, 'limit': 25, 'total': 2, 'totalPages': 1},
            });
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/megaadmin/admins')) {
            createdPayload = jsonDecode(request.body) as Map<String, dynamic>;
            return _json(200, {
              'ok': true,
              'data': {
                'id': 48,
                'nombre': createdPayload!['nombre'],
                'rol': 'megaadmin',
                'activo': true,
                'creado_en': '2026-12-22T18:30:00.000Z',
              },
            });
          }
          if (request.method == 'PATCH' &&
              request.url.path.contains('/megaadmin/admins/')) {
            patchedPath = request.url.path;
            patchedPayload = jsonDecode(request.body) as Map<String, dynamic>;
            return _json(200, {
              'ok': true,
              'data': {
                'id': 46,
                'nombre': patchedPayload!['nombre'] ?? 'MEGAADMIN',
                'rol': 'megaadmin',
                'activo': true,
                'creado_en': '2026-12-01T12:00:00.000Z',
              },
            });
          }
          return _json(200, {'ok': true});
        }),
      );
    },
  );
}
