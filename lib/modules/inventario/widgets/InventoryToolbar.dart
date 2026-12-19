import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/core/widgets/sandri_dropdown_selector.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';
import 'package:provider/provider.dart';

class InventoryToolbar extends StatelessWidget {
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final String selectedCategory;
  final String selectedEmpaque;
  final List<String> categories;
  final List<String> packaging;

  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?> onEmpaqueChanged;
  final VoidCallback? onImportTap;
  final VoidCallback? onNewProductTap;
  final VoidCallback? onExportTap;
  final bool isExporting;

  const InventoryToolbar({
    super.key,
    required this.searchController,
    required this.searchFocusNode,
    required this.selectedCategory,
    required this.selectedEmpaque,
    required this.categories,
    required this.packaging,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onCategoryChanged,
    required this.onEmpaqueChanged,
    required this.onImportTap,
    required this.onNewProductTap,
    this.onExportTap,
    this.isExporting = false,
  });

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ProductoViewModel>();
    final colors = Theme.of(context).colorScheme;

    return WorkToolbar(
      search: WorkSearchField(
        controller: searchController,
        focusNode: searchFocusNode,
        hint: 'Buscar producto por nombre o SKU…',
        onChanged: onSearchChanged,
        onClear: onClearSearch,
      ),
      actions: [
        if (onImportTap != null)
          OutlinedButton.icon(
            onPressed: onImportTap,
            icon: const Icon(Icons.file_upload_outlined, size: 18),
            label: const Text('Importar'),
          ),
        if (onExportTap != null)
          OutlinedButton.icon(
            onPressed: isExporting ? null : onExportTap,
            icon: const Icon(Icons.download_outlined, size: 18),
            label: Text(isExporting ? 'Exportando…' : 'Exportar'),
          ),
        if (onNewProductTap != null)
          FilledButton.icon(
            onPressed: onNewProductTap,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Nuevo producto'),
          ),
      ],
      after: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (categories.isNotEmpty)
            SizedBox(
              width: 210,
              child: SandriDropdownSelector<String>(
                height: 38,
                radius: 10,
                leadingIcon: Icons.category_outlined,
                selectedValue: categories.contains(selectedCategory)
                    ? selectedCategory
                    : categories.first,
                options: [
                  for (final category in categories.toSet())
                    SandriDropdownOption(
                      value: category,
                      label: category == 'TODAS'
                          ? 'Todas las categorías'
                          : category,
                    ),
                ],
                onSelected: (v) => onCategoryChanged(v),
              ),
            ),
          SizedBox(
            width: 185,
            child: SandriDropdownSelector<String>(
              height: 38,
              radius: 10,
              leadingIcon: Icons.inventory_2_outlined,
              selectedValue: selectedEmpaque,
              options: [
                const SandriDropdownOption(
                  value: 'TODOS',
                  label: 'Todas las unidades',
                ),
                for (final type in packaging.where((type) => type != 'TODOS'))
                  SandriDropdownOption(
                    value: type,
                    label: type == 'UNIDAD'
                        ? 'Unidad'
                        : type == 'DOCENA'
                        ? 'Docena'
                        : type,
                  ),
              ],
              onSelected: (v) => onEmpaqueChanged(v),
            ),
          ),
          if (model.totalItems > 0)
            AppStatusBadge(
              label: '${model.totalItems} productos',
              color: colors.primary,
            ),
        ],
      ),
    );
  }
}
