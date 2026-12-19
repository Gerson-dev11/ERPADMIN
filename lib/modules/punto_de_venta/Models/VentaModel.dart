import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';

class VentaItemModel {
  final int? idProducto;
  final String id;
  final String sku;
  String nombre;
  int cantidad;
  double precioUnitario; // Precio de VENTA (por unidad O por docena)
  double descuento;
  final bool esManual;
  final int? stockMaximo;
  
  // ============================================
  // PROPIEDADES PARA MANEJO DE UNIDADES
  // ============================================
  String? unidadMedida;           // "UNIDAD" o "DOCENA" (cómo se VENDE)
  int cantidadUnidadesReales = 0; // Unidades reales para DESCONTAR del stock
  double precioPorUnidad = 0.0;   // Precio BASE por 1 unidad (¡NUNCA CAMBIA!)
  String? unidadBaseProducto;     // ¡NUEVO! "UNIDAD" o "DOCENA" de la BD

  VentaItemModel({
    this.idProducto,
    required this.id,
    required this.sku,
    required this.nombre,
    required this.cantidad,
    required this.precioUnitario,
    this.descuento = 0.0,
    required this.esManual,
    this.stockMaximo,
    this.unidadMedida,
    this.cantidadUnidadesReales = 0,
    this.precioPorUnidad = 0.0,
    this.unidadBaseProducto, // ¡NUEVO!
  });

  // --- LÓGICA EL SALVADOR ---
  double get ventaGravada => double.parse(
    ((precioUnitario * cantidad) - descuento).toStringAsFixed(2),
  );
  double get baseImponible =>
      double.parse((ventaGravada / 1.13).toStringAsFixed(2));
  double get ivaItem =>
      double.parse((ventaGravada - baseImponible).toStringAsFixed(2));

  // ============================================
  // ✅ FACTORY CORREGIDO - ¡CRÍTICO!
  // ============================================
  factory VentaItemModel.fromProducto(ProductoModel producto) {
    final String skuSeguro = producto.sku ?? "S-SKU";
    
    // ============================================
    // 🔴 ¡ERROR ORIGINAL! producto.precio NO siempre es por unidad
    // ============================================
    // double precioBasePorUnidad;
    
    // ✅ CORRECCIÓN: Calcular precio BASE por 1 UNIDAD según unidadBase del producto
    double precioBasePorUnidad;
    
    if (producto.unidadBase == 'DOCENA') {
      // El precio en la BD es POR DOCENA (ej: $99.00 por 12 unidades)
      // Precio por unidad = precio / 12
      precioBasePorUnidad = producto.precio / 12;
      print('📦 Producto ${producto.sku}: PRECIO EN BD ES POR DOCENA = \$${producto.precio}');
      print('   → Precio por UNIDAD calculado: \$${precioBasePorUnidad.toStringAsFixed(2)}');
    } else {
      // El precio en la BD es POR UNIDAD
      precioBasePorUnidad = producto.precio;
      print('📦 Producto ${producto.sku}: PRECIO EN BD ES POR UNIDAD = \$${precioBasePorUnidad.toStringAsFixed(2)}');
    }

    return VentaItemModel(
      idProducto: producto.id != null ? int.tryParse(producto.id!) : null,
      id: "${skuSeguro}_${DateTime.now().millisecondsSinceEpoch}",
      sku: skuSeguro,
      nombre: producto.nombre.toUpperCase(),
      cantidad: 1,
      // precioUnitario GUARDA el precio ORIGINAL de la BD (por docena o por unidad)
      precioUnitario: producto.precio,
      // ✅ precioPorUnidad SIEMPRE es el precio por 1 UNIDAD
      precioPorUnidad: precioBasePorUnidad,
      esManual: false,
      stockMaximo: producto.stock,
      unidadMedida: 'UNIDAD', // Por defecto, se vende por unidad
      cantidadUnidadesReales: 0,
      // ✅ Guardar cómo está configurado en la BD para referencia
      unidadBaseProducto: producto.unidadBase,
    );
  }

  // ============================================
  // ✅ MÉTODO PARA OBTENER PRECIO DE VENTA SEGÚN UNIDAD SELECCIONADA
  // ============================================
  double calcularPrecioVenta(String unidadVenta, int cantidadVenta) {
    if (unidadVenta == 'DOCENA') {
      return precioPorUnidad * 12; // Precio por docena
    } else {
      return precioPorUnidad; // Precio por unidad
    }
  }

  // ============================================
  // ✅ MÉTODO PARA OBTENER STOCK A RESTAR (SIEMPRE EN UNIDADES)
  // ============================================
  int getStockARestar() {
    if (cantidadUnidadesReales > 0) {
      return cantidadUnidadesReales;
    }
    return unidadMedida == 'DOCENA' ? cantidad * 12 : cantidad;
  }

  // ============================================
  // ✅ MÉTODO PARA OBTENER PRECIO BASE POR UNIDAD
  // ============================================
  double getPrecioBasePorUnidad() {
    return precioPorUnidad;
  }

  // ============================================
  // ✅ MÉTODO PARA OBTENER PRECIO ORIGINAL DE BD (para debug)
  // ============================================
  double getPrecioOriginalBD() {
    if (unidadBaseProducto == 'DOCENA') {
      return precioPorUnidad * 12; // Reconstruir precio por docena
    } else {
      return precioPorUnidad; // Precio por unidad
    }
  }

  // ============================================
  // ✅ MAPEO PARA EL PAYLOAD (Backend)
  // ============================================
  Map<String, dynamic> toJson() {
    return {
      "id": idProducto,
      "sku": sku,
      "nombre": nombre.toUpperCase(),
      "cantidad": cantidad,
      "precio": precioUnitario, // Precio ORIGINAL de la BD
      "descuento": descuento,
      "unidadMedida": unidadMedida ?? 
          (nombre.contains("(DOCENA)") ? "DOCENA" : "UNIDAD"),
      "unidadesReales": getStockARestar(),
    };
  }

  // ============================================
  // ✅ COPYWITH CORREGIDO
  // ============================================
  VentaItemModel copyWith({
    int? idProducto,
    String? id,
    String? sku,
    String? nombre,
    int? cantidad,
    double? precioUnitario,
    double? descuento,
    bool? esManual,
    int? stockMaximo,
    String? unidadMedida,
    int? cantidadUnidadesReales,
    double? precioPorUnidad,
    String? unidadBaseProducto,
  }) {
    return VentaItemModel(
      idProducto: idProducto ?? this.idProducto,
      id: id ?? this.id,
      sku: sku ?? this.sku,
      nombre: nombre ?? this.nombre,
      cantidad: cantidad ?? this.cantidad,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      descuento: descuento ?? this.descuento,
      esManual: esManual ?? this.esManual,
      stockMaximo: stockMaximo ?? this.stockMaximo,
      unidadMedida: unidadMedida ?? this.unidadMedida,
      cantidadUnidadesReales: cantidadUnidadesReales ?? this.cantidadUnidadesReales,
      precioPorUnidad: precioPorUnidad ?? this.precioPorUnidad,
      unidadBaseProducto: unidadBaseProducto ?? this.unidadBaseProducto,
    );
  }
}