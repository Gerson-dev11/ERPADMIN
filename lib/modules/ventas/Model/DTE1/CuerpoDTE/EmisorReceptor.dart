import 'package:frenzos/modules/ventas/Model/DTE1/CuerpoDTE/DireccionPagoApendice.dart';

class DteEmisor {
  String nit;
  String nrc;
  String nombre;
  String codActividad;
  String descActividad;
  String nombreComercial;
  String tipoEstablecimiento; // "01" Casa Matriz
  DteDireccion direccion;
  String telefono;
  String correo;

  DteEmisor({
    required this.nit,
    required this.nrc,
    required this.nombre,
    required this.codActividad,
    required this.descActividad,
    required this.nombreComercial,
    required this.tipoEstablecimiento,
    required this.direccion,
    required this.telefono,
    required this.correo,
  });

  Map<String, dynamic> toJson() => {
    "nit": nit,
    "nrc": nrc,
    "nombre": nombre,
    "codActividad": codActividad,
    "descActividad": descActividad,
    "nombreComercial": nombreComercial,
    "tipoEstablecimiento": tipoEstablecimiento,
    "direccion": direccion.toJson(),
    "telefono": telefono,
    "correo": correo,
    "codEstableMH": "0000",
    "codEstable": "0001",
    "codPuntoVentaMH": "PV01",
    "codPuntoVenta": "CAJA1",
  };
}

class DteReceptor {
  String tipoDocumento; // "36" NIT, "13" DUI
  String numDocumento;
  String nombre;
  String? codActividad;
  String? descActividad;
  DteDireccion direccion;
  String? telefono;
  String? correo;

  DteReceptor({
    required this.tipoDocumento,
    required this.numDocumento,
    required this.nombre,
    required this.direccion,
    this.codActividad,
    this.descActividad,
    this.telefono,
    this.correo,
  });

  Map<String, dynamic> toJson() => {
    "tipoDocumento": tipoDocumento,
    "numDocumento": numDocumento,
    "nrc": null,
    "nombre": nombre,
    "codActividad": codActividad,
    "descActividad": descActividad,
    "direccion": direccion.toJson(),
    "telefono": telefono,
    "correo": correo,
  };
}
