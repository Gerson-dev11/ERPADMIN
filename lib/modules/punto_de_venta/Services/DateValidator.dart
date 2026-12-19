// lib/Frontend/Modules/Facturas/Services/DateValidator.dart
import 'dart:io';

class DateValidator {
  // Validar que la fecha/hora no supere las 24 horas
  static bool validate24HourWindow(String fecha, String hora) {
    try {
      // Parsear fecha/hora ingresada
      final ventaDateTime = DateTime.parse('${fecha}T$hora');
      final ahora = DateTime.now();
      
      // Calcular diferencia en horas
      final diferencia = ahora.difference(ventaDateTime).inHours;
      
      // Validar que no sea mayor a 24 horas ni negativa (futuro)
      return diferencia >= 0 && diferencia <= 24;
    } catch (e) {
      return false;
    }
  }
  
  // Obtener tiempo restante para enviar a Hacienda
  static String getTimeRemaining(String fecha, String hora) {
    try {
      final ventaDateTime = DateTime.parse('${fecha}T$hora');
      final limiteDateTime = ventaDateTime.add(const Duration(hours: 24));
      final ahora = DateTime.now();
      final diferencia = limiteDateTime.difference(ahora);
      
      if (diferencia.isNegative) {
        return 'TIEMPO EXCEDIDO';
      }
      
      final horas = diferencia.inHours;
      final minutos = diferencia.inMinutes % 60;
      
      if (horas > 0) {
        return '$horas hora${horas > 1 ? 's' : ''} $minutos min';
      } else {
        return '$minutos minutos';
      }
    } catch (e) {
      return 'ERROR EN CÁLCULO';
    }
  }
  
  // Verificar si ya pasaron las 24 horas
  static bool isTimeExpired(String fecha, String hora) {
    try {
      final ventaDateTime = DateTime.parse('${fecha}T$hora');
      final limiteDateTime = ventaDateTime.add(const Duration(hours: 24));
      return DateTime.now().isAfter(limiteDateTime);
    } catch (e) {
      return true; // Por seguridad, asumir expirado
    }
  }
}

// Servicio para verificar conexión a internet
class NetworkService {
  static Future<bool> checkInternetConnection() async {
    try {
      // Intentar hacer una petición HTTP simple
      final response = await HttpClient()
          .getUrl(Uri.parse('https://www.google.com'))
          .timeout(const Duration(seconds: 5));
      await response.close();
      return true;
    } catch (_) {
      return false;
    }
  }
}