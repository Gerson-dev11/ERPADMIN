import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/megaadmin/MegaadminUsersPage.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

http.Response _json(int status, Map<String, dynamic> body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _megaLogin(String usuario, String token) => {
  'ok': true,
  'data': {
    'token': token,
    'expiraEn': DateTime.now().add(const Duration(hours: 8)).toIso8601String(),
    'usuario': {
      'id': 46,
      'nombre': usuario,
      'rol': 'megaadmin',
      'activo': true,
      'permisos': ['*'],
    },
    'empresas': [
      {'id': 1, 'nombre': 'FRENZOS'},
      {'id': 20, 'nombre': 'LIBRERIA PRUEBA DOS'},
    ],
  },
};

class _FakeMegaAdminAuth extends AuthController {
  int? selected = 1;

  @override
  BusinessUser? get user => const BusinessUser(
    id: 46,
    name: 'MEGAADMIN',
    role: AccountRole.megaadmin,
    active: true,
    permisos: {'*'},
  );

  @override
  bool get isMegaadmin => true;

  @override
  List<Map<String, dynamic>> get megaadminEmpresas => const [
    {'id': 1, 'nombre': 'FRENZOS'},
    {'id': 20, 'nombre': 'LIBRERIA PRUEBA DOS'},
  ];

  @override
  int? get megaadminEmpresaId => selected;

  @override
  void selectMegaadminEmpresa(int? empresaId) {
    selected = empresaId;
    notifyListeners();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('sandri/session');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'read') return null;
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('login megaadmin por fallback, selector de empresa y logout', () async {
    final calls = <String>[];
    final auth = AuthController();
    addTearDown(auth.dispose);
    for (var i = 0; i < 20 && auth.restoring; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(auth.restoring, isFalse);

    await http.runWithClient(
      () async {
        await auth.signIn('MEGAADMIN', 'MegaAdmin#663b3ecf');
        expect(auth.message, isNull);
        expect(auth.isMegaadmin, isTrue);
        expect(auth.user?.isMegaAdmin, isTrue);
        expect(auth.megaadminEmpresas.map((e) => e['id']), [1, 20]);

        auth.selectMegaadminEmpresa(20);
        expect(auth.megaadminEmpresaId, 20);
        expect(
          auth.megaadminEmpresaSeleccionada?['nombre'],
          'LIBRERIA PRUEBA DOS',
        );

        auth.selectMegaadminEmpresa(999);
        expect(auth.megaadminEmpresaId, 20);

        auth.selectMegaadminEmpresa(null);
        expect(auth.megaadminEmpresaId, isNull);

        await auth.signOut();
        expect(auth.user, isNull);
        expect(auth.isMegaadmin, isFalse);
        expect(
          calls,
          containsAllInOrder([
            'POST /api/auth/login',
            'POST /api/megaadmin/auth/login',
            'POST /api/megaadmin/auth/logout',
          ]),
        );
      },
      () => MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'POST' &&
            request.url.path.endsWith('/auth/login')) {
          if (request.url.path.endsWith('/megaadmin/auth/login')) {
            return _json(200, _megaLogin('MEGAADMIN', 'mega-token'));
          }
          return _json(401, {
            'ok': false,
            'message': 'Credenciales inválidas.',
          });
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/megaadmin/auth/logout')) {
          return _json(200, {'ok': true});
        }
        return _json(200, {'ok': true});
      }),
    );
  });

  testWidgets('MegaadminUsersPage lista, filtra y crea usuario por empresa', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final requests = <Uri>[];
    String? createBody;

    await http.runWithClient(
      () async {
        final auth = _FakeMegaAdminAuth();
        addTearDown(auth.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthController>.value(
            value: auth,
            child: const MaterialApp(
              home: Scaffold(body: MegaadminUsersPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('2 usuarios · Página 1 de 1'), findsOneWidget);
        expect(find.text('ANA ADMIN'), findsOneWidget);
        expect(find.text('LUIS VENDEDOR'), findsOneWidget);
        expect(find.textContaining('FRENZOS'), findsWidgets);

        await tester.tap(find.text('Crear usuario'));
        await tester.pumpAndSettle();
        expect(
          find.text('Agrega una cuenta dentro de la empresa seleccionada'),
          findsOneWidget,
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Usuario'),
          'NUEVO',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Contraseña'),
          'ClaveSegura123',
        );
        await tester.tap(find.text('Crear cuenta'));
        await tester.pumpAndSettle();

        expect(createBody, isNotNull);
        final decoded = jsonDecode(createBody!) as Map<String, dynamic>;
        expect(decoded['nombre'], 'NUEVO');
        expect(decoded['rol'], 'vendedor');
        expect(decoded['clave'], 'ClaveSegura123');
        expect(
          requests.any(
            (u) =>
                u.path.endsWith('/megaadmin/empresas/1/usuarios') &&
                u.hasQuery == false,
          ),
          isTrue,
        );
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
      },
      () => MockClient((request) async {
        requests.add(request.url);
        if (request.method == 'POST' &&
            request.url.path.endsWith('/megaadmin/empresas/1/usuarios')) {
          createBody = request.body;
          return _json(200, {
            'ok': true,
            'data': {
              'usuario': {'id': 99, 'nombre': 'NUEVO'},
            },
          });
        }
        if (request.method == 'GET' &&
            request.url.path.endsWith('/megaadmin/usuarios')) {
          return _json(200, {
            'ok': true,
            'data': [
              {
                'id': 7,
                'empresa_id': 1,
                'empresa_nombre': 'FRENZOS',
                'nombre': 'ANA ADMIN',
                'rol': 'administrador',
                'activo': true,
                'protegido': true,
                'permisos': ['*'],
              },
              {
                'id': 8,
                'empresa_id': 1,
                'empresa_nombre': 'FRENZOS',
                'nombre': 'LUIS VENDEDOR',
                'rol': 'vendedor',
                'activo': true,
                'protegido': false,
                'permisos': ['ventas.crear', 'clientes.leer'],
              },
            ],
            'pagination': {'page': 1, 'limit': 25, 'total': 2, 'totalPages': 1},
            'filtro': {'empresaId': 1},
          });
        }
        return _json(200, {'ok': true});
      }),
    );
  });

  test('megaadminGetList conserva paginación hermana de data', () async {
    await http.runWithClient(
      () async {
        final result = await megaadminGetList('ventas', {'page': 2});
        expect(result.rows, hasLength(1));
        expect(result.rows.single['numero_control'], 'DTE-01');
        expect(result.total, 3);
        expect(result.page, 2);
        expect(result.limit, 1);
        expect(result.totalPages, 3);
      },
      () => MockClient((request) async {
        expect(request.url.queryParameters['page'], '2');
        return _json(200, {
          'ok': true,
          'data': [
            {'numero_control': 'DTE-01'},
          ],
          'pagination': {'page': 2, 'limit': 1, 'total': 3, 'totalPages': 3},
          'filtro': {},
        });
      }),
    );
  });
}
