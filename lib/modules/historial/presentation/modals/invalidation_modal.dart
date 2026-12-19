import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:frenzos/modules/historial/presentation/modals/document_detail_modal.dart';
import 'package:frenzos/modules/historial/presentation/modals/fiscal_dialog_shell.dart';

class InvalidationModal extends StatefulWidget {
  const InvalidationModal({
    super.key,
    required this.tipoLabel,
    required this.numeroControl,
    required this.clienteNombre,
    required this.total,
    required this.uuid,
    required this.onConfirm,
    this.fecha,
  });

  final String tipoLabel;
  final String numeroControl;
  final String clienteNombre;
  final double total;
  final String uuid;
  final Object? fecha;
  final Future<String?> Function(
    String codigoGeneracion,
    String motivo,
    String responsable,
    String docResponsable,
  )
  onConfirm;

  @override
  State<InvalidationModal> createState() => _InvalidationModalState();
}

class _InvalidationModalState extends State<InvalidationModal> {
  final _form = GlobalKey<FormState>();
  final _motivo = TextEditingController();
  final _responsable = TextEditingController();
  final _documento = TextEditingController();
  String _tipo = '2';
  bool _submitting = false;
  String? _submitError;

  static const _motivos = {
    '1': 'Error en la información del DTE',
    '2': 'Rescindir de la operación realizada',
    '3': 'Otro motivo',
  };

  @override
  void dispose() {
    _motivo.dispose();
    _responsable.dispose();
    _documento.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (_submitting) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    final motivo = _tipo == '3' ? _motivo.text.trim() : _motivos[_tipo]!;

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      final error = await widget.onConfirm(
        widget.uuid,
        '(0$_tipo) ${motivo.toUpperCase()}',
        _responsable.text.trim().toUpperCase(),
        _documento.text.trim(),
      );
      if (!mounted) return;
      if (error == null) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _submitting = false;
          _submitError = error;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = 'Error de conexión: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reasons = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Motivo',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Column(
          children: [
            for (final option in _motivos.entries)
              _ReasonOptionCard(
                label: option.value,
                selected: _tipo == option.key,
                onTap: () {
                  setState(() => _tipo = option.key);
                  if (option.key != '3') _motivo.clear();
                },
              ),
          ],
        ),
        if (_tipo == '3') ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: _motivo,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Detalle del motivo',
            ),
            validator: (value) => (value?.trim().length ?? 0) < 5
                ? 'Escribe al menos 5 caracteres.'
                : null,
          ),
        ],
      ],
    );
    final signer = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Persona responsable',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _responsable,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Nombre completo'),
          validator: (value) => (value?.trim().length ?? 0) < 3
              ? 'Escribe el nombre del responsable.'
              : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _documento,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(14),
          ],
          decoration: const InputDecoration(
            labelText: 'DUI o NIT',
            helperText: '9 o 14 dígitos',
          ),
          validator: (value) => const {9, 14}.contains(value?.length)
              ? null
              : 'Ingresa un DUI o NIT válido.',
        ),
      ],
    );
    final notice = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: Color(0xFFDC2626),
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 8),
        Flexible(
          child: Text(
            'Se enviará la invalidación a Hacienda.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
    final actions = FiscalActions(
      cancel: () => Navigator.pop(context),
      confirm: _confirmar,
      label: 'Confirmar invalidación',
      destructive: true,
      loading: _submitting,
      loadingLabel: 'Invalidando...',
    );

    return PopScope(
      canPop: !_submitting,
      child: FiscalDialog(
      title: 'Anular documento · ${widget.tipoLabel}',
      subtitle: 'Invalidación en Hacienda · ${widget.numeroControl}',
      icon: Icons.block_outlined,
      maxWidth: 900,
      canClose: !_submitting,
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 640;

              final leftInfo = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFFDC2626),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'DOCUMENTO A INVALIDAR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text(
                    widget.clienteNombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '${widget.tipoLabel} · ${widget.numeroControl}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );

              final rightInfo = Column(
                crossAxisAlignment: constraints.maxWidth >= 420
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Text(
                    documentCurrency.format(widget.total),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (widget.fecha != null &&
                      documentDate(widget.fecha) != '—')
                    Text(
                      'Emitido: ${documentDate(widget.fecha)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              );

              final docSummary = constraints.maxWidth >= 420
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: leftInfo),
                        const SizedBox(width: 16),
                        rightInfo,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        leftInfo,
                        const SizedBox(height: 10),
                        rightInfo,
                      ],
                    );

              final signerSection = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  signer,
                  const SizedBox(height: 14),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: Color(0xFFD97706),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'La invalidación se transmitirá al Ministerio de Hacienda y es irreversible.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  docSummary,
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                  if (twoColumns)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: reasons),
                          VerticalDivider(
                            width: 32,
                            thickness: 1,
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          Expanded(child: signerSection),
                        ],
                      ),
                    )
                  else ...[
                    reasons,
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                    ),
                    signerSection,
                  ],
                ],
              );
            },
          ),
        ),
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_submitError != null) ...[
            FiscalErrorBanner(message: _submitError!),
            const SizedBox(height: 12),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 460) {
                return Row(
                  children: [
                    Expanded(child: notice),
                    const SizedBox(width: 12),
                    actions,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  notice,
                  const SizedBox(height: 12),
                  actions,
                ],
              );
            },
          ),
        ],
      ),
    ),
    );
  }
}

class _ReasonOptionCard extends StatelessWidget {
  const _ReasonOptionCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? const Color(0xFF09090B) : Colors.white,
                border: Border.all(
                  color: selected
                      ? const Color(0xFF09090B)
                      : const Color(0xFFD1D5DB),
                  width: 1.5,
                ),
              ),
              child: selected
                  ? const Center(
                      child: SizedBox(
                        width: 6,
                        height: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    )
                  : null,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
