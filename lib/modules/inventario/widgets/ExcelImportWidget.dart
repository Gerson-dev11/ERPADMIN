import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/modules/inventario/Repository/ExcelRepository.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class ImportExcelWidget extends StatefulWidget {
  final VoidCallback onImportComplete;
  const ImportExcelWidget({super.key, required this.onImportComplete});

  @override
  State<ImportExcelWidget> createState() => _ImportExcelWidgetState();
}

class _ImportExcelWidgetState extends State<ImportExcelWidget> {
  final ExcelImportSimpleService _importService = ExcelImportSimpleService();
  final TextEditingController _descuentoController = TextEditingController(
    text: '0',
  );

  bool _isImporting = false;
  String _statusMessage = '';
  File? _selectedFile;
  String? _fileName;
  double? _fileSizeMB;
  List<dynamic> _erroresImportacion = [];
  int _totalImportados = 0;

  @override
  void dispose() {
    _descuentoController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarArchivo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        dialogTitle: 'Seleccionar archivo Excel',
      );

      if (result == null || result.files.isEmpty) return;

      final file = File(result.files.single.path!);
      final sizeMB = file.lengthSync() / 1024 / 1024;

      setState(() {
        _selectedFile = file;
        _fileName = result.files.single.name;
        _fileSizeMB = double.parse(sizeMB.toStringAsFixed(2));
        _statusMessage = '';
        _erroresImportacion.clear();
      });

      if (sizeMB > 5) _mostrarAdvertenciaSize(sizeMB);
    } catch (e) {
      setState(() => _statusMessage = 'Error al seleccionar: $e');
    }
  }

  void _mostrarAdvertenciaSize(double sizeMB) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B)),
            SizedBox(width: 10),
            Text('Archivo grande'),
          ],
        ),
        content: Text(
          'El archivo pesa ${sizeMB.toStringAsFixed(2)} MB. La carga puede tardar unos segundos.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _selectedFile = null;
                _fileName = null;
                _fileSizeMB = null;
              });
              Navigator.pop(context);
            },
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
  }

  Future<void> _importarExcel() async {
    if (_isImporting || _selectedFile == null) return;

    setState(() {
      _isImporting = true;
      _statusMessage = 'Procesando archivo...';
    });

    try {
      final result = await _importService.enviarExcelAlBackend(
        archivo: _selectedFile!,
        descuento: double.tryParse(_descuentoController.text) ?? 0.0,
      );

      if (result['success'] == true) {
        final serverData = result['data'];
        final mensaje = serverData['mensaje'] ??
            serverData['message'] ??
            'Proceso completado';

        final resumen = serverData['resumen'] ?? {};
        final detallesErrores = serverData['detalles_errores'] ?? [];

        _totalImportados = resumen['exitosos'] ?? 0;
        _erroresImportacion = detallesErrores;

        setState(() => _statusMessage = 'OK: $mensaje');
        _mostrarResumenImportacion(mensaje);
        widget.onImportComplete();
      } else {
        setState(() => _statusMessage = '${result['message']}');
      }
    } catch (e) {
      setState(() => _statusMessage = 'Error de conexión: $e');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: 680,
      constraints: const BoxConstraints(maxHeight: 680),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHeader(context),
          Divider(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoCard(context),
                  const SizedBox(height: 22),
                  _buildSeleccionArchivo(context),
                  const SizedBox(height: 22),
                  _buildCampoDescuento(context),
                  if (_statusMessage.isNotEmpty &&
                      !_statusMessage.startsWith('OK:'))
                    _buildMensajeError(context),
                ],
              ),
            ),
          ),
          Divider(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
          _buildFooter(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 20, 20, 18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.upload_file_rounded,
              color: colorScheme.primary,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Importar Excel',
                  style: GoogleFonts.raleway(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  'Carga masiva de productos al inventario',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isImporting ? null : () => Navigator.of(context).pop(),
            icon: Icon(
              Icons.close_rounded,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    const infoColor = Color(0xFF0EA5E9);

    final columns = const [
      ['Fila 3', 'Encabezados'],
      ['Col B', 'SKU'],
      ['Col C', 'Marca'],
      ['Col D', 'Nombre'],
      ['Col E', 'Categoría'],
      ['Col F', 'Precio'],
      ['Col G', 'Existencia'],
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: infoColor.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: infoColor.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline_rounded, color: infoColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'Estructura requerida del archivo',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in columns)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: infoColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item[0],
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: infoColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item[1],
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.auto_fix_high_rounded,
                size: 16,
                color: Color(0xFFF59E0B),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Los productos sin código de barras recibirán un SKU automático.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSeleccionArchivo(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final successColor =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ARCHIVO DE ORIGEN',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurfaceVariant,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: _selectedFile != null
              ? successColor.withValues(alpha: isDark ? 0.14 : 0.08)
              : (isDark
                  ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
                  : colorScheme.surfaceContainerLow),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: _isImporting ? null : _seleccionarArchivo,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selectedFile != null
                      ? successColor.withValues(alpha: 0.4)
                      : colorScheme.outlineVariant.withValues(alpha: 0.6),
                  width: 1.4,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (_selectedFile != null
                              ? successColor
                              : colorScheme.primary)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _selectedFile != null
                          ? Icons.description_rounded
                          : Icons.upload_file_rounded,
                      size: 26,
                      color: _selectedFile != null
                          ? successColor
                          : colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedFile != null
                              ? _fileName!
                              : 'Seleccionar archivo Excel',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: _selectedFile != null
                                ? colorScheme.onSurface
                                : colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _selectedFile != null
                              ? '$_fileSizeMB MB • Listo para importar'
                              : 'Formatos soportados: .xlsx, .xls',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _selectedFile != null
                                ? successColor
                                : colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedFile != null)
                    IconButton(
                      tooltip: 'Quitar archivo',
                      icon: Icon(
                        Icons.close_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () => setState(() {
                        _selectedFile = null;
                        _fileName = null;
                        _fileSizeMB = null;
                      }),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCampoDescuento(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CONFIGURACIÓN ADICIONAL',
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurfaceVariant,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _descuentoController,
          keyboardType: TextInputType.number,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            labelText: 'Descuento global (%)',
            hintText: '0',
            prefixIcon: Icon(
              Icons.percent_rounded,
              size: 19,
              color: colorScheme.primary,
            ),
            filled: true,
            fillColor: isDark
                ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
                : colorScheme.surfaceContainerLow,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: colorScheme.primary,
                width: 1.6,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMensajeError(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colorScheme.error.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded,
                size: 20, color: colorScheme.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _statusMessage,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: _isImporting ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: (_isImporting || _selectedFile == null)
                ? null
                : _importarExcel,
            icon: _isImporting
                ? SizedBox.square(
                    dimension: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colorScheme.onPrimary,
                    ),
                  )
                : const Icon(Icons.cloud_upload_rounded, size: 19),
            label: Text(
              _isImporting ? 'Procesando...' : 'Iniciar importación',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onPrimary,
              ),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarResumenImportacion(String mensaje) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 450),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildIconoResumen(),
              const SizedBox(height: 18),
              _buildTituloMensaje(mensaje),
              const SizedBox(height: 22),
              _buildEstadisticas(),
              if (_erroresImportacion.isNotEmpty) ...[
                const SizedBox(height: 20),
                _buildBotonesErrores(),
              ],
              const SizedBox(height: 20),
              _buildBotonFinalizar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconoResumen() {
    final tieneErrores = _erroresImportacion.isNotEmpty;
    final color =
        tieneErrores ? const Color(0xFFF59E0B) : const Color(0xFF10B981);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(
        tieneErrores ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
        color: color,
        size: 40,
      ),
    );
  }

  Widget _buildTituloMensaje(String mensaje) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      children: [
        Text(
          _erroresImportacion.isEmpty
              ? '¡Importación completada!'
              : 'Proceso finalizado con observaciones',
          textAlign: TextAlign.center,
          style: GoogleFonts.raleway(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          mensaje,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildEstadisticas() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final totalLeidos = _totalImportados + _erroresImportacion.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
            : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          _buildStatRow(
            'Total filas procesadas',
            '$totalLeidos',
            Icons.table_chart_rounded,
            colorScheme.primary,
          ),
          const SizedBox(height: 10),
          _buildStatRow(
            'Insertados / Actualizados',
            '$_totalImportados',
            Icons.check_circle_outline_rounded,
            const Color(0xFF10B981),
          ),
          if (_erroresImportacion.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildStatRow(
              'Omitidos (ver reporte)',
              '${_erroresImportacion.length}',
              Icons.warning_amber_rounded,
              const Color(0xFFF59E0B),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildBotonesErrores() {
    return Row(
      children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: _verDetalleErrores,
            icon: const Icon(Icons.list_rounded, size: 18),
            label: const Text('Ver lista'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _descargarReporteErrores,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Descargar'),
          ),
        ),
      ],
    );
  }

  Widget _buildBotonFinalizar() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: () {
          Navigator.pop(context);
          Navigator.pop(context);
        },
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Text(
          'Entendido, finalizar',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }

  Future<void> _descargarReporteErrores() async {
    try {
      setState(() => _isImporting = true);
      final ahora = DateTime.now();
      final fecha =
          '${ahora.year}${ahora.month.toString().padLeft(2, '0')}'
          '${ahora.day.toString().padLeft(2, '0')}_${ahora.hour.toString().padLeft(2, '0')}'
          '${ahora.minute.toString().padLeft(2, '0')}';

      final directory = await getApplicationDocumentsDirectory();
      final folderPath = '${directory.path}/Informes Importacion Frenzos';
      await Directory(folderPath).create(recursive: true);

      final buffer = StringBuffer()
        ..writeln('==================================================')
        ..writeln('        FRENZOS - REPORTE DE IMPORTACIÓN')
        ..writeln('==================================================')
        ..writeln(
            'Fecha: ${ahora.day}/${ahora.month}/${ahora.year} ${ahora.hour}:${ahora.minute}')
        ..writeln('Archivo: ${_fileName ?? 'Desconocido'}')
        ..writeln(
            'Total filas leídas: ${_totalImportados + _erroresImportacion.length}')
        ..writeln('Insertados/Actualizados: $_totalImportados')
        ..writeln('Productos omitidos: ${_erroresImportacion.length}')
        ..writeln('--------------------------------------------------\n')
        ..writeln('DETALLE DE PRODUCTOS OMITIDOS:\n');

      for (int i = 0; i < _erroresImportacion.length; i++) {
        final err = _erroresImportacion[i];
        buffer
          ..writeln('${i + 1}. FILA ${err['fila']}:')
          ..writeln('- Producto: ${err['nombre'] ?? '[Sin nombre]'}')
          ..writeln('- Error: ${err['error'] ?? 'SKU Faltante'}\n');
      }

      buffer
        ..writeln('--------------------------------------------------')
        ..writeln('FIN DEL REPORTE - FRENZOS')
        ..writeln('==================================================');

      final fileName =
          'Reporte_${_fileName?.replaceAll('.xlsx', '') ?? 'Importacion'}_$fecha.txt';
      final file = File('$folderPath/$fileName');
      await file.writeAsString(buffer.toString());

      if (!mounted) return;
      _mostrarOpcionesReporte(file, folderPath, fileName);
    } catch (e) {
      setState(() => _statusMessage = 'Error al generar reporte: $e');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  void _mostrarOpcionesReporte(File file, String folderPath, String fileName) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: Color(0xFF10B981),
                    size: 28,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reporte generado',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          'Archivo guardado con los productos omitidos',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildInfoArchivo(
                Icons.folder_open_outlined,
                'Ubicación:',
                folderPath,
                isPath: true,
              ),
              const SizedBox(height: 12),
              _buildInfoArchivo(Icons.description_rounded, 'Archivo:', fileName),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _abrirCarpeta(folderPath),
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      label: const Text('Abrir carpeta'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _abrirArchivo(file.path),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Abrir archivo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoArchivo(
    IconData icon,
    String label,
    String value, {
    bool isPath = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark
                ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
                : colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontFamily: isPath ? 'monospace' : null,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _abrirCarpeta(String path) async {
    final result = await OpenFilex.open(path);
    if (result.type != ResultType.done && mounted) {
      ToastService.showInfo(context, 'No se pudo abrir la carpeta');
    }
  }

  Future<void> _abrirArchivo(String path) async {
    final result = await OpenFilex.open(path);
    if (result.type != ResultType.done && mounted) {
      ToastService.showError(context, 'Error: ${result.message}');
    }
  }

  void _verDetalleErrores() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Container(
          width: 520,
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.list_alt_rounded,
                    color: colorScheme.error,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Diagnóstico de importación',
                          style: GoogleFonts.raleway(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '${_erroresImportacion.length} filas con observaciones',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close_rounded,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: _erroresImportacion.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                    ),
                    itemBuilder: (context, index) {
                      final err = _erroresImportacion[index];
                      final nombre =
                          (err['nombre']?.toString().isEmpty ?? true)
                              ? '[Sin nombre]'
                              : err['nombre'];
                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Fila ${err['fila']}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colorScheme.error,
                            ),
                          ),
                        ),
                        title: Text(
                          nombre,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: nombre == '[Sin nombre]'
                                ? colorScheme.error
                                : colorScheme.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          err['error'] ?? 'SKU faltante',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar detalle'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}