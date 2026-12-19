import 'package:flutter/material.dart';

class CreateProductFormData {
  final skuController = TextEditingController();
  final nombreController = TextEditingController();
  final precioCompraController = TextEditingController();
  final precioVentaController = TextEditingController();
  final tallaController = TextEditingController();
  final marcaController = TextEditingController();
  final cantidadController = TextEditingController();
  final docenasController = TextEditingController();

  String categoria = 'NIÑOS';
  String tipoEmpaque = 'UNIDAD';
  int cantidad = 0;
  bool isGuardando = false;

  void dispose() {
    skuController.dispose();
    nombreController.dispose();
    precioCompraController.dispose();
    precioVentaController.dispose();
    tallaController.dispose();
    marcaController.dispose();
    cantidadController.dispose();
    docenasController.dispose();
  }

  // Getters para facilitar el acceso
  String get sku => skuController.text.trim().toUpperCase();
  String get nombre => nombreController.text.trim();
  String get marca => marcaController.text.trim();
  String get precioCompra => precioCompraController.text.trim();
  String get precioVenta => precioVentaController.text.trim();
  String get talla => tallaController.text.trim();
  
  // Getter para cantidad basado en tipo de empaque
  int get cantidadFinal {
    if (tipoEmpaque == 'DOCENA') {
      return (int.tryParse(docenasController.text.trim()) ?? 0) * 12;
    }
    return int.tryParse(cantidadController.text.trim()) ?? 0;
  }
  
  // Getter para mostrar la cantidad según el tipo de empaque
  String get cantidadDisplay {
    if (tipoEmpaque == 'DOCENA') {
      return docenasController.text.trim();
    }
    return cantidadController.text.trim();
  }

  void limpiar() {
    skuController.clear();
    nombreController.clear();
    precioCompraController.clear();
    precioVentaController.clear();
    tallaController.clear();
    marcaController.clear();
    cantidadController.clear();
    docenasController.clear();
    categoria = 'NIÑOS';
    tipoEmpaque = 'UNIDAD';
    cantidad = 0;
    isGuardando = false;
  }
}

class UpdateStockFormData {
  final TextEditingController skuController = TextEditingController(); // NUEVO: SKU editable
  final TextEditingController nombreController = TextEditingController();
  final TextEditingController marcaController = TextEditingController();
  final TextEditingController tallaController = TextEditingController();
  final TextEditingController precioCompraController = TextEditingController();
  final TextEditingController precioVentaController = TextEditingController();
  
  // Controladores para stock según tipo de empaque
  final TextEditingController unidadesController = TextEditingController();
  final TextEditingController docenasController = TextEditingController();

  String categoria = 'CALZADO';
  String _tipoEmpaque = 'UNIDAD';
  bool isActualizando = false;
  
  // Variables para almacenar los valores según el tipo
  int _unidades = 0;
  int _docenas = 0;

  void initializeFromProduct(Map<String, dynamic> producto) {
    // SKU - NUEVO
    skuController.text = (producto['sku'] ?? '').toString().toUpperCase();
    nombreController.text = (producto['nombre'] ?? '').toString();
    marcaController.text = (producto['marca'] ?? '').toString();
    tallaController.text = (producto['talla'] ?? '').toString();
    
    // Ajuste para usar 'costo' y 'precio' según tu modelo
    precioCompraController.text = _formatPrice(producto['costo'] ?? producto['precio_compra'] ?? '');
    precioVentaController.text = _formatPrice(producto['precio'] ?? producto['precio_venta'] ?? '');

    categoria = (producto['categoria']?.toString().toUpperCase() ?? 'CALZADO');
    
    // Usar 'unidad_base' según tu modelo de ProductoModel
    _tipoEmpaque = (producto['unidad_base']?.toString().toUpperCase() ?? 
                   producto['tipo_empaque']?.toString().toUpperCase() ?? 
                   'UNIDAD');

    final num stockTotal = producto['stock'] ?? producto['cantidad'] ?? 0;

    // Inicializar según el tipo de empaque
    if (_tipoEmpaque == 'DOCENA') {
      // Calcular docenas (división entera)
      _docenas = stockTotal > 0 ? (stockTotal / 12).ceil() : 0;
      docenasController.text = _docenas > 0 ? _docenas.toString() : '';
      unidadesController.clear();
      _unidades = 0;
    } else {
      // Tipo UNIDAD
      _unidades = stockTotal.toInt();
      unidadesController.text = _unidades > 0 ? _unidades.toString() : '';
      docenasController.clear();
      _docenas = 0;
    }
  }

  // Getters con limpieza de datos
  String get sku => skuController.text.trim().toUpperCase(); // NUEVO
  String get nombre => nombreController.text.trim();
  String get marca => marcaController.text.trim();
  String get talla => tallaController.text.trim();
  String get precioCompra => precioCompraController.text.replaceAll(',', '.').trim();
  String get precioVenta => precioVentaController.text.replaceAll(',', '.').trim();

  // Getter para tipoEmpaque
  String get tipoEmpaque => _tipoEmpaque;

  // Getters actualizados con validación
  int get docenas {
    if (_tipoEmpaque == 'DOCENA') {
      final valor = int.tryParse(docenasController.text.trim()) ?? 0;
      _docenas = valor;
      return valor;
    }
    return 0;
  }

  int get unidades {
    if (_tipoEmpaque == 'UNIDAD') {
      final valor = int.tryParse(unidadesController.text.trim()) ?? 0;
      _unidades = valor;
      return valor;
    }
    return 0;
  }

  // Getter para el stock total en unidades
  int get stockTotal {
    if (_tipoEmpaque == 'DOCENA') {
      return docenas * 12;
    }
    return unidades;
  }

  // Setter para actualizar el tipo de empaque
  set tipoEmpaque(String value) {
    final newValue = value.toUpperCase();
    final oldValue = _tipoEmpaque;
    
    if (oldValue == newValue) return;
    
    _tipoEmpaque = newValue;
    
    // Si cambia de UNIDAD a DOCENA
    if (oldValue == 'UNIDAD' && newValue == 'DOCENA') {
      // Convertir unidades a docenas
      _docenas = _unidades > 0 ? (_unidades / 12).ceil() : 0;
      docenasController.text = _docenas > 0 ? _docenas.toString() : '';
      unidadesController.clear();
    }
    // Si cambia de DOCENA a UNIDAD
    else if (oldValue == 'DOCENA' && newValue == 'UNIDAD') {
      // Convertir docenas a unidades
      _unidades = _docenas * 12;
      unidadesController.text = _unidades > 0 ? _unidades.toString() : '';
      docenasController.clear();
    }
  }

  void dispose() {
    skuController.dispose(); // NUEVO
    nombreController.dispose();
    marcaController.dispose();
    tallaController.dispose();
    precioCompraController.dispose();
    precioVentaController.dispose();
    unidadesController.dispose();
    docenasController.dispose();
  }

  String _formatPrice(dynamic value) {
    if (value == null) return '';
    
    // Convertir a número
    final num price;
    if (value is String) {
      if (value.isEmpty) return '';
      price = double.tryParse(value.replaceAll(',', '.')) ?? 0;
    } else {
      price = value;
    }
    
    if (price == 0) return '';
    
    // Formatear para mostrar
    if (price == price.toInt()) {
      return price.toInt().toString();
    }
    
    // Mostrar con 2 decimales si es decimal
    return price.toStringAsFixed(2).replaceAll('.00', '');
  }
}