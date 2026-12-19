import 'package:flutter/material.dart';

class SearchableSelectorField extends StatelessWidget {
  final String label;
  final String hint;
  final String? value;
  final List<dynamic> items;
  final IconData icon;
  final bool enabled;
  final bool isRequired;
  final ValueChanged<String?> onChanged;
  final FormFieldValidator<String?>? validator;

  const SearchableSelectorField({
    super.key,
    required this.label,
    this.hint = 'Seleccione',
    required this.value,
    required this.items,
    required this.icon,
    this.enabled = true,
    this.isRequired = true,
    required this.onChanged,
    this.validator,
  });

  String? get _selectedNombre {
    if (value == null || value!.isEmpty) return null;
    for (final item in items) {
      if (item['codigo'] == value) return item['nombre'];
    }
    return value;
  }

  Future<void> _openSelectorDialog(BuildContext context) async {
    if (!enabled) return;
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => _SearchableSelectorDialog(
        title: label,
        items: items,
        selectedCode: value,
      ),
    );
    if (selected != null) {
      onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return FormField<String>(
      key: ValueKey('${label}_$value'),
      initialValue: value,
      validator: validator ??
          (isRequired
              ? (v) => (v == null || v.isEmpty) ? 'Requerido' : null
              : null),
      builder: (fieldState) {
        final display = _selectedNombre;
        final hasError = fieldState.hasError;

        final fillColor = enabled
            ? (isDark
                ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
                : colorScheme.surfaceContainerLow)
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.25);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                if (isRequired)
                  Text(
                    ' *',
                    style: TextStyle(
                      color: colorScheme.error,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: enabled ? () => _openSelectorDialog(context) : null,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    icon,
                    color: enabled
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
                    size: 20,
                  ),
                  suffixIcon: Icon(
                    Icons.search_rounded,
                    color: enabled
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
                    size: 20,
                  ),
                  filled: true,
                  fillColor: fillColor,
                  errorText: fieldState.errorText,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: hasError
                          ? colorScheme.error
                          : colorScheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: hasError
                          ? colorScheme.error
                          : colorScheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                ),
                child: Text(
                  display ?? hint,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: display != null
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                    fontWeight:
                        display != null ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SearchableSelectorDialog extends StatefulWidget {
  final String title;
  final List<dynamic> items;
  final String? selectedCode;

  const _SearchableSelectorDialog({
    required this.title,
    required this.items,
    required this.selectedCode,
  });

  @override
  State<_SearchableSelectorDialog> createState() =>
      _SearchableSelectorDialogState();
}

class _SearchableSelectorDialogState extends State<_SearchableSelectorDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  late List<dynamic> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = widget.items;
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }

  void _onSearchChanged() {
    final q = _normalize(_searchCtrl.text.trim());
    setState(() {
      if (q.isEmpty) {
        _filtered = widget.items;
      } else {
        _filtered = widget.items.where((item) {
          final codigo = _normalize(item['codigo'] ?? '');
          final nombre = _normalize(item['nombre'] ?? '');
          return codigo.contains(q) || nombre.contains(q);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 470,
        height: 540,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Seleccionar ${widget.title}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                ),
                decoration: InputDecoration(
                  hintText: 'Buscar por código o nombre...',
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: isDark
                      ? colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.45)
                      : colorScheme.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: colorScheme.primary, width: 1.6),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(
                      child: Text(
                        'Sin resultados',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color:
                            colorScheme.outlineVariant.withValues(alpha: 0.35),
                      ),
                      itemBuilder: (context, index) {
                        final item = _filtered[index];
                        final codigo = item['codigo'] ?? '';
                        final nombre = item['nombre'] ?? '';
                        final isSelected = codigo == widget.selectedCode;

                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          selected: isSelected,
                          selectedTileColor:
                              colorScheme.primary.withValues(alpha: 0.12),
                          onTap: () => Navigator.pop(context, codigo),
                          leading: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.surfaceContainerHighest
                                      .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              codigo,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                              ),
                            ),
                          ),
                          title: Text(
                            nombre,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          trailing: isSelected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: colorScheme.primary,
                                  size: 20,
                                )
                              : null,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}