import 'package:http/http.dart' as http;

Future<http.StreamedResponse> sendApiRequest(http.BaseRequest request) =>
    request.send();
