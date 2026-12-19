import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/modules/clientes/Modals/diccionario.dart';

class SelectorActividadModal extends StatefulWidget {
  final Function(String codigo, String descripcion) onSeleccionar;

  const SelectorActividadModal({super.key, required this.onSeleccionar});

  @override
  State<SelectorActividadModal> createState() => _SelectorActividadModalState();
}

class _SelectorActividadModalState extends State<SelectorActividadModal> {
  final TextEditingController _searchController = TextEditingController();
  List<ActividadEconomica> _resultados = [];
  int _highlightedIndex = 0;

  @override
  void initState() {
    super.initState();
    _resultados = ActividadesEconomicasData.buscar('');
    _searchController.addListener(_buscar);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _buscar() {
    setState(() {
      _resultados = ActividadesEconomicasData.buscar(_searchController.text);
      _highlightedIndex = 0;
    });
  }

  void _selectItem(ActividadEconomica actividad) {
    widget.onSeleccionar(actividad.codigo, actividad.descripcion);
    Navigator.pop(context);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || _resultados.isEmpty) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _highlightedIndex = (_highlightedIndex + 1) % _resultados.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _highlightedIndex =
            (_highlightedIndex - 1 + _resultados.length) % _resultados.length;
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (_highlightedIndex >= 0 && _highlightedIndex < _resultados.length) {
        _selectItem(_resultados[_highlightedIndex]);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final screen = MediaQuery.sizeOf(context);
    final dialogWidth = math.min(900.0, screen.width * 0.92);
    final listHeight = math.max(240.0, screen.height * 0.46);
    final headerStyle = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
      fontSize: 10.5,
    );

    return Focus(
      onKeyEvent: _handleKeyEvent,
      child: WorkDialog(
        width: dialogWidth,
        scrollBody: false,
        title: 'Buscar actividad económica',
        subtitle: 'Selecciona la actividad tributaria del catálogo',
        icon: Icons.work_outline_rounded,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              WorkSearchField(
                controller: _searchController,
                hint: 'Buscar por código o descripción...',
                onChanged: (_) {},
                onClear: () {
                  _searchController.clear();
                  _buscar();
                },
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(10),
                  ),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 96, child: Text('CÓDIGO', style: headerStyle)),
                    Expanded(
                      child: Text(
                        'DESCRIPCIÓN DE LA ACTIVIDAD',
                        style: headerStyle,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: listHeight,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(10),
                  ),
                  border: Border(
                    left: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.7),
                    ),
                    right: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.7),
                    ),
                    bottom: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                child: _resultados.isEmpty
                    ? Center(
                        child: Text(
                          'No se encontraron actividades para "${_searchController.text}".',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _resultados.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: colors.outlineVariant.withValues(alpha: 0.45),
                        ),
                        itemBuilder: (context, index) {
                          final item = _resultados[index];
                          return _ActivityRow(
                            actividad: item,
                            isHighlighted: index == _highlightedIndex,
                            onTap: () => _selectItem(item),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          Text(
            '${_resultados.length} ${_resultados.length == 1 ? 'resultado' : 'resultados'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatefulWidget {
  const _ActivityRow({
    required this.actividad,
    required this.isHighlighted,
    required this.onTap,
  });

  final ActividadEconomica actividad;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  State<_ActivityRow> createState() => _ActivityRowState();
}

class _ActivityRowState extends State<_ActivityRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active = _hovered || widget.isHighlighted;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          color: active
              ? colors.primaryContainer.withValues(alpha: 0.45)
              : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                child: Text(
                  widget.actividad.codigo,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: active ? colors.primary : colors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  widget.actividad.descripcion,
                  softWrap: true,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
