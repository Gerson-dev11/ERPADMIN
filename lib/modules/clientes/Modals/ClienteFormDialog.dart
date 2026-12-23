import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:frenzos/core/constants/AppConstants.dart';
import 'package:frenzos/core/theme/SandriTheme.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:frenzos/modules/clientes/ViwModel/ViewModel.dart';
import 'package:frenzos/modules/clientes/widgets/SearchableSelectorField.dart';
import 'package:frenzos/modules/clientes/Modals/catalogos_direccion.dart';
import 'package:frenzos/modules/clientes/Modals/selecteActividad.dart';

class ClienteFormDialog extends StatefulWidget {
  const ClienteFormDialog({
    super.key,
    this.initial,
    this.document,
    required this.onSaved,
  });

  final ClienteModel? initial;
  final String? document;
  final ValueChanged<ClienteModel> onSaved;

  @override
  State<ClienteFormDialog> createState() => _ClienteFormDialogState();
}

class _ClienteFormDialogState extends State<ClienteFormDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _dui;
  late final TextEditingController _nit;
  late final TextEditingController _nrc;
  late final TextEditingController _activity;
  late final TextEditingController _activityName;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _address;
  String? _department;
  String? _municipality;
  String? _district;
  bool _fiscal = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final client = widget.initial;
    final document = (widget.document ?? '').replaceAll(RegExp(r'\D'), '');
    _name = TextEditingController(text: client?.nombre);
    _nit = TextEditingController(
      text: client == null
          ? (document.length == 14 ? document : '')
          : client.nit.replaceAll(RegExp(r'\D'), ''),
    );
    _dui = TextEditingController(
      text: client == null
          ? (document.length == 9 ? document : '')
          : (client.dui ?? '').replaceAll(RegExp(r'\D'), ''),
    );
    _nrc = TextEditingController(text: client?.nrc);
    _activity = TextEditingController(text: client?.codActividad);
    _activityName = TextEditingController(text: client?.descActividad);
    _phone = TextEditingController(text: client?.telefono);
    _email = TextEditingController(text: client?.email);
    _address = TextEditingController(
      text: client?.complemento ?? client?.direccion,
    );
    _department = client?.departamento;
    _municipality = client?.municipio;
    _district = client?.distrito;
    _fiscal = const {
      'CREDITO FISCAL',
      'JURIDICO',
      'CONTRIBUYENTE',
    }.contains(client?.tipoCliente.trim().toUpperCase());
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _dui,
      _nit,
      _nrc,
      _activity,
      _activityName,
      _phone,
      _email,
      _address,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final duiDigits = _dui.text.replaceAll(RegExp(r'\D'), '');
    final nitDigits = _nit.text.replaceAll(RegExp(r'\D'), '');
    if (duiDigits.isEmpty && nitDigits.isEmpty) {
      setState(() {
        _error = 'Debes ingresar al menos el DUI o el NIT del cliente.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final client = ClienteModel(
      id: widget.initial?.id,
      nombre: _name.text.trim().toUpperCase(),
      tipoCliente: _fiscal ? 'CREDITO FISCAL' : 'NATURAL',
      dui: duiDigits,
      nit: nitDigits,
      nrc: _fiscal ? _nrc.text.trim() : null,
      codActividad: _fiscal ? _activity.text.trim() : null,
      descActividad: _fiscal ? _activityName.text.trim().toUpperCase() : null,
      nombreComercial: widget.initial?.nombreComercial,
      telefono: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      email: _email.text.trim().isEmpty
          ? null
          : _email.text.trim().toLowerCase(),
      departamento: _department,
      municipio: _municipality,
      distrito: _district,
      complemento: _address.text.trim(),
      direccion: _address.text.trim(),
    );
    final viewModel = context.read<ClientesViewModel>();
    final saved = widget.initial == null
        ? await viewModel.crearCliente(client)
        : await viewModel.actualizarCliente(client);
    if (!mounted) return;
    if (!saved) {
      setState(() {
        _error = viewModel.lastError ?? 'No se pudo guardar el cliente.';
        _busy = false;
      });
      return;
    }
    ToastService.showSuccess(context, 'Cliente guardado');
    Navigator.pop(context);
    widget.onSaved(client);
  }

  void _chooseActivity() {
    showDialog<void>(
      context: context,
      builder: (_) => SelectorActividadModal(
        onSeleccionar: (code, description) {
          _activity.text = code;
          _activityName.text = description;
        },
      ),
    );
  }

  Widget _readOnlyCodeField(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Código',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        ExcludeFocus(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _activity,
            builder: (context, val, _) {
              final code = val.text.trim();
              return Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        code.isEmpty ? '—' : code,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: code.isEmpty
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 15,
                      color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Automático',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = true,
    int? digits,
    int lines = 1,
    String? Function(String)? validate,
    VoidCallback? onTap,
    IconData? icon,
    TextInputType? keyboard,
    String? hint,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          enabled: !_busy,
          readOnly: onTap != null,
          onTap: onTap,
          maxLength: digits,
          maxLines: lines,
          keyboardType: digits == null ? keyboard : TextInputType.number,
          inputFormatters: digits == null
              ? null
              : [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: hint ?? label,
            counterText: '',
            suffixIcon: icon == null ? null : Icon(icon),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
          validator: (raw) {
            final value = raw?.trim() ?? '';
            if (value.isEmpty) return required ? 'Campo requerido' : null;
            return validate?.call(value);
          },
        ),
      ],
    );
  }

  Widget _panel(
    BuildContext context, {
    required List<Widget> children,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.75),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    Color accent,
  ) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 17, color: accent),
        const SizedBox(width: 7),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: accent,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final updating = widget.initial != null;
    final colors = Theme.of(context).colorScheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final dialogWidth = math.min(1180.0, screenWidth * 0.92);
    final activeAccent = _fiscal ? const Color(0xFF087A55) : colors.primary;

    final identificationFields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          context,
          'Identificación',
          Icons.badge_outlined,
          activeAccent,
        ),
        const SizedBox(height: 10),
        _field(
          _name,
          _fiscal ? 'Nombre o razón social' : 'Nombre completo',
          hint: 'Nombre del cliente',
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _field(
                _dui,
                'DUI (opcional si ingresa NIT)',
                required: false,
                digits: 9,
                hint: '00000000-0',
                validate: (value) {
                  if (value.isEmpty) return null;
                  return value.length == 9
                      ? null
                      : 'El DUI debe tener 9 dígitos';
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                _nit,
                'NIT (opcional si ingresa DUI)',
                required: false,
                digits: 14,
                hint: '9 o 14 dígitos',
                validate: (value) {
                  if (value.isEmpty) return null;
                  return value.length == 9 || value.length == 14
                      ? null
                      : 'Ingresa 9 o 14 dígitos';
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Ingresa al menos el DUI o el NIT del cliente.',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        if (_fiscal) ...[
          const SizedBox(height: 10),
          _field(
            _nrc,
            'NRC',
            digits: 8,
            validate: (value) =>
                value.length < 2 ? 'Ingresa entre 2 y 8 dígitos' : null,
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 124,
                child: _readOnlyCodeField(context),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _field(
                  _activityName,
                  'Actividad económica *',
                  hint: 'Buscar actividad económica',
                  onTap: _chooseActivity,
                  icon: Icons.search_rounded,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Divider(height: 1, color: colors.outlineVariant.withValues(alpha: 0.6)),
        const SizedBox(height: 12),
        _sectionHeader(
          context,
          'Contacto',
          Icons.mail_outline_rounded,
          activeAccent,
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _field(
                _phone,
                'Teléfono',
                required: _fiscal,
                digits: 8,
                hint: '0000-0000',
                validate: (value) => RegExp(r'^[267]\d{7}$').hasMatch(value)
                    ? null
                    : 'Usa 8 dígitos y comienza con 2, 6 o 7',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                _email,
                'Correo para DTE',
                required: _fiscal,
                hint: 'correo@ejemplo.com',
                keyboard: TextInputType.emailAddress,
                validate: (value) =>
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)
                    ? null
                    : 'Correo electrónico inválido',
              ),
            ),
          ],
        ),
      ],
    );

    final addressFields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionHeader(
          context,
          'Dirección',
          Icons.location_on_outlined,
          activeAccent,
        ),
        const SizedBox(height: 10),
        SearchableSelectorField(
          label: 'Departamento',
          icon: Icons.map_outlined,
          value: _department,
          items: CatalogosDireccion.departamentos,
          enabled: !_busy,
          onChanged: (value) => setState(() {
            _department = value;
            _municipality = null;
            _district = null;
          }),
        ),
        const SizedBox(height: 10),
        SearchableSelectorField(
          label: 'Municipio',
          icon: Icons.location_city_outlined,
          value: _municipality,
          items: CatalogosDireccion.municipiosPorDepto(_department),
          enabled: !_busy && _department != null,
          onChanged: (value) => setState(() {
            _municipality = value;
            _district = null;
          }),
        ),
        const SizedBox(height: 10),
        SearchableSelectorField(
          label: 'Distrito',
          icon: Icons.place_outlined,
          value: _district,
          items: CatalogosDireccion.distritosPorMunicipio(
            _department,
            _municipality,
          ),
          enabled: !_busy && _municipality != null,
          onChanged: (value) => setState(() => _district = value),
        ),
        const SizedBox(height: 10),
        _field(
          _address,
          'Dirección complementaria',
          hint: 'Calle, número y colonia',
          lines: 2,
        ),
      ],
    );

    return WorkDialog(
      width: dialogWidth,
      title: updating ? 'Editar cliente' : 'Nuevo cliente',
      subtitle: 'Información personal y tributaria',
      icon: updating ? Icons.edit_outlined : Icons.person_add_outlined,
      busy: _busy,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 460;
                final naturalCard = _ClientTypeCard(
                  title: 'Consumidor final',
                  subtitle: 'Persona natural',
                  icon: Icons.person_outline_rounded,
                  selected: !_fiscal,
                  enabled: !_busy,
                  accent: colors.primary,
                  onTap: () => setState(() => _fiscal = false),
                );
                final fiscalCard = _ClientTypeCard(
                  title: 'Crédito fiscal',
                  subtitle: 'Contribuyente',
                  icon: Icons.apartment_rounded,
                  selected: _fiscal,
                  enabled: !_busy,
                  accent: const Color(0xFF087A55),
                  onTap: () => setState(() => _fiscal = true),
                );
                if (isNarrow) {
                  return Column(
                    children: [
                      naturalCard,
                      const SizedBox(height: 10),
                      fiscalCard,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: naturalCard),
                    const SizedBox(width: 12),
                    Expanded(child: fiscalCard),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns = constraints.maxWidth >= 740;
                if (!twoColumns) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _panel(context, children: [identificationFields]),
                      const SizedBox(height: 12),
                      _panel(context, children: [addressFields]),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _panel(context, children: [identificationFields]),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 5,
                      child: _panel(context, children: [addressFields]),
                    ),
                  ],
                );
              },
            ),
            if (_error case final message?) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                child: Text(message, style: TextStyle(color: colors.error)),
              ),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: activeAccent),
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Guardando…' : 'Guardar cliente'),
        ),
      ],
    );
  }
}

class _ClientTypeCard extends StatefulWidget {
  const _ClientTypeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_ClientTypeCard> createState() => _ClientTypeCardState();
}

class _ClientTypeCardState extends State<_ClientTypeCard> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final borderColor = widget.selected
        ? widget.accent
        : (_focused
              ? colors.primary
              : colors.outlineVariant.withValues(alpha: 0.75));
    final bgColor = widget.selected
        ? widget.accent.withValues(alpha: 0.08)
        : (_hovered
              ? colors.surfaceContainerLow
              : colors.surface);

    return FocusableActionDetector(
      enabled: widget.enabled,
      onShowHoverHighlight: (v) => setState(() => _hovered = v),
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      mouseCursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: widget.selected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(widget.icon, color: widget.accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: widget.selected
                            ? widget.accent
                            : colors.onSurface,
                      ),
                    ),
                    Text(
                      widget.subtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                widget.selected
                    ? Icons.check_circle_outline_rounded
                    : Icons.circle_outlined,
                size: 18,
                color: widget.selected
                    ? widget.accent
                    : colors.outlineVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
