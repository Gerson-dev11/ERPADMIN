import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:flutter/material.dart';

class InventoryUIUtils {
  
  // Indicador de Scanner para la TopBar (Sutil)
  static Widget buildScannerStatusCompact({
    required bool isScanning,
    required String lastCode,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isScanning ? AppColors.warning.withOpacity(0.1) : AppColors.success.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isScanning ? AppColors.warning.withOpacity(0.3) : AppColors.success.withOpacity(0.3)
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isScanning ? Icons.qr_code_scanner : Icons.check_circle_outline,
            size: 14,
            color: isScanning ? AppColors.warning : AppColors.success,
          ),
          const SizedBox(width: 6),
          Text(
            isScanning 
              ? (lastCode.isNotEmpty ? "Leyendo..." : "Scanner Activo")
              : "Listo",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isScanning ? Colors.orange[800] : Colors.green[800],
            ),
          ),
        ],
      ),
    );
  }

  // Visualización de stock simplificada
  static Widget buildStockIndicator(int stock, String tipoEmpaque) {
    Color stockColor = AppColors.success;
    if (stock <= 5) stockColor = AppColors.error;
    else if (stock <= 20) stockColor = AppColors.warning;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end, // Alinear números a la derecha
      children: [
        if (tipoEmpaque.contains('DOC'))
           Text(
             "${(stock/12).toStringAsFixed(1)} Doc  ", 
             style: TextStyle(fontSize: 11, color: AppColors.textSecondary)
           ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: stockColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            "$stock Und",
            style: TextStyle(
              color: stockColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}