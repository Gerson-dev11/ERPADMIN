import 'package:frenzos/modules/punto_de_venta/Models/VentaModel.dart';

class POSTicketCalculations {
  // Añadimos parámetros opcionales nombrados para inyectar el contexto de la venta
  static Map<String, double> calculateTotals(
    List<VentaItemModel> items, {
    bool isRetencion = false,
    String actividadEconomica = '',
  }) {
    double totalGravadoGlobal = 0.0;
    double totalIvaGlobal = 0.0;
    double totalDocumentoGlobal = 0.0;

    for (var item in items) {
      double cantidad = item.cantidad.toDouble();
      double precioConIva = item.precioUnitario;

      // 1. Calculamos el total de la fila CON IVA y lo redondeamos a 2 decimales inmediatamente
      double totalFilaConIva = double.parse((precioConIva * cantidad).toStringAsFixed(2));

      // 2. Extraemos la base gravada de esa fila (Total / 1.13) redondeado a 2 decimales
      double ventaGravadaFila = double.parse((totalFilaConIva / 1.13).toStringAsFixed(2));

      // 3. El IVA de esa fila es la resta simple (así garantizamos que sumen el total)
      double ivaFila = double.parse((totalFilaConIva - ventaGravadaFila).toStringAsFixed(2));

      // 4. Acumulamos los valores ya redondeados
      totalGravadoGlobal += ventaGravadaFila;
      totalIvaGlobal += ivaFila;
      totalDocumentoGlobal += totalFilaConIva;
    }

    // 5. CÁLCULO DE RETENCIÓN ESTRICTO EN EL BACKEND
    double retencionISR = 0.0;
    if (isRetencion && actividadEconomica == 'ALQUILER') {
      retencionISR = double.parse((totalGravadoGlobal * 0.10).toStringAsFixed(2));
    }

    // 6. TOTAL LÍQUIDO A PAGAR (Lo que físicamente el cliente entrega)
    double totalLiquido = totalDocumentoGlobal - retencionISR;

    return {
      'totalGravado': double.parse(totalGravadoGlobal.toStringAsFixed(2)),
      'impuestos': double.parse(totalIvaGlobal.toStringAsFixed(2)),
      'totalDocumento': double.parse(totalDocumentoGlobal.toStringAsFixed(2)), // Valor nominal de la factura
      'retencionISR': retencionISR, // Lo que Hacienda exige retener
      'totalPagarLiquido': double.parse(totalLiquido.toStringAsFixed(2)), // Lo que entra a tu caja
    };
  }

  // Descripción simplificada para el ticket/DTE
  static String obtenerDescripcionPago(String metodoPago) {
    switch (metodoPago) {
      case '01':
        return "EFECTIVO";
      case '04':
        return "TRANSFERENCIA A CUENTA";
      case '06':
        return "ABONO POR RESERVA";
      default:
        return "EFECTIVO";
    }
  }

  // Calcular total por fila
  static double calcularTotalFila(VentaItemModel item) {
    return item.precioUnitario * item.cantidad;
  }

  // Verificar stock disponible
  static bool hayStockDisponible(VentaItemModel item, int cantidadSolicitada) {
    if (!item.esManual && item.stockMaximo != null) {
      return cantidadSolicitada <= item.stockMaximo!;
    }
    return true;
  }
}