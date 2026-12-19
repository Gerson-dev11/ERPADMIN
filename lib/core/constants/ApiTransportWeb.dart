import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

Future<http.StreamedResponse> sendApiRequest(http.BaseRequest request) async {
  final client = BrowserClient()..withCredentials = true;
  try {
    final response = await client.send(request);
    final bytes = await response.stream.toBytes();
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      headers: response.headers,
      request: request,
      reasonPhrase: response.reasonPhrase,
    );
  } finally {
    client.close();
  }
}
