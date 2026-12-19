import 'package:frenzos/modules/ventas/Model/DTE1/CuerpoDTE/CuerpoProductos.dart';
import 'package:frenzos/modules/ventas/Model/DTE1/CuerpoDTE/DireccionPagoApendice.dart';
import 'package:frenzos/modules/ventas/Model/DTE1/CuerpoDTE/EmisorReceptor.dart';

class FacturaDte01 {
  // Eliminamos nitEmisor y password: La seguridad la maneja el Backend.

  final Map<String, String?> identificacion; 
  final DteEmisor emisor;
  final DteReceptor receptor;
  final List<DteCuerpoItem> cuerpo;
  final Map<String, dynamic> resumen;
  final List<DteApendice> apendice;

  FacturaDte01({
    required this.identificacion,
    required this.emisor,
    required this.receptor,
    required this.cuerpo,
    required this.resumen,
    required this.apendice,
  });

  /// Genera el JSON del DTE tal cual lo requiere Hacienda.
  /// Tu Backend recibirá esto y le agregará el NIT/Password para el firmador.
  Map<String, dynamic> toFullJson() {
    return {
      //EN EL BACKEND AGREGAR "dteJson": para poder enviar correctamente los datos ha hacienda
      "identificacion": {
        "version": 1,
        "ambiente": identificacion['ambiente'] ?? "00", 
        "tipoDte": "01",
        "numeroControl": null,      // Backend genera: DTE-01-XXXX...
        "codigoGeneracion": null,    // Backend genera: UUID v4
        "tipoModelo": 1,
        "tipoOperacion": 1,
        "tipoContingencia": null,
        "motivoContin": null,
        "fecEmi": null,             // Backend genera: YYYY-MM-DD
        "horEmi": null,             // Backend genera: HH:MM:SS
        "tipoMoneda": "USD"
      },
      "documentoRelacionado": null,
      "emisor": emisor.toJson(),  //JSON
      "receptor": receptor.toJson(), //JSON
      "otrosDocumentos": null,
      "ventaTercero": null,
      "cuerpoDocumento": cuerpo.map((e) => e.toJson()).toList(), //JSON
      "resumen": _limpiarResumen(resumen),
      "extension": {
        "nombEntrega": null,
        "docuEntrega": null,
        "nombRecibe": receptor.nombre,
        "docuRecibe": receptor.numDocumento,
        "observaciones": "VENTA POS ONLINE",
        "placaVehiculo": null
      },
      "apendice": apendice.isEmpty ? null : apendice.map((e) => e.toJson()).toList()
    };
  }

  /// Estabiliza el resumen con los tipos de datos y decimales que exige Hacienda.
  Map<String, dynamic> _limpiarResumen(Map<String, dynamic> r) {
    return {
      "totalNoSuj": _format(r['totalNoSuj']),
      "totalExenta": _format(r['totalExenta']),
      "totalGravada": _format(r['totalGravada']),
      "subTotalVentas": _format(r['subTotalVentas']),
      "descuNoSuj": 0.0,
      "descuExenta": 0.0,
      "descuGravada": 0.0,
      "porcentajeDescuento": 0.0,
      "totalDescu": _format(r['totalDescu']),
      "tributos": null,
      "subTotal": _format(r['subTotal']),
      "ivaRete1": 0.0,
      "reteRenta": 0.0,
      "totalIva": _format(r['totalIva']),
      "montoTotalOperacion": _format(r['montoTotalOperacion']),
      "totalNoGravado": 0.0,
      "totalPagar": _format(r['totalPagar']),
      "totalLetras": r['totalLetras'].toString().toUpperCase(),
      "saldoFavor": 0.0,
      "condicionOperacion": r['condicionOperacion'] ?? 1,
      "pagos": r['pagos'] ?? [
        {
          "codigo": "01", // 01 representa Efectivo
          "montoPago": _format(r['totalPagar']),
          "referencia": null,
          "plazo": null,
          "periodo": null
        }
      ],
      "numPagoElectronico": null
    };
  }

  /// Asegura que el número sea double y tenga exactamente 2 decimales.
  double _format(dynamic value) {
    if (value == null) return 0.0;
    try {
      return double.parse(double.parse(value.toString()).toStringAsFixed(2));
    } catch (e) {
      return 0.0;
    }
  }
}