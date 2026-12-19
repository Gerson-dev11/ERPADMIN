import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:flutter/material.dart';

class ModalUtils {
  
  /// Muestra un diálogo de confirmación (Sí/No) con estilo Soft UI.
  static Future<bool> showConfirmation({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'ACEPTAR',
    String cancelText = 'CANCELAR',
    bool isDestructive = false, 
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // Obliga a elegir una opción
      builder: (context) => _SoftDialogLayout(
        title: title,
        message: message,
        icon: isDestructive ? Icons.warning_amber_rounded : Icons.help_outline_rounded,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: Text(cancelText, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDestructive
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
              foregroundColor: isDestructive
                  ? Theme.of(context).colorScheme.onError
                  : Theme.of(context).colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(confirmText, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Diálogo de Éxito (Verde)
  static void showSuccess(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => _SoftDialogLayout(
        title: title,
        message: message,
        icon: Icons.check_circle_outline_rounded,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: Colors.green,
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
            child: const Text('ENTENDIDO'),
          ),
        ],
      ),
    );
  }

  /// Diálogo de Error (Rojo)
  static void showError(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => _SoftDialogLayout(
        title: title,
        message: message,
        icon: Icons.error_outline_rounded,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
            child: const Text('CERRAR'),
          ),
        ],
      ),
    );
  }

  /// Diálogo de Información (Azul)
  static void showInfo(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => _SoftDialogLayout(
        title: title,
        message: message,
        icon: Icons.info_outline_rounded,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: Colors.blue,
              textStyle: const TextStyle(fontWeight: FontWeight.bold),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

// --- LAYOUT PRIVADO REUTILIZABLE ---
class _SoftDialogLayout extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final List<Widget> actions;

  const _SoftDialogLayout({
    required this.title,
    required this.message,
    required this.icon,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return WorkDialog(
      width: 440,
      title: title,
      icon: icon,
      body: Text(message),
      actions: actions,
    );
  }
}
