import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:frenzos/core/theme/SandriTheme.dart';

enum AppThemePreset {
  sandri(
    label: 'Frenzos',
    icon: Icons.storefront_rounded,
    brightness: Brightness.light,
    sidebarBg: Color(0xFF0A1D3B),
    sidebarCardBg: Color(0xFF132E59),
    activeTabStart: Color(0xFF0B4894),
    activeTabEnd: Color(0xFF1D6CE0),
    accentHighlight: Color(0xFFFFDE00),
    dangerColor: Color(0xFFE32227),
    workspaceBg: Color(0xFFF0F4FA),
    cardSurface: Color(0xFFFFFFFF),
    borderSubtle: Color(0xFFD6E0F0),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF52637A),
  ),
  cloudlyIndigo(
    label: 'Índigo Pro',
    icon: Icons.auto_awesome_rounded,
    brightness: Brightness.light,
    sidebarBg: Color(0xFF1A143B),
    sidebarCardBg: Color(0xFF282054),
    activeTabStart: Color(0xFF5B45E0),
    activeTabEnd: Color(0xFF7C69EF),
    accentHighlight: Color(0xFFA78BFA),
    dangerColor: Color(0xFFEF4444),
    workspaceBg: Color(0xFFF3F3FA),
    cardSurface: Color(0xFFFFFFFF),
    borderSubtle: Color(0xFFE0E0F0),
    textPrimary: Color(0xFF18181B),
    textSecondary: Color(0xFF6B6B80),
  ),
  darkNight(
    label: 'Noche POS',
    icon: Icons.dark_mode_rounded,
    brightness: Brightness.dark,
    sidebarBg: Color(0xFF090D16),
    sidebarCardBg: Color(0xFF131B2E),
    activeTabStart: Color(0xFF0B4894),
    activeTabEnd: Color(0xFF2563EB),
    accentHighlight: Color(0xFFFFDE00),
    dangerColor: Color(0xFFF87171),
    workspaceBg: Color(0xFF111827),
    cardSurface: Color(0xFF1F2937),
    borderSubtle: Color(0xFF374151),
    textPrimary: Color(0xFFF9FAFB),
    textSecondary: Color(0xFF9CA3AF),
  ),
  emeraldPos(
    label: 'Esmeralda',
    icon: Icons.eco_rounded,
    brightness: Brightness.light,
    sidebarBg: Color(0xFF042F2E),
    sidebarCardBg: Color(0xFF0D4442),
    activeTabStart: Color(0xFF059669),
    activeTabEnd: Color(0xFF10B981),
    accentHighlight: Color(0xFF6EE7B7),
    dangerColor: Color(0xFFE11D48),
    workspaceBg: Color(0xFFECFDF5),
    cardSurface: Color(0xFFFFFFFF),
    borderSubtle: Color(0xFFC6F6D5),
    textPrimary: Color(0xFF064E3B),
    textSecondary: Color(0xFF3B6E5C),
  ),
  royalBurgundy(
    label: 'Borgoña Real',
    icon: Icons.diamond_outlined,
    brightness: Brightness.light,
    sidebarBg: Color(0xFF2B0B14),
    sidebarCardBg: Color(0xFF421220),
    activeTabStart: Color(0xFF9F1239),
    activeTabEnd: Color(0xFFE11D48),
    accentHighlight: Color(0xFFFDE047),
    dangerColor: Color(0xFFDC2626),
    workspaceBg: Color(0xFFFBF3F5),
    cardSurface: Color(0xFFFFFFFF),
    borderSubtle: Color(0xFFF3D5DC),
    textPrimary: Color(0xFF290D15),
    textSecondary: Color(0xFF734954),
  ),
  slateGraphite(
    label: 'Grafito Pizarra',
    icon: Icons.contrast_rounded,
    brightness: Brightness.dark,
    sidebarBg: Color(0xFF141416),
    sidebarCardBg: Color(0xFF222226),
    activeTabStart: Color(0xFFD97706),
    activeTabEnd: Color(0xFFF59E0B),
    accentHighlight: Color(0xFFFCD34D),
    dangerColor: Color(0xFFEF4444),
    workspaceBg: Color(0xFF1C1C1F),
    cardSurface: Color(0xFF27272B),
    borderSubtle: Color(0xFF3F3F46),
    textPrimary: Color(0xFFFAFAFA),
    textSecondary: Color(0xFFA1A1AA),
  );

  const AppThemePreset({
    required this.label,
    required this.icon,
    required this.brightness,
    required this.sidebarBg,
    required this.sidebarCardBg,
    required this.activeTabStart,
    required this.activeTabEnd,
    required this.accentHighlight,
    required this.dangerColor,
    required this.workspaceBg,
    required this.cardSurface,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
  });

  final String label;
  final IconData icon;
  final Brightness brightness;
  final Color sidebarBg;
  final Color sidebarCardBg;
  final Color activeTabStart;
  final Color activeTabEnd;
  final Color accentHighlight;
  final Color dangerColor;
  final Color workspaceBg;
  final Color cardSurface;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textSecondary;
}

class ThemeController extends ChangeNotifier {
  static const _fileName = 'theme_preset.txt';

  AppThemePreset _current = AppThemePreset.sandri;
  AppThemePreset get current => _current;

  Color? _parseHex(dynamic value) {
    if (value is! String) return null;
    final hex = value.trim().replaceFirst('#', '');
    if (hex.length != 6 && hex.length != 8) return null;
    final parsed = int.tryParse(hex, radix: 16);
    if (parsed == null) return null;
    return Color(hex.length == 6 ? (0xFF000000 | parsed) : parsed);
  }

  Map<String, dynamic>? _empresaColores;

  void applyEmpresaColores(Map<String, dynamic>? colores) {
    _empresaColores = colores;
    notifyListeners();
  }

  void clearEmpresaColores() {
    if (_empresaColores == null) return;
    _empresaColores = null;
    notifyListeners();
  }

  ThemeData buildNeutralTheme([ThemeData? base]) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF334155),
      brightness: Brightness.light,
      surface: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFF8FAFC),
    );
    return sandriTheme(base: base, scheme: scheme);
  }

  ThemeData buildThemeData([ThemeData? base]) {
    final isDark = _current.brightness == Brightness.dark;
    final primario = _parseHex(_empresaColores?['primario']) ?? _current.activeTabStart;
    final acento = _parseHex(_empresaColores?['acento']) ?? _current.accentHighlight;
    final fondo = isDark
        ? _current.cardSurface
        : (_parseHex(_empresaColores?['fondo']) ?? _current.cardSurface);
    final texto = isDark
        ? _current.textPrimary
        : (_parseHex(_empresaColores?['texto']) ?? _current.textPrimary);
    final containerBg = _current.workspaceBg;
    final scheme = ColorScheme.fromSeed(
      seedColor: primario,
      brightness: _current.brightness,
      error: _current.dangerColor,
      onSurface: texto,
      onSurfaceVariant: _current.textSecondary,
      outline: _current.borderSubtle,
      outlineVariant: _current.borderSubtle,
      tertiary: acento,
      surface: fondo,
      surfaceContainerLowest: fondo,
      surfaceContainerLow: containerBg,
      surfaceContainer: containerBg,
      surfaceContainerHigh: Color.lerp(containerBg, fondo, 0.5) ?? containerBg,
      surfaceContainerHighest: Color.lerp(containerBg, _current.borderSubtle, 0.45) ?? containerBg,
    );
    return sandriTheme(base: base, scheme: scheme);
  }

  Future<File?> _storageFile() async {
    if (kIsWeb) return null;
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, _fileName));
  }

  Future<void> load() async {
    try {
      final file = await _storageFile();
      if (file == null || !await file.exists()) return;
      final saved = (await file.readAsString()).trim();
      if (saved.isEmpty) return;
      final match = AppThemePreset.values.where((e) => e.name == saved);
      if (match.isNotEmpty && match.first != _current) {
        _current = match.first;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setPreset(AppThemePreset preset) async {
    if (_current != preset) {
      _current = preset;
      notifyListeners();
    }
    try {
      final file = await _storageFile();
      if (file != null) {
        await file.writeAsString(preset.name, flush: true);
      }
    } catch (_) {}
  }
}
