// lib/Frontend/Modules/Inventario/widgets/Utils/Filters.dart
import 'package:frenzos/modules/inventario/widgets/Utils/Inputs.dart';
import 'package:flutter/material.dart';

class SelectorUtils {
  // LISTA OFICIAL: Asegúrate de que coincida con lo que esperas en la DB
  static const List<String> categories = [
    'CALZADO',
    'ROPA DE HOMBRE',
    'ROPA DE MUJER',
    'ACCESORIOS',
    'ELECTRONICA',
    'HOGAR',
    'DEPORTES',
    'ROPA INTERIOR',
  ];

  /// Dropdown de Categoría corregido para evitar errores de coincidencia
  static Widget buildCategoryDropdown({
    required String selectedCategory,
    required ValueChanged<String?> onChanged,
    required Color primaryColor,
  }) {
    // NORMALIZACIÓN: Convertimos a mayúsculas para comparar con la lista oficial
    String normalizedValue = selectedCategory.toUpperCase().trim();

    // SEGURIDAD: Si el valor no existe en la lista, usamos el primero por defecto 
    // para que la app no se detenga (evita el error que tuviste).
    if (!categories.contains(normalizedValue)) {
      normalizedValue = categories.first;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputUtils.buildLabel('Categoría', true),
        const SizedBox(height: 8),
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white,
            border: Border.all(color: Colors.grey[300]!, width: 2),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: normalizedValue,
              isExpanded: true,
              icon: Icon(Icons.keyboard_arrow_down_rounded, color: primaryColor),
              borderRadius: BorderRadius.circular(16),
              elevation: 8,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
              items: categories.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  /// Selector de Tipo de Empaque corregido (Unidades/Docena)
  static Widget buildTipoEmpaqueSelector({
    required String selectedValue,
    required ValueChanged<String> onChanged,
    required Color primaryColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputUtils.buildLabel('Empaque', true),
        const SizedBox(height: 8),
        Container(
          height: 60,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[300]!, width: 1),
          ),
          child: Row(
            children: [
              _buildCompactOption(
                label: 'Unid.',
                isSelected: selectedValue == 'UNIDAD', // Cambiado de CAJA a UNIDAD
                onTap: () => onChanged('UNIDAD'),
                primaryColor: primaryColor,
              ),
              _buildCompactOption(
                label: 'Docena',
                isSelected: selectedValue == 'DOCENA',
                onTap: () => onChanged('DOCENA'),
                primaryColor: primaryColor,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _buildCompactOption({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required Color primaryColor,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    )
                  ]
                : [],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? primaryColor : Colors.grey[600],
            ),
          ),
        ),
      ),
    );
  }
}