class DteCuerpoItem {
  int numItem;
  int tipoItem; // 1 Bienes, 2 Servicios
  double cantidad;
  String codigo;
  String descripcion;
  double precioUni; // Precio ya con descuento aplicado si existe
  double montoDescu;
  double ventaGravada;
  double ivaItem;

  DteCuerpoItem({
    required this.numItem,
    required this.tipoItem,
    required this.cantidad,
    required this.codigo,
    required this.descripcion,
    required this.precioUni,
    this.montoDescu = 0.0,
    required this.ventaGravada,
    required this.ivaItem,
  });

  Map<String, dynamic> toJson() => {
    "numItem": numItem,
    "tipoItem": tipoItem,
    "numeroDocumento": null,
    "cantidad": cantidad,
    "codigo": codigo,
    "codTributo": null,
    "uniMedida": 1,
    "descripcion": descripcion,
    "precioUni": precioUni,
    "montoDescu": montoDescu,
    "ventaNoSuj": 0.0,
    "ventaExenta": 0.0,
    "ventaGravada": ventaGravada,
    "tributos": null,
    "psv": 0.0,
    "noGravado": 0.0,
    "ivaItem": ivaItem,
  };
}
