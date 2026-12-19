import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ContingencyDateModal extends StatefulWidget {
  final DateTime? fechaActualDispositivo;
  final bool esForzadoPorUsuario;

  const ContingencyDateModal({
    super.key,
    this.fechaActualDispositivo,
    this.esForzadoPorUsuario = false,
  });

  @override
  State<ContingencyDateModal> createState() => _ContingencyDateModalState();
}

class _ContingencyDateModalState extends State<ContingencyDateModal> {
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  int _motivoSeleccionado = 3;

  @override
  void initState() {
    super.initState();
    if (widget.fechaActualDispositivo != null) {
      _selectedDate = widget.fechaActualDispositivo!;
      _selectedTime = TimeOfDay.fromDateTime(widget.fechaActualDispositivo!);
    }
  }

  bool _esFechaHoraValida() {
    final now = DateTime.now();
    final seleccion = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    final diferencia = now.difference(seleccion);
    if (seleccion.isAfter(now)) return false;
    if (diferencia.inHours >= 24) return false;
    return true;
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now(),
      helpText: 'Seleccione fecha de la venta',
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  String _formatTimeForMH(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}:00';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final esValido = _esFechaHoraValida();

    final accentColor = widget.esForzadoPorUsuario
        ? colors.primary
        : (isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706));

    return Dialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Container(
        padding: const EdgeInsets.all(22),
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.esForzadoPorUsuario
                        ? Icons.settings_backup_restore_rounded
                        : Icons.wifi_off_rounded,
                    color: accentColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.esForzadoPorUsuario
                              ? 'Contingencia Manual'
                              : 'Contingencia Automática',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                        Text(
                          'Seleccione motivo y horario real de emisión',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'MOTIVO DE CONTINGENCIA',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.onSurfaceVariant,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
                    : colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _motivoSeleccionado,
                  isExpanded: true,
                  dropdownColor: colors.surface,
                  items: [
                    DropdownMenuItem(
                      value: 3,
                      child: _motivoItem(
                        context,
                        Icons.signal_wifi_off_rounded,
                        'Falla de Internet (Evento 3)',
                      ),
                    ),
                    DropdownMenuItem(
                      value: 4,
                      child: _motivoItem(
                        context,
                        Icons.bolt_rounded,
                        'Falla de Energía Eléctrica (Evento 4)',
                      ),
                    ),
                  ],
                  onChanged: (val) =>
                      setState(() => _motivoSeleccionado = val!),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildSelectorCard(
                    context,
                    label: 'FECHA',
                    value: DateFormat('dd/MM/yyyy').format(_selectedDate),
                    icon: Icons.calendar_today_rounded,
                    onTap: () => _selectDate(context),
                    isValid: esValido,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSelectorCard(
                    context,
                    label: 'HORA',
                    value: _selectedTime.format(context),
                    icon: Icons.access_time_rounded,
                    onTap: () => _selectTime(context),
                    isValid: esValido,
                  ),
                ),
              ],
            ),
            if (!esValido) ...[
              const SizedBox(height: 10),
              Text(
                'La fecha y hora no pueden ser futuras ni mayores a 24 horas.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: esValido
                      ? () {
                          Navigator.pop(context, {
                            'fecha':
                                DateFormat('yyyy-MM-dd').format(_selectedDate),
                            'hora': _formatTimeForMH(_selectedTime),
                            'motivo': _motivoSeleccionado,
                          });
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Procesar venta',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _motivoItem(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 10),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectorCard(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    required bool isValid,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark
              ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
              : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isValid
                ? colors.outlineVariant.withValues(alpha: 0.5)
                : colors.error,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(icon, size: 15, color: colors.primary),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}