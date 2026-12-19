class DteDireccion {
  String departamento; // Código de Hacienda (ej. "11")
  String municipio;    // Código de Hacienda (ej. "01")
  String? distrito;    // Código de Hacienda DTE v2 (ej. "04")
  String complemento;

  DteDireccion({
    required this.departamento,
    required this.municipio,
    this.distrito,
    required this.complemento,
  });

  Map<String, dynamic> toJson() => {
    "departamento": departamento,
    "municipio": municipio,
    if (distrito != null && distrito!.isNotEmpty) "distrito": distrito,
    "complemento": complemento,
  };
}

class DtePago {
  String codigo; // "01" para Efectivo
  double montoPago;
  String referencia;

  DtePago({required this.codigo, required this.montoPago, required this.referencia});

  Map<String, dynamic> toJson() => {
    "codigo": codigo,
    "montoPago": montoPago,
    "referencia": referencia,
    "plazo": null,
    "periodo": null,
  };
}

class DteApendice {
  String campo;
  String etiqueta;
  String valor;

  DteApendice({required this.campo, required this.etiqueta, required this.valor});

  Map<String, dynamic> toJson() => {"campo": campo, "etiqueta": etiqueta, "valor": valor};
}