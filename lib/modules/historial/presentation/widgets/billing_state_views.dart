import 'package:flutter/material.dart';

import 'package:frenzos/core/widgets/app_buttons.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';

/// Empty state placeholder for billing history lists.
class BillingEmptyState extends StatelessWidget {
  const BillingEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.receipt_long_outlined,
    this.onResetFilters,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onResetFilters;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (onResetFilters != null) ...[
                const SizedBox(height: 12),
                AppSecondaryButton(
                  label: 'Limpiar filtros',
                  icon: Icons.filter_alt_off_outlined,
                  onPressed: onResetFilters,
                  compact: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Error state view with retry action for billing history.
class BillingErrorState extends StatelessWidget {
  const BillingErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.errorContainer.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_off_rounded,
                  size: 28,
                  color: colors.error,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'No se pudo cargar el historial.',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              AppPrimaryButton(
                label: 'Reintentar',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
                compact: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Skeleton loading placeholder for [DailyBookView].
class DailyBookLoading extends StatelessWidget {
  const DailyBookLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cargando historial',
      child: StaggeredSkeletonList(
        itemCount: 6,
        spacing: 10,
        itemBuilder: (context, index) => SkeletonInvoiceCard(
          index: index,
          wrapShimmer: false,
          animate: false,
        ),
      ),
    );
  }
}
