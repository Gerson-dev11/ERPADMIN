import 'package:flutter/material.dart';

import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';

class WorkSurface extends StatelessWidget {
  const WorkSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: SandriLayout.panelShape.copyWith(
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class WorkToolbar extends StatelessWidget {
  const WorkToolbar({
    super.key,
    required this.search,
    required this.actions,
    this.after,
  });

  final Widget search;
  final List<Widget> actions;
  final Widget? after;

  @override
  Widget build(BuildContext context) {
    return WorkSurface(
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final controls = Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: actions,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (constraints.maxWidth < SandriLayout.table) ...[
                search,
                if (actions.isNotEmpty) const SizedBox(height: 8),
                controls,
              ] else
                Row(
                  children: [
                    Expanded(child: search),
                    if (actions.isNotEmpty) const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.68,
                      ),
                      child: controls,
                    ),
                  ],
                ),
              if (after case final content?) ...[
                const SizedBox(height: AppSpacing.sm),
                content,
              ],
            ],
          );
        },
      ),
    );
  }
}

class WorkSearchField extends StatelessWidget {
  const WorkSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
    this.focusNode,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide(color: colors.outlineVariant),
    );
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: colors.surfaceContainerLow,
          border: outline,
          enabledBorder: outline,
          focusedBorder: outline.copyWith(
            borderSide: BorderSide(color: colors.primary, width: 2),
          ),
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Borrar búsqueda',
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
        ),
      ),
    );
  }
}

class WorkListRow extends StatelessWidget {
  const WorkListRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.detail,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? detail;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                if (subtitle.isNotEmpty)
                  Text(subtitle, style: theme.textTheme.bodySmall),
                if (detail case final content?) ...[
                  const SizedBox(height: 4),
                  content,
                ],
              ],
            ),
          ),
          if (trailing case final controls?) controls,
        ],
      ),
    );
  }
}
