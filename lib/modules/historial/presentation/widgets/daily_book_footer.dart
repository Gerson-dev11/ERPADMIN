import 'package:flutter/material.dart';

/// Numbered pagination footer for [DailyBookView].
class DailyBookFooter extends StatelessWidget {
  const DailyBookFooter({
    super.key,
    required this.rangeLabel,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
  });

  final String rangeLabel;
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;

  List<int> _visiblePages(int current, int total) {
    if (total <= 5) return [for (int i = 1; i <= total; i++) i];
    final start = (current - 2).clamp(1, total - 4);
    return [for (int i = 0; i < 5; i++) start + i];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveTotal = totalPages < 1 ? 1 : totalPages;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                rangeLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (effectiveTotal > 1)
                    IconButton(
                      tooltip: 'Página anterior',
                      onPressed: currentPage > 1
                          ? () => onPageChanged(currentPage - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                  for (final page in _visiblePages(currentPage, effectiveTotal))
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: InkWell(
                        onTap: page == currentPage
                            ? null
                            : () => onPageChanged(page),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: page == currentPage
                                ? theme.colorScheme.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            page.toString().padLeft(2, '0'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: page == currentPage
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: page == currentPage
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (effectiveTotal > 1)
                    IconButton(
                      tooltip: 'Página siguiente',
                      onPressed: currentPage < effectiveTotal
                          ? () => onPageChanged(currentPage + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                ],
              ),
            ],
          ),
      );
  }
}
