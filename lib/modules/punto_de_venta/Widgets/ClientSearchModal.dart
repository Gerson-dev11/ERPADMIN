import 'dart:async';

import 'package:flutter/material.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/core/widgets/sandri_segmented_control.dart';
import 'package:frenzos/modules/clientes/Modals/crearcliente.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:frenzos/modules/clientes/ViwModel/ViewModel.dart';
import 'package:provider/provider.dart';

class ClientSearchModal extends StatefulWidget {
  final List<ClienteModel>? clientesIniciales;

  const ClientSearchModal({super.key, this.clientesIniciales});

  @override
  State<ClientSearchModal> createState() => _ClientSearchModalState();
}

class _ClientSearchModalState extends State<ClientSearchModal> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _filtroTipo = 'TODOS';
  late List<ClienteModel> _localClientes;
  bool _isLoadingLocal = false;

  final ClienteModel _consumidorFinalGenerico = ClienteModel(
    id: 0,
    nombre: 'CONSUMIDOR FINAL',
    nit: '',
    direccion: 'SAN MIGUEL, SAN MIGUEL',
    tipoCliente: 'NATURAL',
  );

  int _searchRequest = 0;
  String _loadedQuery = '';

  @override
  void initState() {
    super.initState();
    _localClientes = List<ClienteModel>.from(
      widget.clientesIniciales ?? const [],
    );
    _isLoadingLocal = _localClientes.isEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadClients());
  }

  Future<void> _loadClients() async {
    if (!mounted) return;
    final request = ++_searchRequest;
    final query = _searchController.text.trim();
    try {
      await for (final clients
          in context.read<ClientesViewModel>().observarClientes(
            search: query,
          )) {
        if (!mounted || request != _searchRequest) return;
        setState(() {
          _localClientes = clients;
          _loadedQuery = query;
          _isLoadingLocal = false;
        });
      }
    } catch (_) {
      // The last matching results stay visible during a connection failure.
    } finally {
      if (mounted && request == _searchRequest && _isLoadingLocal) {
        setState(() => _isLoadingLocal = false);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchRequest++;
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), _loadClients);
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final digits = RegExp(r'^\d[\d-]*$').hasMatch(query)
        ? query.replaceAll('-', '')
        : '';

    Iterable<ClienteModel> filtrados = _localClientes;
    if (query != _loadedQuery.toLowerCase()) {
      filtrados = query.isEmpty && _loadedQuery.isNotEmpty
          ? const []
          : filtrados.where(
              (c) =>
                  c.nombre.toLowerCase().contains(query) ||
                  (digits.isNotEmpty &&
                      [c.dui, c.nit, c.nrc].any(
                        (value) =>
                            (value ?? '').replaceAll('-', '').contains(digits),
                      )),
            );
    }

    if (_filtroTipo == 'NATURAL') {
      filtrados = filtrados.where((c) => !c.esCreditoFiscal);
    } else if (_filtroTipo == 'FISCAL') {
      filtrados = filtrados.where((c) => c.esCreditoFiscal);
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final List<ClienteModel> registrados = filtrados.toList();
    final bool mostrarConsumidorFinal =
        _filtroTipo != 'FISCAL' &&
        (query.isEmpty ||
            _consumidorFinalGenerico.nombre.toLowerCase().contains(query));

    void seleccionarCliente(ClienteModel client) {
      final fiscal = client.esCreditoFiscal;
      Navigator.pop(context, {
        'cliente': client,
        'tipoDte': fiscal ? '03' : '01',
      });
    }

    return WorkDialog(
      title: 'Seleccionar cliente',
      subtitle: 'Asigna el receptor de la venta actual',
      icon: Icons.groups_outlined,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WorkSearchField(
            controller: _searchController,
            hint: 'Buscar nombre, DUI, NIT o NRC',
            onChanged: _onSearchChanged,
            onClear: () {
              _searchController.clear();
              _onSearchChanged('');
            },
          ),
          const SizedBox(height: 10),
          SandriSegmentedControl<String>(
            filledSelection: true,
            options: const [
              SandriSegmentOption(value: 'TODOS', label: 'Todos'),
              SandriSegmentOption(value: 'NATURAL', label: 'Consumidor final'),
              SandriSegmentOption(value: 'FISCAL', label: 'Crédito fiscal'),
            ],
            selected: _filtroTipo,
            onChanged: (value) => setState(() => _filtroTipo = value),
          ),
          if (mostrarConsumidorFinal) ...[
            const SizedBox(height: 12),
            _QuickConsumerTile(
              onTap: () => seleccionarCliente(_consumidorFinalGenerico),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            'CLIENTES REGISTRADOS',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          if (_isLoadingLocal) const LinearProgressIndicator(),
          if (registrados.isEmpty && !_isLoadingLocal)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'No hay clientes que coincidan con la búsqueda.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          if (registrados.isNotEmpty)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.34,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                primary: false,
                itemCount: registrados.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
                itemBuilder: (context, index) {
                  final client = registrados[index];
                  return _ClientOptionRow(
                    client: client,
                    onTap: () => seleccionarCliente(client),
                  );
                },
              ),
            ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => seleccionarCliente(_consumidorFinalGenerico),
          child: const Text('Limpiar selección'),
        ),
        FilledButton.icon(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => CrearClienteModal(onClienteCreado: _loadClients),
          ),
          icon: const Icon(Icons.person_add_outlined, size: 18),
          label: const Text('Nuevo cliente'),
        ),
      ],
    );
  }
}

class _QuickConsumerTile extends StatelessWidget {
  const _QuickConsumerTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: colors.primaryContainer.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.primary.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: colors.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Consumidor final',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                    Text(
                      'Receptor genérico',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              AppStatusBadge(label: 'DTE-01', color: colors.primary),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.primary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClientOptionRow extends StatelessWidget {
  const _ClientOptionRow({required this.client, required this.onTap});

  final ClienteModel client;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fiscal = client.esCreditoFiscal;
    final accent = fiscal ? const Color(0xFF0D9488) : colors.primary;
    final docText = fiscal
        ? (client.nrc != null && client.nrc!.isNotEmpty
              ? 'NRC · ${client.nrc}'
              : 'NIT · ${client.nit}')
        : (client.dui != null && client.dui!.isNotEmpty
              ? 'DUI · ${client.dui}'
              : (client.nit.isNotEmpty
                    ? 'NIT · ${client.nit}'
                    : 'Sin documento'));

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                fiscal
                    ? Icons.apartment_rounded
                    : Icons.person_outline_rounded,
                color: accent,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    client.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    docText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppStatusBadge(
              label: fiscal ? 'Fiscal' : 'Natural',
              color: accent,
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              color: colors.onSurfaceVariant,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
