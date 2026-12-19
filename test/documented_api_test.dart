import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'la versión se conserva por consulta y se limpia al cambiar de sesión',
    () async {
      final client = SessionApiClient()..authenticated = true;
      final uri = Uri.parse(
        ApiConstants.clientes,
      ).replace(queryParameters: {'search': 'DUI', 'page': '2'});
      final versions = <String?>[];
      var changed = true;
      await http.runWithClient(
        () async {
          final first = await client.get(uri);
          expect(jsonDecode(first.body), [
            {'nombre': 'Café'},
          ]);
          changed = false;
          expect((await client.get(uri)).body, first.body);
          changed = true;
          await client.get(
            uri.replace(queryParameters: {'search': 'DUI', 'page': '1'}),
          );
          client.authenticated = false;
          client.authenticated = true;
          await client.get(uri);
          expect(versions, ['', 'abc', '', '']);
        },
        () => MockClient((request) async {
          versions.add(request.url.queryParameters['version']);
          return http.Response(
            jsonEncode({
              'version': 'abc',
              'cambio': changed,
              'data': changed
                  ? [
                      {'nombre': 'Café'},
                    ]
                  : [],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
    },
  );

  test('el catálogo reutiliza la caché hasta que se modifica', () async {
    final client = SessionApiClient()..authenticated = true;
    final url = Uri.parse(ApiConstants.productos);
    var reads = 0;
    var stock = 3;
    await http.runWithClient(
      () async {
        final first = await Future.wait([
          client.watchGet(url).single,
          client.watchGet(url).single,
        ]);
        expect(first.map((response) => jsonDecode(response.body)), [
          {'stock': 3},
          {'stock': 3},
        ]);
        expect(reads, 1);
        expect(jsonDecode((await client.watchGet(url).single).body), {
          'stock': 3,
        });
        expect(reads, 1);

        expect(await client.watchGet(url, force: true).length, 1);
        expect(reads, 2);

        await client.patch(Uri.parse('$url/SKU/stock'));
        expect(jsonDecode((await client.watchGet(url).single).body), {
          'stock': 2,
        });
        expect(reads, 3);
      },
      () => MockClient((request) async {
        if (request.method == 'PATCH') {
          stock--;
          return http.Response('', 204);
        }
        reads++;
        final version = 'stock-$stock';
        final changed = request.url.queryParameters['version'] != version;
        expect(request.url.queryParameters['soloCambios'], '1');
        return http.Response(
          jsonEncode({
            'version': version,
            'cambio': changed,
            if (changed) 'data': {'stock': stock},
          }),
          200,
        );
      }),
    );
  });

  test('DUI y NIT son campos independientes y los códigos conservan ceros', () {
    final client = ClienteModel(
      nombre: 'Persona de prueba',
      tipoCliente: 'CREDITO FISCAL',
      nit: '01010101010101',
      dui: '012345678',
      departamento: '01',
      municipio: '013',
      distrito: '02',
      direccion: 'Residencial de prueba',
    );
    final map = client.toMap();
    expect(map['dui'], '012345678');
    expect(map['nit'], '01010101010101');
    expect(map['municipio'], '013');
    expect(ClienteModel.fromMap(map).dui, '012345678');
  });
}
