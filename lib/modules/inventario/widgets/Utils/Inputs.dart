import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class InputUtils {
  static Widget buildTextField({
    required TextEditingController controller,
    required String label,
    FocusNode? focusNode, // Nuevo
    TextInputAction? textInputAction, // Nuevo
    void Function(String)? onFieldSubmitted, // Nuevo
    String? hintText,
    IconData? prefixIcon,
    Color iconColor = Colors.blue,
    bool isRequired = false,
    String? errorText,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int? maxLength,
    void Function(String)? onChanged,
    bool enabled = true,
    bool showClearButton = true,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? prefixText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildLabel(label, isRequired),
        const SizedBox(height: 8),
        // Usamos AnimatedContainer para que el cambio de color de error sea fluido
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: errorText != null ? Colors.red : Colors.grey[300]!,
              width: 2,
            ),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode, // Asignación del nodo
            textInputAction: textInputAction, // Asignación de la acción (Next/Done)
            onSubmitted: onFieldSubmitted, // Acción al presionar Enter
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            maxLength: maxLength,
            onChanged: onChanged,
            enabled: enabled,
            textCapitalization: textCapitalization,
            style: const TextStyle(fontSize: 16),
            decoration: InputDecoration(
              hintText: hintText,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, color: iconColor)
                  : null,
              prefixText: prefixText,
              // Mejora: El botón de borrar solo aparece si hay texto y está enfocado
              suffixIcon: controller.text.isNotEmpty && showClearButton && enabled
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        controller.clear();
                        if (onChanged != null) onChanged("");
                      },
                    )
                  : null,
              counterText: "",
            ),
          ),
        ),
        if (errorText != null) _buildErrorText(errorText),
      ],
    );
  }

  static Widget buildNumberField({
    required TextEditingController controller,
    required String label,
    required Color primaryColor,
    FocusNode? focusNode, // Nuevo
    TextInputAction? textInputAction, // Nuevo
    void Function(String)? onFieldSubmitted, // Nuevo
    String hintText = '0.00',
    IconData icon = Icons.attach_money,
    bool isRequired = false,
    String? errorText,
    void Function(String)? onChanged,
  }) {
    return buildTextField(
      controller: controller,
      label: label,
      focusNode: focusNode,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      hintText: hintText,
      prefixIcon: icon,
      iconColor: primaryColor,
      isRequired: isRequired,
      errorText: errorText,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      prefixText: '\$ ',
      onChanged: onChanged,
    );
  }

  // Los métodos buildLabel y _buildErrorText se mantienen igual...
  static Widget buildLabel(String text, bool isRequired) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: text,
            style: GoogleFonts.raleway(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.grey[800],
            ),
          ),
          if (isRequired)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  static Widget _buildErrorText(String errorText) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 8),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 16),
          const SizedBox(width: 6),
          Text(
            errorText,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}