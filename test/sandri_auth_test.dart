import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/core/theme/AppEntrance.dart';
import 'package:frenzos/main.dart';
import 'package:frenzos/modules/punto_de_venta/Views/VentasView.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

http.Response _response(int status, [Map<String, Object?> data = const {}]) =>
    http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

const _admin = {
  'id': 1,
  'nombre': 'Ana',
  'rol': 'administrador',
  'activo': true,
};
const _vendor = {'id': 2, 'nombre': 'Luis', 'rol': 'vendedor', 'activo': true};

http.Response _login(Map<String, Object> user, String token) => _response(200, {
  'ok': true,
  'data': {
    'usuario': user,
    'token': token,
    'expiraEn': DateTime.now().add(const Duration(hours: 8)).toIso8601String(),
  },
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('sandri/session');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => null);
  });

  testWidgets('La entrada se reproduce una vez y vuelve al abrir la app', (
    tester,
  ) async {
    Widget app() => ChangeNotifierProvider(
      create: (_) => AuthController(),
      child: const MyApp(),
    );

    double opacity() => tester
        .widget<FadeTransition>(
          find
              .descendant(
                of: find.byType(AppEntrance),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    Future<void> waitForScreen(Finder screen) async {
      for (var frame = 0; frame < 10 && screen.evaluate().isEmpty; frame++) {
        await tester.pump();
      }
      expect(screen, findsOneWidget);
    }

    await http.runWithClient(
      () async {
        await tester.pumpWidget(app());
        await waitForScreen(find.text('Iniciar sesión'));
        expect(opacity(), lessThan(1));
        await tester.pumpAndSettle();
        expect(opacity(), 1);

        await tester.enterText(find.byType(TextFormField), 'clave-vendedor');
        await tester.tap(find.text('Ingresar'));
        await waitForScreen(find.byType(VentasScreen));
        expect(opacity(), 1);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(app());
        await waitForScreen(find.text('Iniciar sesión'));
        expect(opacity(), lessThan(1));
        await tester.pumpAndSettle();
        expect(opacity(), 1);
      },
      () => MockClient(
        (request) async => request.url.path.endsWith('/auth/login')
            ? _login(_vendor, 'entrada-token')
            : _response(200, {'productos': []}),
      ),
    );
  });

  testWidgets(
    'Material 3 identifica el rol, permite administración y cierra sesión',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1300, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final requests = <http.Request>[];
      var vendorActive = true;

      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            ChangeNotifierProvider(
              create: (_) => AuthController(),
              child: const MyApp(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Frenzos'), findsOneWidget);
          expect(find.byType(TextFormField), findsOneWidget);
          await tester.tap(find.byTooltip('Mostrar contraseña'));
          await tester.pumpAndSettle();
          expect(
            tester.widget<EditableText>(find.byType(EditableText)).obscureText,
            isFalse,
          );
          await tester.enterText(
            find.byType(TextFormField),
            'clave-admin-pruebas',
          );
          await tester.tap(find.text('Ingresar'));
          await tester.pumpAndSettle();
          expect(find.text('Administrador'), findsWidgets);
          expect(find.text('Hola, Ana'), findsOneWidget);

          await tester.tap(find.text('Usuarios'));
          await tester.pumpAndSettle();
          expect(find.text('Luis'), findsOneWidget);
          await tester.tap(find.text('Crear usuario'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byType(TextFormField).first,
            'Otra cuenta',
          );
          await tester.enterText(
            find.byType(TextFormField).last,
            'clave-distinta-pruebas',
          );
          await tester.tap(find.text('Vendedor').last);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Administrador').last);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Crear cuenta'));
          await tester.pumpAndSettle();
          expect(
            requests.any(
              (request) =>
                  request.method == 'POST' &&
                  request.url.path.endsWith('/admin/users') &&
                  jsonDecode(request.body)['rol'] == 'administrador',
            ),
            isTrue,
          );

          await tester.tap(find.byTooltip('Gestionar cuenta de Luis'));
          await tester.pumpAndSettle();
          expect(find.text('Desactivar cuenta'), findsOneWidget);
          await tester.tap(find.text('Desactivar'));
          await tester.pumpAndSettle();
          expect(find.text('Inactivo'), findsOneWidget);

          await tester.tap(find.text('Estadísticas'));
          await tester.pumpAndSettle();
          expect(find.text('Venta neta del mes'), findsOneWidget);
          expect(find.text(r'$7.00'), findsOneWidget);
          await tester.tap(find.text('Ana').last);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Cerrar sesión'));
          await tester.pumpAndSettle();
          expect(find.text('Iniciar sesión'), findsOneWidget);
          expect(requests.last.url.path, '/api/auth/logout');
          expect(requests.last.headers['Authorization'], 'Bearer admin-token');
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          requests.add(request);
          final path = request.url.path;
          if (path.endsWith('/auth/login')) {
            expect(jsonDecode(request.body), {'clave': 'clave-admin-pruebas'});
            return _login(_admin, 'admin-token');
          }
          expect(request.headers['Authorization'], 'Bearer admin-token');
          if (path.endsWith('/auth/logout'))
            return _response(200, {'ok': true});
          if (path.endsWith('/admin/users')) {
            if (request.method == 'POST')
              return _response(201, {'ok': true, 'data': _admin});
            return _response(200, {
              'ok': true,
              'data': [
                _admin,
                {..._vendor, 'activo': vendorActive},
              ],
            });
          }
          if (path.endsWith('/admin/users/2')) {
            vendorActive = jsonDecode(request.body)['activo'] as bool;
            return _response(200, {
              'ok': true,
              'data': {..._vendor, 'activo': vendorActive},
            });
          }
          if (path.endsWith('/admin/stats')) {
            return _response(200, {
              'ok': true,
              'data': [
                {'tipo': '01', 'importe': '10.00', 'documentos': 1},
                {'tipo': '18', 'importe': '3.00', 'documentos': 1},
              ],
            });
          }
          return _response(200, {
            'ok': true,
            'data': {
              'kpis': {'hoy': 0, 'mes': 0, 'anio': 0},
            },
          });
        }),
      );
    },
  );

  testWidgets(
    'La pantalla estrecha muestra el error de clave sin desbloquear el panel',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            ChangeNotifierProvider(
              create: (_) => AuthController(),
              child: const MyApp(),
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byType(TextFormField),
            'contraseña-incorrecta',
          );
          await tester.tap(find.text('Ingresar'));
          await tester.pumpAndSettle();
          expect(find.text('La contraseña es incorrecta.'), findsOneWidget);
          expect(find.byTooltip('Cerrar sesión'), findsNothing);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          expect(request.headers['Authorization'], isNull);
          return _response(401, {
            'ok': false,
            'error': 'La contraseña es incorrecta.',
          });
        }),
      );
    },
  );

  testWidgets('Vendedor llega a caja y una sesión revocada vuelve al login', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1500, 940);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var revoked = false;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => AuthController(),
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField),
          'clave-vendedor-pruebas',
        );
        await tester.tap(find.text('Ingresar'));
        await tester.pumpAndSettle();
        expect(find.text('Luis'), findsOneWidget);
        expect(find.text('Vendedor'), findsOneWidget);
        expect(find.text('Usuarios'), findsNothing);
        expect(find.text('Estadísticas'), findsNothing);
        expect(find.text('Facturación'), findsNothing);
        expect(tester.takeException(), isNull);

        revoked = true;
        await tester.tap(find.text('Clientes'));
        await tester.pumpAndSettle();
        expect(
          find.text('Tu sesión terminó. Ingresa tu contraseña para continuar.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/auth/login'))
          return _login(_vendor, 'vendor-token');
        expect(request.headers['Authorization'], 'Bearer vendor-token');
        if (revoked)
          return _response(401, {'ok': false, 'error': 'Sesión revocada.'});
        if (path.endsWith('/productos'))
          return _response(200, {'productos': [], 'hasMore': false});
        return http.Response('[]', 200);
      }),
    );
  });

  testWidgets('Gerente restaura la sesión y accede solo a consultas', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1300, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'read'
              ? jsonEncode({
                  'server': 'http://localhost:8080/api',
                  'token': 'manager-token',
                })
              : null,
        );
    final paths = <String>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => AuthController(),
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(paths.first, '/api/auth/me');
        expect(find.text('Gerente'), findsWidgets);
        expect(find.text('Hola, Marta'), findsOneWidget);
        expect(find.text('Punto de venta'), findsNothing);
        expect(find.text('Usuarios'), findsNothing);
        expect(find.text('Clientes'), findsNothing);
        expect(find.text('Estadísticas'), findsOneWidget);
        await tester.tap(find.text('Inventario'));
        await tester.pumpAndSettle();
        expect(paths, contains('/api/productos'));
        expect(find.text('Nuevo producto'), findsNothing);
        expect(find.text('Exportar'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((request) async {
        paths.add(request.url.path);
        expect(request.headers['Authorization'], 'Bearer manager-token');
        if (request.url.path.endsWith('/me')) {
          return _response(200, {
            'ok': true,
            'data': {
              'id': 3,
              'nombre': 'Marta',
              'rol': 'gerente',
              'activo': true,
              'expiraEn': DateTime.now()
                  .add(const Duration(hours: 12))
                  .toIso8601String(),
            },
          });
        }
        if (request.url.path.endsWith('/productos')) {
          return _response(200, {
            'productos': [],
            'total': 0,
            'hasMore': false,
          });
        }
        return _response(200, {
          'ok': true,
          'data': {
            'kpis': {'hoy': 0},
          },
        });
      }),
    );
  });
}
