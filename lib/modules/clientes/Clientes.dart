import 'package:frenzos/core/constants/ApiClient.dart';
import 'dart:async';
import 'package:frenzos/modules/clientes/Modals/DeleteClientModal.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frenzos/core/widgets/app_buttons.dart';
import 'package:frenzos/modules/clientes/Modals/crearcliente.dart';
import 'package:frenzos/modules/clientes/Modals/updatecliente.dart';
import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:frenzos/modules/clientes/ViwModel/ViewModel.dart';

// [NUEVO] Importamos los widgets estilo Inventario y Utils
import 'package:frenzos/modules/clientes/widgets/ClientsToolbar.dart';
import 'package:frenzos/modules/clientes/widgets/ClientsTable.dart';
import 'package:frenzos/core/utils/CustomToast.dart'; // servicio de Toast personalizado

class ClientesSearchTab extends StatefulWidget {
  const ClientesSearchTab({
    super.key,
    this.canDelete = true,
    this.active = true,
  });

  final bool canDelete;
  final bool active;

  @override
  State<ClientesSearchTab> createState() => _ClientesSearchTabState();
}

class _ClientesSearchTabState extends State<ClientesSearchTab> {
  final TextEditingController _searchController = TextEditingController();

  // Scrolls para la tabla (Estilo Inventario)
  final ScrollController _verticalScroll = ScrollController();
  final ScrollController _horizontalScroll = ScrollController();

  String _selectedTipoCliente = 'TODOS';
  final List<String> _tiposCliente = ['TODOS', 'NATURAL', 'CREDITO FISCAL'];

  List<ClienteModel> _allClientes = [];
  List<ClienteModel> _displayClientes = [];
  bool _isLoading = true;
  Timer? _searchDebounce;
  int _searchRequest = 0;
  String? _displayedSearch;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshClientesList());
  }

  @override
  void didUpdateWidget(covariant ClientesSearchTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _refreshClientesList();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _verticalScroll.dispose();
    _horizontalScroll.dispose();
    super.dispose();
  }

  Future<void> _refreshClientesList({bool force = false}) async {
    if (!mounted) return;
    _searchDebounce?.cancel();

    final request = ++_searchRequest;
    final search = _searchController.text.trim();
    setState(() => _isLoading = _displayedSearch != search);
    try {
      await for (final clients
          in context.read<ClientesViewModel>().observarClientes(
            search: search,
            force: force,
          )) {
        if (!mounted || request != _searchRequest) return;
        _allClientes = clients;
        _displayedSearch = search;
        _isLoading = false;
        _applyFilters();
      }
    } catch (error) {
      if (mounted &&
          request == _searchRequest &&
          (error is! ApiException || error.status != 401)) {
        if (_displayedSearch != search) {
          _allClientes = [];
          _applyFilters();
        }
        ToastService.showError(context, "Error al cargar la lista de clientes");
      }
    } finally {
      if (mounted && request == _searchRequest) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _applyFilters() {
    if (!mounted) return;
    setState(() {
      _displayClientes = switch (_selectedTipoCliente) {
        'NATURAL' => _allClientes.where((c) => !c.esCreditoFiscal).toList(),
        'CREDITO FISCAL' =>
          _allClientes.where((c) => c.esCreditoFiscal).toList(),
        _ => _allClientes,
      };
    });
  }

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    _searchRequest++;
    _searchDebounce = Timer(
      const Duration(milliseconds: 300),
      _refreshClientesList,
    );
  }

  void _showCrearClienteModal() async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          CrearClienteModal(onClienteCreado: _refreshClientesList),
    );
  }

  void _showEditarClienteModal(ClienteModel cliente) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => EditarClienteModal(
        cliente: cliente,
        onClienteEditado: (_) => _refreshClientesList(),
      ),
    );
  }

  void _eliminarCliente(ClienteModel cliente) async {
    // Usamos el nuevo modal personalizado de eliminación
    final bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => DeleteClientModal(cliente: cliente),
    );

    // Si confirm es true, procedemos
    if (confirm == true && mounted) {
      // Mostrar indicador de carga en la tabla mientras elimina
      setState(() => _isLoading = true);

      try {
        final viewModel = context.read<ClientesViewModel>();
        final exito = await viewModel.eliminarCliente(cliente.id!);

        if (mounted) {
          if (exito) {
            // Refresco de lista (Esto quitará el loading al terminar)
            _refreshClientesList();

            // REEMPLAZADO: Toast de Éxito
            ToastService.showSuccess(
              context,
              "Cliente eliminado correctamente",
            );
          } else {
            // Fallo lógico (ej: tiene ventas)
            setState(() => _isLoading = false);

            // REEMPLAZADO: Toast de Error
            ToastService.showError(
              context,
              "No se puede eliminar (¿Tiene ventas asociadas?)",
            );
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          // REEMPLAZADO: Toast de Error
          ToastService.showError(context, "Error de conexión al eliminar");
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = _allClientes.length;
    final fiscalCount = _allClientes.where((c) => c.esCreditoFiscal).length;
    final naturalCount = totalCount - fiscalCount;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ClientsHeader(onNewClient: _showCrearClienteModal),
          const SizedBox(height: 10),
          _ClientsKpiRow(
            total: totalCount,
            naturales: naturalCount,
            fiscales: fiscalCount,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.75),
              ),
            ),
            child: ClientsToolbar(
              searchController: _searchController,
              selectedTipo: _selectedTipoCliente,
              tiposCliente: _tiposCliente,
              onSearchChanged: _onSearchChanged,
              onClearSearch: () {
                _searchController.clear();
                _searchDebounce?.cancel();
                _refreshClientesList();
              },
              onTipoChanged: (val) {
                setState(() => _selectedTipoCliente = val!);
                _applyFilters();
              },
              onNewClientTap: _showCrearClienteModal,
              onRefreshTap: () => _refreshClientesList(force: true),
            ),
          ),
          Expanded(
            child: ClientsTable(
              clientes: _displayClientes,
              totalCount: totalCount,
              isLoading: _isLoading,
              verticalScroll: _verticalScroll,
              horizontalScroll: _horizontalScroll,
              onEdit: _showEditarClienteModal,
              onDelete: widget.canDelete ? _eliminarCliente : null,
              onRefresh: () => _refreshClientesList(force: true),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _ClientsHeader extends StatelessWidget {
  const _ClientsHeader({required this.onNewClient});

  final VoidCallback onNewClient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            'Directorio y gestión de información tributaria',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        AppPrimaryButton(
          label: 'Nuevo cliente',
          icon: Icons.add_rounded,
          compact: true,
          onPressed: onNewClient,
        ),
      ],
    );
  }
}

class _ClientsKpiRow extends StatelessWidget {
  const _ClientsKpiRow({
    required this.total,
    required this.naturales,
    required this.fiscales,
  });

  final int total;
  final int naturales;
  final int fiscales;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final cards = [
      _ClientKpiCard(
        label: 'Total de clientes',
        value: total,
        icon: Icons.groups_outlined,
        accent: colors.primary,
      ),
      _ClientKpiCard(
        label: 'Consumidor final',
        value: naturales,
        icon: Icons.badge_outlined,
        accent: const Color(0xFF4F46E5),
      ),
      _ClientKpiCard(
        label: 'Crédito fiscal',
        value: fiscales,
        icon: Icons.apartment_rounded,
        accent: const Color(0xFF087A55),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                cards[i],
              ],
            ],
          );
        }
        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: cards[i]),
            ],
          ],
        );
      },
    );
  }
}

class _ClientKpiCard extends StatelessWidget {
  const _ClientKpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.75),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$value',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
