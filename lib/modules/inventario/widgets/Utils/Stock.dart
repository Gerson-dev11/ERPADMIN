import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class QuantityUtils {
  static Widget buildQuantityInput({
    required TextEditingController controller,
    required String tipoEmpaque,
    required Color primaryColor,
    required Function(String) onTypeChanged, // Para cambiar entre CAJA/DOCENA
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- SELECTOR DE TIPO (CAJA / DOCENA) ---
        Text(
          "Unidad de Medida",
          style: GoogleFonts.raleway(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[700]),
        ),
        const SizedBox(height: 8),
        Container(
          height: 45,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              _buildOption("UNIDAD", tipoEmpaque == "UNIDAD", primaryColor, onTypeChanged),
              _buildOption("DOCENA", tipoEmpaque == "DOCENA", primaryColor, onTypeChanged),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // --- INPUT DE CANTIDAD ---
        Text(
          "Cantidad en ${tipoEmpaque.toLowerCase()}s",
          style: GoogleFonts.raleway(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey[700]),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[300]!, width: 2),
          ),
          child: Row(
            children: [
              _stepButton(Icons.remove, () {
                int val = int.tryParse(controller.text) ?? 1;
                if (val > 1) {
                  controller.text = (val - 1).toString();
                  onChanged(controller.text);
                }
              }),
              Expanded(
                child: TextField(
                  controller: controller,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  onChanged: onChanged,
                  style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(border: InputBorder.none),
                ),
              ),
              _stepButton(Icons.add, () {
                int val = int.tryParse(controller.text) ?? 0;
                controller.text = (val + 1).toString();
                onChanged(controller.text);
              }),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _buildOption(String label, bool isSelected, Color color, Function(String) onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[600],
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  static Widget _stepButton(IconData icon, VoidCallback onTap) {
    return IconButton(icon: Icon(icon, size: 20), onPressed: onTap);
  }
}