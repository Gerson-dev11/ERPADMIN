class ApiConstants {
  ApiConstants._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://frenzos-3iksc.ondigitalocean.app/api',
  );

  static const defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static Map<String, String> headersWithExtra(Map<String, String> extra) => {
    ...defaultHeaders,
    ...extra,
  };

  static String get clientes => '$baseUrl/clientes';
  static String get productos => '$baseUrl/productos';
  static String get facturacion => '$baseUrl/facturacion';
  static String get historial => '$baseUrl/historial';
  static String get contingencia => '$baseUrl/contingencia';
  static String get notasCredito => '$baseUrl/notas-credito';
}
