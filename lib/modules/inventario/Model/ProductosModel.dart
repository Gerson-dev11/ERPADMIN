class ProductoModel {
  final String? id;
  final String? sku; 
  final String nombre;
  final String categoria;
  final String? descripcion;
  final String unidadBase;
  final int stock; 
  final double precio; 

  final String? talla;
  final String? marca;
  final double? costo;

  ProductoModel({
    this.id,
    this.sku,
    required this.nombre,
    required this.categoria,
    this.descripcion,
    this.unidadBase = 'UNIDAD',
    required this.stock, 
    required this.precio, 
    this.talla,
    this.marca,
    this.costo,
  }); // ← SIN ASSERTS
  // ... resto del código

  // ======================================================
  // NUEVO: MÉTODO PARA CONVERTIR LISTA A JSON
  // ======================================================
  static List<Map<String, dynamic>> listToJson(List<ProductoModel> list) {
    return list.map((item) => item.toJson()).toList();
  }

  ProductoModel copyWith({
    String? id,
    String? sku,
    String? nombre,
    String? categoria,
    String? descripcion,
    String? unidadBase,
    int? stock,
    double? precio,
    String? talla,
    String? marca,
    double? costo,
  }) {
    return ProductoModel(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      nombre: nombre ?? this.nombre,
      categoria: categoria ?? this.categoria,
      descripcion: descripcion ?? this.descripcion,
      unidadBase: unidadBase ?? this.unidadBase,
      stock: stock ?? this.stock,
      precio: precio ?? this.precio,
      talla: talla ?? this.talla,
      marca: marca ?? this.marca,
      costo: costo ?? this.costo,
    );
  }

  // Convertir a JSON exacto para el Backend
  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      if (id != null) 'id_producto': id,
      'sku': sku?.trim().isEmpty ?? true ? null : sku?.trim(),
      'nombre': nombre.trim().toUpperCase(),
      'categoria': (categoria.trim().isEmpty ? 'GENERAL' : categoria).toUpperCase(),
      // Enviamos como unidad_base para que el backend lo reconozca directo
      'unidad_base': unidadBase.toUpperCase(), 
      'stock': stock,
      'precio': precio,
    };
    
    final descripcionFinal = descripcion ?? 
        (marca != null || talla != null ? "$marca $talla".trim() : null);
    if (descripcionFinal != null && descripcionFinal.isNotEmpty) {
      json['descripcion'] = descripcionFinal;
    }
    
    return json;
  }

  factory ProductoModel.fromJson(Map<String, dynamic> json) {
    return ProductoModel(
      id: json['id_producto']?.toString(),
      sku: json['sku']?.toString(),
      nombre: json['nombre']?.toString() ?? 'SIN NOMBRE',
      categoria: json['categoria']?.toString() ?? 'GENERAL',
      descripcion: json['descripcion']?.toString(),
      // Soporta tanto unidadBase como unidad_base del JSON
      unidadBase: (json['unidad_base'] ?? json['unidadBase'])?.toString().toUpperCase() ?? 'UNIDAD',
      stock: _toInt(json['stock']) ?? 0,
      precio: _toDouble(json['precio']) ?? 0.0,
      talla: json['talla']?.toString(),
      marca: json['marca']?.toString(),
      costo: _toDouble(json['costo']),
    );
  }

  static int? _toInt(dynamic value) => (value is num) ? value.toInt() : int.tryParse(value?.toString() ?? '');
  static double? _toDouble(dynamic value) => (value is num) ? value.toDouble() : double.tryParse(value?.toString() ?? '');
}