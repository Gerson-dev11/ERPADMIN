import 'package:flutter/material.dart';

import 'package:frenzos/core/constants/AppConstants.dart';

abstract final class SandriLayout {
  static const double compact = 560;
  static const double table = 760;
  static const double control = 44;
  static const double radius = 12;
  static const double panelRadius = 16;
  static const double dialogWidth = 680;

  // Sidebar & navigation tokens
  static const double sidebarExpandedWidth = 256;
  static const double sidebarCollapsedWidth = 78;
  static const double sidebarItemHeight = 48;
  static const double sidebarItemVerticalPadding = 3;
  static const double sidebarActiveRadius = 24;

  // Shared colors for sidebar & charts
  static const Color sidebarBackground = Color(0xFF0D1C36);
  static const Color sidebarInactiveText = Color(0xFFC5D0E0);
  static const Color sidebarActiveSurface = Color(0xFFF0F3F9);
  static const Color brandPrimary = Color(0xFF12589D);

  // Shared animation durations
  static const Duration sidebarIndicatorDuration = Duration(milliseconds: 350);
  static const Duration sidebarCollapseDuration = Duration(milliseconds: 320);
  static const Duration chartLineDuration = Duration(milliseconds: 1100);
  static const Duration chartBarDuration = Duration(milliseconds: 950);
  static const Duration chartSwitchDuration = Duration(milliseconds: 320);

  static const panelShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(panelRadius)),
  );
}

ThemeData sandriTheme({ThemeData? base, ColorScheme? scheme}) {
  final colors =
      scheme ??
      ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface,
        surfaceContainerLow: AppColors.background,
        error: AppColors.error,
      );
  final source = base ?? ThemeData(brightness: colors.brightness, useMaterial3: true);
  const controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(SandriLayout.radius)),
  );
  final outline = OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(SandriLayout.radius)),
    borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
  );
  return source.copyWith(
    brightness: colors.brightness,
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surfaceContainerLow,
    iconTheme: IconThemeData(color: colors.onSurfaceVariant),
    textTheme: source.textTheme.apply(
      bodyColor: colors.onSurface,
      displayColor: colors.onSurface,
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: SandriLayout.panelShape.copyWith(
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.65)),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),
    dialogTheme: DialogThemeData(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: source.textTheme.titleLarge?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: source.textTheme.bodyMedium?.copyWith(
        color: colors.onSurface,
      ),
      elevation: 4,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dataTableTheme: DataTableThemeData(
      headingRowColor: WidgetStatePropertyAll(colors.surfaceContainerLow),
      dataRowColor: WidgetStatePropertyAll(colors.surface),
      dividerThickness: 1,
      headingTextStyle: source.textTheme.labelLarge?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w700,
      ),
      dataTextStyle: source.textTheme.bodyMedium?.copyWith(
        color: colors.onSurface,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: colors.surface,
      surfaceTintColor: Colors.transparent,
      textStyle: source.textTheme.bodyMedium?.copyWith(color: colors.onSurface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: colors.surfaceContainerLow,
      selectedColor: colors.primaryContainer,
      side: BorderSide(color: colors.outlineVariant),
      labelStyle: TextStyle(color: colors.onSurface, fontSize: 12.5),
      secondaryLabelStyle: TextStyle(color: colors.onPrimaryContainer, fontSize: 12.5),
    ),
    listTileTheme: ListTileThemeData(
      textColor: colors.onSurface,
      iconColor: colors.onSurfaceVariant,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.onPrimaryContainer;
          return colors.onSurface;
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.primaryContainer;
          return colors.surface;
        }),
        side: WidgetStatePropertyAll(BorderSide(color: colors.outlineVariant)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      labelStyle: TextStyle(color: colors.onSurfaceVariant),
      hintStyle: TextStyle(color: colors.onSurfaceVariant.withValues(alpha: 0.75)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, SandriLayout.control),
        shape: controlShape,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.onSurface,
        minimumSize: const Size(0, SandriLayout.control),
        shape: controlShape,
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.primary,
        minimumSize: const Size(0, SandriLayout.control),
        shape: controlShape,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: colors.inverseSurface,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: TextStyle(color: colors.onInverseSurface, fontSize: 12),
    ),
  );
}
