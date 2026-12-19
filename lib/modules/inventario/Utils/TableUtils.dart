import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/modules/inventario/Utils/InventoryUI.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TableUtils {
  // --- HELPERS (Currency, Stock, etc.) ---
  static String formatCurrency(dynamic value) {
    if (value == null) return '\$0.00';
    double amount = 0.0;
    if (value is String) amount = double.tryParse(value) ?? 0.0;
    else if (value is num) amount = value.toDouble();
    
    if (amount >= 10000) return '\$${amount.toStringAsFixed(2)}';
    
    final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 2, locale: 'es_MX');
    return formatter.format(amount);
  }

  static int getStockFromItem(Map<String, dynamic> item) {
    // Soporte para múltiples nombres de campo que vienen del backend o imports
    return item['stock'] ?? item['cantidad'] ?? item['existencia'] ?? 0;
  }

  static String getUnitFromItem(Map<String, dynamic> item) {
    return (item['unidad_base'] ?? item['tipo_empaque'] ?? 'UNIDAD').toString().toUpperCase();
  }

  static double getPriceFromItem(Map<String, dynamic> item) {
    final val = item['precio'] ?? item['precio_venta'] ?? 0.0;
    if (val is String) return double.tryParse(val) ?? 0.0;
    return (val as num).toDouble();
  }

  // --- COLUMNAS ---
  static List<DataColumn> buildTableColumns() {
    return [
      DataColumn(label: Text('SKU', style: AppTextStyles.tableHeader)),
      DataColumn(label: Text('PRODUCTO', style: AppTextStyles.tableHeader)),
      DataColumn(label: Text('CATEGORÍA', style: AppTextStyles.tableHeader)),
      DataColumn(label: Text('TALLA', style: AppTextStyles.tableHeader)),
      DataColumn(label: Text('MARCA', style: AppTextStyles.tableHeader)),
      DataColumn(label: Text('STOCK', style: AppTextStyles.tableHeader), numeric: true),
      DataColumn(label: Text('UNIDAD', style: AppTextStyles.tableHeader)),
      DataColumn(label: Text('PRECIO', style: AppTextStyles.tableHeader), numeric: true),
      DataColumn(
        label: Expanded(child: Text('ACCIONES', style: AppTextStyles.tableHeader, textAlign: TextAlign.right)),
      ),
    ];
  }

  // --- FILAS ---
  static DataRow buildTableRow({
    required Map<String, dynamic> item,
    required bool isScanned,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    final int stockTotal = getStockFromItem(item);
    final String unidadBase = getUnitFromItem(item);
    final double precio = getPriceFromItem(item);
    final String categoria = (item['categoria'] ?? '-').toString().toUpperCase();
    final String marca = (item['marca'] ?? '-').toString();
    final String talla = (item['talla'] ?? '-').toString();

    return DataRow(
      onSelectChanged: (_) {}, // Habilita Hover
      color: WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
        if (isScanned) return AppColors.success.withOpacity(0.12);
        if (states.contains(WidgetState.hovered)) return AppColors.primary.withOpacity(0.06);
        return null;
      }),
      cells: [
        // SKU
        DataCell(Text(item['sku']?.toString() ?? '', style: AppTextStyles.mono)),
        
        // NOMBRE
        DataCell(
          Container(
            constraints: const BoxConstraints(maxWidth: 200),
            child: Text(
              item['nombre']?.toString() ?? '',
              style: AppTextStyles.tableCell,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ),
        
        // CATEGORIA
        DataCell(_buildCategoryChip(categoria)),
        
        // TALLA
        DataCell(Text(talla, style: AppTextStyles.tableCell)),
        
        // MARCA
        DataCell(Text(marca, style: AppTextStyles.tableCell.copyWith(color: AppColors.textSecondary))),
        
        // STOCK
        DataCell(
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              stockTotal.toString(),
              style: TextStyle(
                fontSize: 14, 
                fontWeight: FontWeight.bold, 
                color: _getStockColor(stockTotal)
              ),
            ),
          )
        ),
        
        // UNIDAD
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: unidadBase == 'DOCENA' ? Colors.orange.withOpacity(0.1) : Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: unidadBase == 'DOCENA' ? Colors.orange.withOpacity(0.3) : Colors.blue.withOpacity(0.3)
              )
            ),
            child: Text(
              unidadBase,
              style: TextStyle(
                fontSize: 11, 
                fontWeight: FontWeight.bold,
                color: unidadBase == 'DOCENA' ? Colors.orange[800] : Colors.blue[800]
              ),
            ),
          )
        ),
        
        // PRECIO
        DataCell(
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              formatCurrency(precio),
              style: AppTextStyles.mono.copyWith(fontWeight: FontWeight.bold),
            ),
          )
        ),
        
        // ACCIONES
        DataCell(
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: Icon(Icons.edit_outlined, size: 20, color: AppColors.textSecondary),
                tooltip: "Editar",
                onPressed: onEdit,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: Icon(Icons.delete_outline, size: 20, color: AppColors.error.withOpacity(0.7)),
                tooltip: "Eliminar",
                onPressed: onDelete,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- COMPONENTES VISUALES ---
  static Widget _buildCategoryChip(String category) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        category,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
      ),
    );
  }

  static Color _getStockColor(int stock) {
    if (stock <= 0) return AppColors.error;
    if (stock <= 5) return AppColors.warning;
    return AppColors.success;
  }

  static Widget buildScannedBanner(VoidCallback onClear) {
    return Container(
      width: double.infinity,
      color: AppColors.success.withOpacity(0.1),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, size: 18, color: AppColors.success),
          const SizedBox(width: 8),
          Text("Producto encontrado en inventario", style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
          const SizedBox(width: 16),
          TextButton(
            onPressed: onClear,
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: const Text("Ver todos"),
          )
        ],
      ),
    );
  }
}