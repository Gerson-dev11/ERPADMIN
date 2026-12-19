import 'package:excel/excel.dart';
import 'package:frenzos/modules/inventario/Model/ProductosModel.dart';
import 'package:intl/intl.dart';

/// Servicio encargado de generar archivos Excel (.xlsx) para el módulo de inventario.
class ExcelExportService {
  /// Genera los bytes de un libro Excel con el listado de [productos]
  /// y la [fechaGeneracion] en el encabezado.
  static List<int> generarExcelInventario(
    List<ProductoModel> productos, {
    required DateTime fechaGeneracion,
  }) {
    final excel = Excel.createExcel();
    final Sheet sheet = excel['Inventario'];
    if (excel.sheets.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    final fechaFormateada = DateFormat('dd/MM/yyyy HH:mm:ss').format(fechaGeneracion);

    // Fila 0: Título
    sheet.appendRow([TextCellValue("FRENZO'S - REPORTE DE INVENTARIO")]);
    // Fila 1: Fecha y hora de generación
    sheet.appendRow([TextCellValue('Fecha y hora de generación: $fechaFormateada')]);
    // Fila 2: Vacía
    sheet.appendRow([]);
    // Fila 3: Encabezados
    sheet.appendRow([
      TextCellValue('SKU'),
      TextCellValue('NOMBRE'),
      TextCellValue('STOCK'),
      TextCellValue('PRECIO'),
    ]);

    // Filas de datos
    for (final p in productos) {
      sheet.appendRow([
        TextCellValue(p.sku ?? 'SIN SKU'),
        TextCellValue(p.nombre),
        IntCellValue(p.stock),
        DoubleCellValue(p.precio),
      ]);
    }

    return excel.encode() ?? [];
  }
}
