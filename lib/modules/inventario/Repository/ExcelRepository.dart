import 'package:frenzos/core/constants/ApiClient.dart';
import 'dart:async';
import 'dart:io';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ExcelImportSimpleService {
  final String _baseUrl = ApiConstants.baseUrl;

  // Método para enviar archivo al backend - TOTALMENTE CORREGIDO
  Future<Map<String, dynamic>> enviarExcelAlBackend({
    required File archivo,
    required double descuento,
  }) async {
    try {
      // 1. Obtener el nombre del archivo correctamente (funciona en Windows y Linux)
      // Usamos un RegExp que detecta tanto / como \
      String fileName = archivo.path.split(RegExp(r'[/\\]')).last;

      print('📤 Enviando archivo al endpoint: $_baseUrl/excel');
      print('📄 Nombre detectado: $fileName');
      print('🎯 Descuento: $descuento%');

      // 2. Leer archivo como bytes
      List<int> fileBytes = await archivo.readAsBytes();

      // 3. Crear la solicitud multipart
      var request = http.MultipartRequest('POST', Uri.parse('$_baseUrl/excel'));

      // 4. Agregar archivo con los parámetros que Multer espera en Node.js
      request.files.add(
        http.MultipartFile.fromBytes(
          'archivo', // Esta key DEBE coincidir con upload.single('archivo')
          fileBytes,
          filename: fileName,
          contentType: http.MediaType(
            'application',
            'vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ),
        ),
      );

      // 5. Agregar campos de texto (añadir siempre como Strings)
      request.fields['descuento'] = descuento.toString();

      // 6. Headers fundamentales
      request.headers.addAll({
        'Accept': 'application/json',
        // 'Content-Type' no es necesario ponerlo aquí, http.MultipartRequest lo pone solo
      });

      // 7. Enviar y esperar respuesta con un timeout extendido (5 minutos)
      var streamedResponse = await apiClient.send(request).timeout(
        const Duration(minutes: 5),
      );

      // Convertir streamedResponse a un response normal para leer el body fácilmente
      var response = await http.Response.fromStream(streamedResponse);

      print('📥 Respuesta status: ${response.statusCode}');

      // Validar si el body está vacío o no es JSON
      dynamic decodedResponse;
      try {
        decodedResponse = jsonDecode(response.body);
      } catch (e) {
        decodedResponse = {
          'error': 'Respuesta no válida del servidor: ${response.body}',
        };
      }

      print('📦 Respuesta body: $decodedResponse');

      // 8. Procesar resultado según el status code
      // ... resto del código igual arriba ...

      // 8. Procesar resultado según el status code
     // ... (Dentro de enviarExcelAlBackend, después de http.Response.fromStream)

      print('📦 Respuesta body: $decodedResponse');

      if (response.statusCode == 200 || response.statusCode == 201) {
        // RETORNO DIRECTO: Pasamos el mapa tal cual viene del servidor
        return {
          'success': true,
          'statusCode': response.statusCode,
          'data': decodedResponse, // Esto contiene message, total_importados y errores_sku
        };
      } else {
        // Manejo de errores 400, 404, 409, 500
        return {
          'success': false,
          'statusCode': response.statusCode,
          'message':
              decodedResponse['error'] ??
              decodedResponse['message'] ??
              'Error en el servidor',
          'data': {},
        };
      }
    } on http.ClientException catch (e) {
      print('❌ Error de cliente HTTP: $e');
      return {
        'success': false,
        'message': 'Error de conexión: Verifica tu internet.',
        'data': {},
      };
    } on SocketException catch (e) {
      print('❌ Error de red (Socket): $e');
      return {
        'success': false,
        'message':
            'No se pudo conectar con el servidor. Verifica si está activo.',
        'data': {},
      };
    } on TimeoutException catch (e) {
      print('❌ Tiempo de espera agotado');
      return {
        'success': false,
        'message':
            'El servidor tardó demasiado en responder. El archivo podría ser muy pesado.',
        'data': {},
      };
    } catch (e) {
      print('❌ Error crítico: $e');
      return {
        'success': false,
        'message': 'Ocurrió un error inesperado: $e',
        'data': {},
      };
    }
  }

  // Método alternativo si el backend cambia y necesita otro formato
  Future<Map<String, dynamic>> enviarExcelAlternativo({
    required File archivo,
    required double descuento,
  }) async {
    try {
      // Leer archivo como bytes
      List<int> fileBytes = await archivo.readAsBytes();

      // Convertir a base64 si el backend lo requiere
      String base64File = base64Encode(fileBytes);

      // Crear el cuerpo JSON
      Map<String, dynamic> body = {
        'filename': archivo.path.split('/').last,
        'file': base64File,
        'descuento': descuento,
      };

      // Enviar como JSON
      var response = await apiClient
          .post(
            Uri.parse('$_baseUrl/excel'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
                  },
            body: jsonEncode(body),
          )
          .timeout(const Duration(minutes: 5));

      print('📥 Respuesta status: ${response.statusCode}');
      print('📦 Respuesta body: ${response.body}');

      final decodedResponse = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'statusCode': response.statusCode,
          'message': decodedResponse['message'] ?? 'Importación completada',
          'data': decodedResponse['data'] ?? decodedResponse,
        };
      } else {
        return {
          'success': false,
          'statusCode': response.statusCode,
          'message': decodedResponse['error'] ?? 'Error en la importación',
          'data': {},
        };
      }
    } catch (e) {
      print('❌ Error: $e');
      return {
        'success': false,
        'message': 'Error: ${e.toString()}',
        'data': {},
      };
    }
  }
}
