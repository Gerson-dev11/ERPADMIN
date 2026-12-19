import 'package:flutter/material.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';

class ClienteValidator {
  static bool puedeRecibirCreditoFiscal(ClienteModel? cliente) {
    if (cliente == null) return false;

    final tieneNRC =
        cliente.nrc != null && cliente.nrc!.isNotEmpty && cliente.nrc != '0';
    final nitValido = cliente.nit.isNotEmpty &&
        cliente.nit != '00000000' &&
        cliente.nit != '0';

    return tieneNRC && nitValido;
  }

  static List<String> datosFaltantesParaCreditoFiscal(ClienteModel cliente) {
    final List<String> datosFaltantes = [];

    if (cliente.nit.isEmpty || cliente.nit == '00000000') {
      datosFaltantes.add('NIT');
    }
    if (cliente.nrc == null || cliente.nrc!.isEmpty || cliente.nrc == '0') {
      datosFaltantes.add('NRC');
    }
    if (cliente.codActividad == null || cliente.codActividad!.isEmpty) {
      datosFaltantes.add('Código de Actividad');
    }

    return datosFaltantes;
  }

  static String obtenerTipoDocumento(ClienteModel? cliente) {
    if (cliente == null) return 'CONSUMIDOR FINAL';
    return puedeRecibirCreditoFiscal(cliente)
        ? 'CRÉDITO FISCAL (DTE 03)'
        : 'FACTURA (DTE 01)';
  }
}

class TicketFormatters {
  static String formatCurrency(double amount) =>
      '\$${amount.toStringAsFixed(2)}';

  static String formatSku(String sku) => sku.padLeft(8, '0');

  static String formatMetodoPago(String codigo) {
    return switch (codigo) {
      '01' => 'EFECTIVO',
      '04' || '05' => 'TRANSFERENCIA',
      '06' => 'ABONO POR RESERVA',
      _ => 'EFECTIVO',
    };
  }
}

class TicketStates {
  static bool puedeProcesarVenta({
    required bool esCreditoFiscal,
    required bool tieneDatosCompletos,
    required bool hayItems,
    required bool estaProcesando,
  }) {
    if (estaProcesando || !hayItems) return false;
    if (esCreditoFiscal && !tieneDatosCompletos) return false;
    return true;
  }

  static String textoBotonProcesar(bool estaProcesando) {
    return estaProcesando
        ? 'TRANSMITIENDO A HACIENDA...'
        : 'FINALIZAR VENTA (F12)';
  }

  static Color colorSegunTipoDocumento(
    BuildContext context,
    bool esCreditoFiscal,
  ) {
    return esCreditoFiscal
        ? const Color(0xFF0D9488)
        : Theme.of(context).colorScheme.primary;
  }
}