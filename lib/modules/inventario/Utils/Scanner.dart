// lib/Frontend/Modules/Inventario/Utils/ScannerUtils.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ScannerUtils {
  // Variables para manejar el scanner
  String buffer = '';
  DateTime? lastKeyTime;
  final int threshold = 50; // ms entre teclas
  bool isScanning = false;
  Timer? idleTimer;
  
  // Configuración del scanner
  final int scanDelay = 100;
  final int requiredLength = 13;
  
  void reset() {
    buffer = '';
    isScanning = false;
    lastKeyTime = null;
    idleTimer?.cancel();
  }
  
  void dispose() {
    idleTimer?.cancel();
  }
  
  bool processKeyEvent(KeyEvent event, FocusNode searchFocusNode) {
    if (searchFocusNode.hasFocus) return false;
    if (event is! KeyDownEvent) return false;
    
    final character = event.character;
    if (character == null || character.isEmpty) return false;
    
    final now = DateTime.now();
    final isFast = lastKeyTime == null || 
        now.difference(lastKeyTime!).inMilliseconds < 35;
    
    if (isFast) {
      buffer += character;
      isScanning = true;
    } else {
      buffer = character;
    }
    
    lastKeyTime = now;
    
    idleTimer?.cancel();
    idleTimer = Timer(Duration(milliseconds: scanDelay), () {
      if (buffer.isNotEmpty) {
        _processBuffer();
      }
    });
    
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        character == '\n' ||
        character == '\r') {
      idleTimer?.cancel();
      _processBuffer();
    }
    
    return true;
  }
  
  void _processBuffer() {
    final cleanCode = buffer.replaceAll(RegExp(r'[^0-9]'), '');
    buffer = '';
    lastKeyTime = null;
    
    if (cleanCode.length == requiredLength) {
      isScanning = false;
      // Notificar al callback
    }
  }
  
  bool isValidEan13(String code) {
    return code.length == requiredLength && RegExp(r'^\d+$').hasMatch(code);
  }
}