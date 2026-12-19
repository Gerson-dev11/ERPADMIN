import 'dart:math';

import 'package:excel/excel.dart';

class ProductoExcelSimpleModel {
  final String sku; // Código de Barras (columna B)
  final String nombre; // Item Nombre / Descripcion (columna C)
  final String marca; // MARCA (columna D)
  final double precioVenta; // precio_lista (columna F)
  final int cantidad; // existencia (columna G) - en UNIDADES
  final String tipoEmpaque; // SIEMPRE "UNIDAD"
  final String categoria; // INFERIDA: "HOMBRE" o "MUJER"

  ProductoExcelSimpleModel({
    required this.sku,
    required this.nombre,
    required this.marca,
    required this.precioVenta,
    required this.cantidad,
    this.tipoEmpaque = 'UNIDAD',
    this.categoria = 'GENERAL',
  });

  factory ProductoExcelSimpleModel.fromExcelRow(List<Data?> row) {
    // Columnas exactas del Excel proporcionado:
    // A: Código Interno (vacio)
    // B: Código de Barras -> SKU
    // C: Item Nombre / Descripcion -> nombre
    // D: MARCA -> marca
    // E: vacío
    // F: precio_lista -> precioVenta
    // G: existencia -> cantidad
    
    // 1. SKU - Columna B (index 1)
    String sku = '';
    if (row.length > 1 && row[1] != null && row[1]!.value != null) {
      final value = row[1]!.value.toString().trim();
      if (value.isNotEmpty && value != 'null') {
        sku = value;
      }
    }
    
    // Si no hay SKU, generar uno automático
    if (sku.isEmpty) {
      sku = _generarSKUAutomatico();
    }
    
    // 2. Nombre - Columna C (index 2)
    String nombre = 'SIN NOMBRE';
    if (row.length > 2 && row[2] != null && row[2]!.value != null) {
      nombre = row[2]!.value.toString().trim();
    }
    
    // 3. Marca - Columna D (index 3)
    String marca = 'SIN MARCA';
    if (row.length > 3 && row[3] != null && row[3]!.value != null) {
      marca = row[3]!.value.toString().trim();
    }
    
    // 4. Precio Venta - Columna F (index 5)
    double precioVenta = 0.0;
    if (row.length > 5 && row[5] != null && row[5]!.value != null) {
      precioVenta = _parseDouble(row[5]!.value) ?? 0.0;
    }
    
    // 5. Cantidad - Columna G (index 6) - EN UNIDADES
    int cantidad = 0;
    if (row.length > 6 && row[6] != null && row[6]!.value != null) {
      cantidad = _parseInt(row[6]!.value) ?? 0;
    }
    
    // 6. Inferir categoría: HOMBRE o MUJER
    String categoria = _inferirCategoria(nombre);
    
    return ProductoExcelSimpleModel(
      sku: sku,
      nombre: nombre,
      marca: marca,
      precioVenta: precioVenta,
      cantidad: cantidad,
      tipoEmpaque: 'UNIDAD', // Siempre UNIDAD
      categoria: categoria,
    );
  }

  static String _generarSKUAutomatico() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final random = Random().nextInt(9999).toString().padLeft(4, '0');
    return 'AUTO-${timestamp.substring(timestamp.length - 6)}-$random';
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    
    final strValue = value.toString().trim();
    if (strValue.isEmpty) return 0.0;
    
    // Reemplazar comas por puntos para parseo
    final normalized = strValue.replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    
    final strValue = value.toString().trim();
    if (strValue.isEmpty) return 0;
    
    // Tomar solo la parte entera si tiene decimales
    final parts = strValue.split('.');
    return int.tryParse(parts[0]);
  }

  static String _inferirCategoria(String nombre) {
    final nombreLower = nombre.toLowerCase();
    
    // Inferir HOMBRE o MUJER basado en palabras clave
    if (nombreLower.contains('blumer') || 
        nombreLower.contains('bloomer') ||
        nombreLower.contains('tanga') ||
        nombreLower.contains('licra') ||
        nombreLower.contains('ropa de mujer') ||
        nombreLower.contains('mujer') ||
        nombreLower.contains('señora') ||
        nombreLower.contains('dama')) {
      return 'MUJER';
    }
    
    if (nombreLower.contains('boxer') ||
        nombreLower.contains('ropa de hombre') ||
        nombreLower.contains('hombre') ||
        nombreLower.contains('caballero') ||
        nombreLower.contains('varon')) {
      return 'HOMBRE';
    }
    
    // Por defecto
    return 'MUJER';
  }

  // Mapear a la estructura de la base de datos
  Map<String, dynamic> toDatabaseMap() {
    final ahora = DateTime.now().toIso8601String();
    
    return {
      'sku': sku, // SKU = Código de Barras del Excel
      'nombre': '$nombre $marca'.trim(), // Nombre + Marca
      'cantidad': cantidad, // Existencia en UNIDADES
      'categoria': categoria, // HOMBRE o MUJER
      'talla': '', // Vacío
      'tipo_empaque': tipoEmpaque, // UNIDAD
      'precio_compra': 0.0, // Siempre 0.0
      'precio_venta': precioVenta, // precio_lista del Excel
      'fecha_creacion': ahora,
      'fecha_actualizacion': ahora,
    };
  }
  
  @override
  String toString() {
    return 'Producto: SKU=$sku, Nombre="$nombre $marca", Cantidad=$cantidad, Precio=\$$precioVenta, Categoría=$categoria';
  }
}