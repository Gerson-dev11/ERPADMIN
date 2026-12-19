import 'dart:async';

import 'package:flutter/material.dart';
import 'package:frenzos/core/utils/CustomToast.dart';

class POSSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onEnterPressed;
  final List<String> categories;
  final String selectedCategory;
  final Function(String) onCategorySelected;
  final bool isListNavigationActive;
  final Function(String)? onBarcodeScanned;

  const POSSearchBar({
    super.key,
    required this.controller,
    required this.onEnterPressed,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.isListNavigationActive,
    this.onBarcodeScanned,
  });

  @override
  State<POSSearchBar> createState() => _POSSearchBarState();
}

class _POSSearchBarState extends State<POSSearchBar> {
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _barcodeTimer;
  bool _isProcessingBarcode = false;
  DateTime _lastChangeTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestSearchBarFocus();
    });
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _barcodeTimer?.cancel();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _requestSearchBarFocus() {
    if (mounted && !_searchFocusNode.hasFocus) {
      FocusScope.of(context).requestFocus(_searchFocusNode);
    }
  }

  void _onTextChanged() {
    final text = widget.controller.text;
    if (text.isEmpty) return;

    final now = DateTime.now();
    final timeSinceLastChange = now.difference(_lastChangeTime);
    _lastChangeTime = now;

    _checkForBarcode(text, timeSinceLastChange);
  }

  void _checkForBarcode(String text, Duration timeSinceLastChange) {
    _barcodeTimer?.cancel();

    final isNumericMajority = _countDigits(text) >= text.length * 0.8;
    final isFastTyping = timeSinceLastChange.inMilliseconds < 50;

    if (isNumericMajority && text.length >= 8 && isFastTyping) {
      _barcodeTimer = Timer(const Duration(milliseconds: 100), () {
        _processAsBarcode(text);
      });
    }
  }

  int _countDigits(String text) =>
      text.replaceAll(RegExp(r'[^0-9]'), '').length;

  void _processAsBarcode(String barcode) {
    if (_isProcessingBarcode) return;
    setState(() => _isProcessingBarcode = true);

    widget.controller.clear();
    widget.onBarcodeScanned?.call(barcode.trim());
    ToastService.showInfo(context, 'Código detectado: $barcode');

    Future.delayed(const Duration(milliseconds: 280), () {
      if (mounted) {
        setState(() => _isProcessingBarcode = false);
        _requestSearchBarFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.controller,
        builder: (context, val, _) {
          return TextField(
            controller: widget.controller,
            focusNode: _searchFocusNode,
            autofocus: true,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: _isProcessingBarcode
                  ? 'Procesando lectura...'
                  : 'Buscar o escanear producto (SKU, nombre o código)...',
              hintStyle: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              prefixIcon: Icon(
                _isProcessingBarcode
                    ? Icons.qr_code_scanner_rounded
                    : Icons.search_rounded,
                color: _isProcessingBarcode
                    ? const Color(0xFF10B981)
                    : colors.primary,
                size: 20,
              ),
              suffixIcon: val.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpiar',
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                      onPressed: () {
                        widget.controller.clear();
                        _requestSearchBarFocus();
                      },
                    )
                  : null,
              filled: true,
              fillColor: isDark
                  ? colors.surfaceContainerHighest.withValues(alpha: 0.45)
                  : colors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.primary, width: 1.8),
              ),
            ),
            onSubmitted: (_) {
              widget.onEnterPressed();
              _requestSearchBarFocus();
            },
          );
        },
      ),
    );
  }
}