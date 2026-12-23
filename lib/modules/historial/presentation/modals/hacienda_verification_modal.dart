import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/modules/historial/presentation/modals/document_detail_modal.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class HaciendaVerificationDialog extends StatelessWidget {
  const HaciendaVerificationDialog({
    super.key,
    required this.result,
    required this.generationCode,
    this.portalUri,
    this.onViewDetail,
  });

  final Future<dynamic> result;
  final String generationCode;
  final Uri? portalUri;
  final VoidCallback? onViewDetail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return FutureBuilder<dynamic>(
      future: result,
      builder: (context, snapshot) {
        final data = snapshot.data;

        if (data == null) {
          return WorkDialog(
            width: 480,
            title: 'Verificación en Hacienda',
            icon: Icons.verified_user_outlined,
            body: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: snapshot.hasError
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: colors.errorContainer.withValues(
                                alpha: 0.65,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.error_outline_rounded,
                              size: 26,
                              color: colors.error,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No se pudo consultar el documento',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      )
                    : SkeletonShimmer(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SkeletonStaggerItem(
                              index: 0,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  SkeletonBone(width: 140, height: 14),
                                  SkeletonBone(
                                    width: 92,
                                    height: 22,
                                    borderRadius: 999,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            SkeletonStaggerItem(
                              index: 1,
                              child: const SkeletonBone(height: 13),
                            ),
                            const SizedBox(height: 8),
                            SkeletonStaggerItem(
                              index: 2,
                              child: const SkeletonBone(width: 240, height: 13),
                            ),
                            const SizedBox(height: 8),
                            SkeletonStaggerItem(
                              index: 3,
                              child: const SkeletonBone(width: 190, height: 13),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            actions: [
              if (portalUri case final uri?)
                OutlinedButton.icon(
                  onPressed: () =>
                      launchUrl(uri, mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Abrir en portal'),
                ),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Entendido'),
              ),
            ],
          );
        }

        final document = documentDetails(data['documento']);
        final summary = documentDetails(document['resumen']);
        final invalidation = data['invalidacion'];
        final invalidationMap = invalidation is Map
            ? Map<String, dynamic>.from(invalidation)
            : null;
        final invalidationDetails = <String>[
          if (invalidationMap != null) ...[
            if ((invalidationMap['codigoGeneracion'] ?? '').toString().trim().isNotEmpty)
              'Evento: ${invalidationMap['codigoGeneracion']}',
            if ((invalidationMap['fecAnula'] ?? '').toString().trim().isNotEmpty)
              'Fecha invalidación: ${invalidationMap['fecAnula']}',
            if ((invalidationMap['motivoAnulacion'] ?? invalidationMap['motivo'] ?? '')
                .toString()
                .trim()
                .isNotEmpty)
              'Motivo: ${invalidationMap['motivoAnulacion'] ?? invalidationMap['motivo']}',
            if ((invalidationMap['selloRecibido'] ?? invalidationMap['selloRecepcion'] ?? '')
                .toString()
                .trim()
                .isNotEmpty)
              'Sello: ${invalidationMap['selloRecibido'] ?? invalidationMap['selloRecepcion']}',
          ] else if (invalidation != null && invalidation.toString().trim().isNotEmpty)
            invalidation.toString().trim(),
        ];

        final rawStatus = invalidation == null
            ? documentValue(data['estadoDoc']).toUpperCase()
            : 'INVALIDADO';

        final isRejected =
            invalidation != null ||
            rawStatus.contains('RECHAZ') ||
            rawStatus.contains('ANULAD') ||
            rawStatus.contains('INVALID');

        final isApproved =
            !isRejected &&
            (rawStatus.contains('APROBAD') ||
                rawStatus.contains('PROCESAD') ||
                rawStatus.contains('ENVIAD') ||
                rawStatus.contains('TRANSMITID') ||
                rawStatus.contains('RECIBID'));

        final accent = isRejected
            ? colors.error
            : (isApproved ? const Color(0xFF087A55) : const Color(0xFFD97706));

        final headline = isRejected
            ? (invalidation != null
                  ? 'Documento invalidado'
                  : 'Documento rechazado')
            : (isApproved ? 'Documento aprobado' : 'Estado pendiente');

        final icon = isRejected
            ? Icons.gpp_bad_outlined
            : (isApproved
                  ? Icons.verified_user_outlined
                  : Icons.hourglass_top_rounded);

        final totalAmount =
            summary['totalPagar'] ??
            summary['montoTotalOperacion'] ??
            data['totalPagar'];

        final descriptionText = data['descripcionEstado']?.toString().trim();
        final observations = data['observaciones'] is List
            ? (data['observaciones'] as List)
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList()
            : const <String>[];

        return WorkDialog(
          width: 480,
          title: 'Verificación en Hacienda',
          icon: Icons.verified_user_outlined,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 6),
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: accent, size: 28),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                headline,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Resultado de verificación · Hacienda ($rawStatus)',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (totalAmount != null) ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 14),
                Text(
                  'MONTO REGISTRADO',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  NumberFormat.currency(
                    locale: 'en_US',
                    symbol: r'$',
                  ).format(double.tryParse(totalAmount.toString()) ?? 0.0),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              if ((descriptionText != null &&
                      descriptionText.isNotEmpty &&
                      descriptionText.toUpperCase() != rawStatus) ||
                  invalidationDetails.isNotEmpty ||
                  observations.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRejected ? 'Motivo / Observaciones' : 'Observaciones',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: isRejected ? colors.error : accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (descriptionText != null &&
                        descriptionText.isNotEmpty &&
                        descriptionText.toUpperCase() != rawStatus) ...[
                      const SizedBox(height: 4),
                      Text(
                        descriptionText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                    for (final detail in invalidationDetails) ...[
                      const SizedBox(height: 4),
                      Text(
                        detail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                    for (final obs in observations) ...[
                      const SizedBox(height: 4),
                      Text(
                        '• $obs',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
          actions: [
            if (portalUri case final uri?)
              OutlinedButton.icon(
                onPressed: () =>
                    launchUrl(uri, mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Abrir en portal'),
              ),
            if (onViewDetail != null)
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                  onViewDetail!();
                },
                child: const Text('Ver detalle'),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }
}
