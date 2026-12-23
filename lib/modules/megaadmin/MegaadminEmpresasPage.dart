import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_empresa_detail_page.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_ui.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_user_modules.dart';

Uint8List? _decodeLogoDataUri(Object? raw) {
  final text = raw?.toString() ?? '';
  final idx = text.indexOf('base64,');
  if (idx == -1) return null;
  try {
    return base64Decode(text.substring(idx + 7));
  } catch (_) {
    return null;
  }
}

Uri _empresasUri([String path = '']) => Uri.parse(
  path.isEmpty
      ? '${ApiConstants.baseUrl}/megaadmin/empresas'
      : '${ApiConstants.baseUrl}/megaadmin/empresas/$path',
);

String _errMsg(Object? e) =>
    e is ApiException ? e.message : 'No se pudo completar la operación.';

class MegaadminEmpresasPage extends StatefulWidget {
  const MegaadminEmpresasPage({super.key, this.active = true});

  final bool active;

  @override
  State<MegaadminEmpresasPage> createState() => _MegaadminEmpresasPageState();
}

class _MegaadminEmpresasPageState extends State<MegaadminEmpresasPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _empresas = [];
  List<Map<String, dynamic>> _tiposDte = [];
  List<Map<String, dynamic>> _plantillas = [];
  List<Map<String, dynamic>> _actividadesEconomicas = [];
  List<Map<String, dynamic>> _direcciones = [];
  int? _cambiandoAmbienteId;
  final _searchCtrl = TextEditingController();
  final _currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
  String _ambienteFilter = '';
  String _estadoFilter = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredEmpresas {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _empresas.where((emp) {
      final cfg = emp['configuracion'] is Map
          ? Map<String, dynamic>.from(emp['configuracion'] as Map)
          : <String, dynamic>{};
      final ambiente = (emp['ambiente'] ?? cfg['ambiente'] ?? '00').toString();
      if (_ambienteFilter.isNotEmpty && ambiente != _ambienteFilter) return false;
      final estado = (emp['estado_configuracion'] ?? 'PENDIENTE').toString().toUpperCase();
      final activa = emp['activa'] == true;
      if (_estadoFilter == 'ACTIVA' && !(activa && estado == 'ACTIVA')) return false;
      if (_estadoFilter == 'PENDIENTE' && (activa && estado == 'ACTIVA')) return false;
      if (q.isEmpty) return true;
      final nombre = (emp['nombre'] ?? '').toString().toLowerCase();
      final nit = (cfg['nit'] ?? '').toString().toLowerCase();
      final nrc = (cfg['nrc'] ?? '').toString().toLowerCase();
      final esquema = (emp['esquema'] ?? '').toString().toLowerCase();
      final id = (emp['id'] ?? '').toString().toLowerCase();
      return nombre.contains(q) ||
          nit.contains(q) ||
          nrc.contains(q) ||
          esquema.contains(q) ||
          id.contains(q);
    }).toList();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        readApiResponse(
          apiClient.get(_empresasUri('catalogos'), headers: ApiConstants.defaultHeaders),
        ),
        readApiResponse(
          apiClient.get(_empresasUri(), headers: ApiConstants.defaultHeaders),
        ),
      ]);
      final cat = Map<String, dynamic>.from(results[0] as Map);
      final list = (results[1] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _tiposDte = ((cat['tiposDte'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _plantillas = ((cat['plantillas'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _actividadesEconomicas = ((cat['actividadesEconomicas'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _direcciones = ((cat['direcciones'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _empresas = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _errMsg(e);
        _loading = false;
      });
    }
  }

  Future<void> _cambiarAmbienteEmpresa(
    int empresaId,
    String nombre,
    String actual,
    String nuevo,
  ) async {
    if (_cambiandoAmbienteId != null || nuevo == actual) return;
    final labelActual = actual == '01' ? 'Producción (01)' : 'Pruebas (00)';
    final labelNuevo = nuevo == '01' ? 'Producción (01)' : 'Pruebas (00)';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => MegaadminConfirmDialog(
        title: 'Cambiar ambiente de $nombre',
        subtitle: '$labelActual → $labelNuevo',
        message:
            'Estás cambiando el ambiente fiscal de $labelActual a $labelNuevo.\n\n'
            'Aviso importante: verifica si las contraseñas de la API de Hacienda '
            'y el certificado de firma deben cambiar para este ambiente o si se mantienen los mismos.',
        icon: Icons.warning_amber_rounded,
        confirmLabel: 'Cambiar a $labelNuevo',
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cambiandoAmbienteId = empresaId);
    try {
      await readApiResponse(
        apiClient.patch(
          _empresasUri('$empresaId/ambiente'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'ambiente': nuevo}),
        ),
      );
      if (!mounted) return;
      ToastService.showSuccess(
        context,
        '$nombre ahora opera en $labelNuevo. Verifica sus credenciales y certificado.',
      );
      await _load();
    } catch (e) {
      if (mounted) ToastService.showError(context, _errMsg(e));
    } finally {
      if (mounted) setState(() => _cambiandoAmbienteId = null);
    }
  }

  Future<void> _openCreate() async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateEmpresaDialog(
        tiposDte: _tiposDte,
        plantillas: _plantillas,
        direcciones: _direcciones,
      ),
    );
    if (created == true && mounted) {
      ToastService.showSuccess(context, 'Empresa creada correctamente.');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final filtered = _filteredEmpresas;
    final countLabel = _loading && _empresas.isEmpty ? null : '${_empresas.length}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MegaadminPageHeader(
          title: 'Empresas',
          count: countLabel,
          subtitle: 'Configuración de empresas, DTEs y credenciales de facturación',
          actions: [
            MegaadminOutlinedButton(
              label: 'Actualizar',
              icon: Icons.refresh_rounded,
              onPressed: _loading ? null : _load,
            ),
            MegaadminPrimaryButton(
              label: 'Nueva empresa',
              icon: Icons.add_rounded,
              onPressed: _loading ? null : _openCreate,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                MegaadminSearchInput(
                  controller: _searchCtrl,
                  hint: 'Buscar por nombre, NIT o tenant...',
                  width: 280,
                  onChanged: (_) => setState(() {}),
                ),
                MegaadminFilterDropdown<String>(
                  prefix: 'Ambiente',
                  value: _ambienteFilter,
                  items: const [
                    (value: '', label: 'Todos'),
                    (value: '01', label: 'Producción (01)'),
                    (value: '00', label: 'Pruebas (00)'),
                  ],
                  onChanged: (v) => setState(() => _ambienteFilter = v),
                ),
                MegaadminFilterDropdown<String>(
                  prefix: 'Estado',
                  value: _estadoFilter,
                  items: const [
                    (value: '', label: 'Todos'),
                    (value: 'ACTIVA', label: 'Activa'),
                    (value: 'PENDIENTE', label: 'Pendiente firma'),
                  ],
                  onChanged: (v) => setState(() => _estadoFilter = v),
                ),
              ],
            ),
            Text(
              'Mostrando ${filtered.length} ${filtered.length == 1 ? 'empresa' : 'empresas'}',
              style: p.tabularStyle(fontSize: 12, color: p.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _loading && _empresas.isEmpty
              ? MegaadminTableShell(
                  minWidth: 1080,
                  header: const Row(
                    children: [
                      Expanded(flex: 24, child: MegaadminTableHeaderText('EMPRESA')),
                      SizedBox(width: 12),
                      Expanded(flex: 15, child: MegaadminTableHeaderText('IDENTIFICACIÓN')),
                      SizedBox(width: 12),
                      Expanded(flex: 14, child: MegaadminTableHeaderText('AMBIENTE FISCAL')),
                      SizedBox(width: 12),
                      Expanded(flex: 19, child: MegaadminTableHeaderText('SERVICIOS / DTEs')),
                      SizedBox(width: 12),
                      Expanded(flex: 17, child: MegaadminTableHeaderText('ACTIVIDAD (DOCS / IMPORTE)')),
                      SizedBox(width: 12),
                      Expanded(flex: 12, child: MegaadminTableHeaderText('ESTADO')),
                      SizedBox(width: 12),
                      SizedBox(
                        width: 112,
                        child: MegaadminTableHeaderText('ACCIÓN', align: TextAlign.right),
                      ),
                    ],
                  ),
                  body: StaggeredSkeletonList(
                    itemCount: 5,
                    spacing: 0,
                    separator: Divider(height: 1, color: p.border),
                    itemBuilder: (_, index) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 24,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBone(width: index.isEven ? 196 : 168, height: 13),
                                const SizedBox(height: 6),
                                const SkeletonBone(width: 140, height: 11),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            flex: 15,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SkeletonBone(width: 110, height: 13),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            flex: 14,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SkeletonBone(width: 96, height: 22, borderRadius: 99),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            flex: 19,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SkeletonBone(width: 140, height: 13),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            flex: 17,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SkeletonBone(width: 120, height: 13),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            flex: 12,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SkeletonBone(width: 78, height: 22, borderRadius: 99),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const SizedBox(
                            width: 112,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: SkeletonBone(width: 96, height: 30, borderRadius: 6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : _error != null && _empresas.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, style: TextStyle(color: p.red, fontSize: 13)),
                          const SizedBox(height: 10),
                          MegaadminOutlinedButton(
                            label: 'Reintentar',
                            onPressed: _load,
                          ),
                        ],
                      ),
                    )
                  : filtered.isEmpty
                      ? MegaadminPanelSurface(
                          child: Center(
                            child: Text(
                              'Sin empresas para los filtros seleccionados.',
                              style: TextStyle(color: p.textMuted, fontSize: 13),
                            ),
                          ),
                        )
                      : MegaadminTableShell(
                          minWidth: 1080,
                          header: const Row(
                            children: [
                              Expanded(flex: 24, child: MegaadminTableHeaderText('EMPRESA')),
                              SizedBox(width: 12),
                              Expanded(flex: 15, child: MegaadminTableHeaderText('IDENTIFICACIÓN')),
                              SizedBox(width: 12),
                              Expanded(flex: 14, child: MegaadminTableHeaderText('AMBIENTE FISCAL')),
                              SizedBox(width: 12),
                              Expanded(flex: 19, child: MegaadminTableHeaderText('SERVICIOS / DTEs')),
                              SizedBox(width: 12),
                              Expanded(flex: 17, child: MegaadminTableHeaderText('ACTIVIDAD (DOCS / IMPORTE)')),
                              SizedBox(width: 12),
                              Expanded(flex: 12, child: MegaadminTableHeaderText('ESTADO')),
                              SizedBox(width: 12),
                              SizedBox(
                                width: 128,
                                child: MegaadminTableHeaderText('ACCIÓN', align: TextAlign.right),
                              ),
                            ],
                          ),
                          body: ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final emp = filtered[index];
                              final id = int.parse(emp['id'].toString());
                              return _EmpresaTableRow(
                                empresa: emp,
                                currency: _currency,
                                showDivider: index < filtered.length - 1,
                                cambiandoAmbiente: _cambiandoAmbienteId == id,
                                onChangeAmbiente: (nuevo) => _cambiarAmbienteEmpresa(
                                  id,
                                  emp['nombre'].toString(),
                                  (emp['ambiente'] ?? '00').toString(),
                                  nuevo,
                                ),
                                onAdministrar: () async {
                                  final changed = await Navigator.of(context).push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) => MegaadminEmpresaDetailPage(
                                        empresa: emp,
                                        tiposDte: _tiposDte,
                                        plantillas: _plantillas,
                                        actividadesEconomicas: _actividadesEconomicas,
                                        direcciones: _direcciones,
                                      ),
                                    ),
                                  );
                                  if (changed == true) _load();
                                },
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

class _EmpresaTableRow extends StatelessWidget {
  const _EmpresaTableRow({
    required this.empresa,
    required this.currency,
    required this.showDivider,
    required this.cambiandoAmbiente,
    required this.onChangeAmbiente,
    required this.onAdministrar,
  });

  final Map<String, dynamic> empresa;
  final NumberFormat currency;
  final bool showDivider;
  final bool cambiandoAmbiente;
  final ValueChanged<String> onChangeAmbiente;
  final VoidCallback onAdministrar;

  Widget _serviceCheck(MegaadminPalette p, String label, bool ok) {
    final color = ok ? p.emerald : p.amber;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? Icons.check_rounded : Icons.warning_amber_rounded,
          size: 12.5,
          color: color,
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: ok ? p.textPrimary : p.textMuted),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    final id = int.parse(empresa['id'].toString());
    final cfg = empresa['configuracion'] is Map
        ? Map<String, dynamic>.from(empresa['configuracion'] as Map)
        : <String, dynamic>{};
    final dtes = ((empresa['tipos_dte'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();
    final estadoCfg = (empresa['estado_configuracion'] ?? 'PENDIENTE').toString().toUpperCase();
    final activa = empresa['activa'] == true;
    final esActivaLista = activa && estadoCfg == 'ACTIVA';
    final ambiente = (empresa['ambiente'] ?? cfg['ambiente'] ?? '00').toString();
    final esProd = ambiente == '01';
    final tieneCert = empresa['tiene_certificado'] == true;
    final tieneApi =
        empresa['tiene_usuario_api'] == true && empresa['tiene_clave_api'] == true;
    final tieneFirm = empresa['tiene_clave_firmador'] == true;
    final usuariosCount = int.tryParse((empresa['usuarios_count'] ?? '0').toString()) ?? 0;
    final docs = int.tryParse((empresa['documentos'] ?? '0').toString()) ?? 0;
    final importe = double.tryParse((empresa['importe'] ?? '0').toString()) ?? 0;
    final ultimaFecha = (empresa['ultimaFecha'] ?? '').toString().trim();
    final nit = (cfg['nit'] ?? '').toString().trim();
    final nrc = (cfg['nrc'] ?? '').toString().trim();
    final esquema = (empresa['esquema'] ?? '').toString();
    final statusLabel = !activa
        ? 'Inactiva'
        : estadoCfg == 'ACTIVA'
            ? 'Activa'
            : 'Pendiente firma';
    final statusColor = !activa
        ? p.red
        : esActivaLista
            ? p.emerald
            : p.amber;

    return MegaadminHoverRow(
      showDivider: showDivider,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  empresa['nombre'].toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$esquema · ID $id · $usuariosCount ${usuariosCount == 1 ? 'usuario' : 'usuarios'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.tabularStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 15,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NIT ${nit.isEmpty ? '—' : nit}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.monoStyle(fontSize: 11.5, color: p.textPrimary),
                ),
                const SizedBox(height: 3),
                Text(
                  'NRC ${nrc.isEmpty ? '—' : nrc}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.monoStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 14,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Tooltip(
                message: 'Clic para cambiar ambiente fiscal',
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: cambiandoAmbiente
                      ? null
                      : () => onChangeAmbiente(esProd ? '00' : '01'),
                  child: MegaadminDotBadge(
                    label: esProd ? 'Producción (01)' : 'Pruebas (00)',
                    color: esProd ? p.emerald : p.sky,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 19,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    _serviceCheck(p, 'Certificado', tieneCert),
                    _serviceCheck(p, 'API MH', tieneApi),
                    _serviceCheck(p, 'Firmador', tieneFirm),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'DTEs: ${dtes.isEmpty ? 'Ninguno' : dtes.join(', ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.monoStyle(fontSize: 10.5, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 17,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$docs docs · ${currency.format(importe)} USD',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.tabularStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Última: ${ultimaFecha.isEmpty ? '—' : ultimaFecha}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.tabularStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 12,
            child: Align(
              alignment: Alignment.centerLeft,
              child: MegaadminDotBadge(label: statusLabel, color: statusColor),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 128,
            child: Align(
              alignment: Alignment.centerRight,
              child: MegaadminOutlinedButton(
                label: 'Administrar',
                trailingIcon: Icons.arrow_forward_rounded,
                compact: true,
                onPressed: onAdministrar,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateEmpresaDialog extends StatefulWidget {
  const _CreateEmpresaDialog({
    required this.tiposDte,
    required this.plantillas,
    this.direcciones = const [],
  });

  final List<Map<String, dynamic>> tiposDte;
  final List<Map<String, dynamic>> plantillas;
  final List<Map<String, dynamic>> direcciones;

  @override
  State<_CreateEmpresaDialog> createState() => _CreateEmpresaDialogState();
}

class _CreateEmpresaDialogState extends State<_CreateEmpresaDialog> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _nit = TextEditingController();
  final _nrc = TextEditingController();
  final _codAct = TextEditingController(text: '47743');
  final _descAct = TextEditingController(text: 'VENTA AL POR MENOR');
  final _depto = TextEditingController(text: '11');
  final _muni = TextEditingController(text: '25');
  final _distrito = TextEditingController(text: '20');
  final _comp = TextEditingController();
  final _tel = TextEditingController();
  final _correo = TextEditingController();
  final _estab = TextEditingController(text: 'M001');
  final _punto = TextEditingController(text: 'P001');
  final _adminUser = TextEditingController();
  final _adminPass = TextEditingController();
  final _usuarioApi = TextEditingController();
  final _claveApi = TextEditingController();
  final _claveFirmador = TextEditingController();
  String? _certificadoFirma;
  String? _certificadoNombre;

  late int _plantillaId = widget.plantillas.isNotEmpty
      ? int.parse(widget.plantillas.first['id'].toString())
      : 1;
  final Set<String> _dtes = {'01', '03', '05'};
  String _ambiente = '00';
  String? _logoData;
  String? _logoName;
  Uint8List? _logoBytes;
  int _step = 0;
  bool _showAdminPass = false;
  bool _showApiPass = false;
  bool _showFirmadorPass = false;
  bool _saving = false;
  String? _error;

  static const _stepLabels = [
    'Datos generales',
    'Operación y DTEs',
    'Admin y Hacienda',
  ];

  @override
  void dispose() {
    for (final c in [
      _nombre,
      _nit,
      _nrc,
      _codAct,
      _descAct,
      _depto,
      _muni,
      _distrito,
      _comp,
      _tel,
      _correo,
      _estab,
      _punto,
      _adminUser,
      _adminPass,
      _usuarioApi,
      _claveApi,
      _claveFirmador,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validateForSave() {
    if (_nombre.text.trim().length < 2) {
      _step = 0;
      return 'Ingresa el nombre de la empresa.';
    }
    if (_nit.text.trim().length < 9) {
      _step = 0;
      return 'Ingresa un NIT válido.';
    }
    if (_nrc.text.trim().length < 2) {
      _step = 0;
      return 'Ingresa el NRC de la empresa.';
    }
    if (_codAct.text.trim().isEmpty || _descAct.text.trim().isEmpty) {
      _step = 0;
      return 'Completa el código y descripción de actividad económica.';
    }
    if (_comp.text.trim().length < 2) {
      _step = 0;
      return 'Ingresa el complemento de la dirección.';
    }
    if (_tel.text.trim().length < 6) {
      _step = 0;
      return 'Ingresa un teléfono válido.';
    }
    if (!_correo.text.trim().contains('@')) {
      _step = 0;
      return 'Ingresa un correo electrónico válido.';
    }
    if (_adminUser.text.trim().isNotEmpty && _adminPass.text.length < 8) {
      _step = 2;
      return 'La contraseña admin debe tener al menos 8 caracteres.';
    }
    final hasCredenciales = _usuarioApi.text.trim().isNotEmpty ||
        _claveApi.text.isNotEmpty ||
        _certificadoFirma != null;
    if (hasCredenciales &&
        (_usuarioApi.text.trim().isEmpty ||
            _claveApi.text.isEmpty ||
            _certificadoFirma == null)) {
      _step = 2;
      return 'Completa usuario API, clave API y certificado XML de firma.';
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    final validationError = _validateForSave();
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }
    final hasCredenciales = _usuarioApi.text.trim().isNotEmpty ||
        _claveApi.text.isNotEmpty ||
        _certificadoFirma != null;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await readApiResponse(
        apiClient.post(
          _empresasUri(),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'nombre': _nombre.text.trim(),
            'ambiente': _ambiente,
            if (_logoData != null) 'imagen': _logoData,
            'plantillaId': _plantillaId,
            'tiposDte': _dtes.toList(),
            'configuracion': {
              'nit': _nit.text.trim(),
              'nrc': _nrc.text.trim(),
              'nombre': _nombre.text.trim(),
              'codActividad': _codAct.text.trim(),
              'descActividad': _descAct.text.trim(),
              'direccion': {
                'departamento': _depto.text.trim(),
                'municipio': _muni.text.trim(),
                'distrito': _distrito.text.trim(),
                'complemento': _comp.text.trim(),
              },
              'telefono': _tel.text.trim(),
              'correo': _correo.text.trim(),
              'codEstableMH': _estab.text.trim().toUpperCase(),
              'codEstable': _estab.text.trim().toUpperCase(),
              'codPuntoVentaMH': _punto.text.trim().toUpperCase(),
              'codPuntoVenta': _punto.text.trim().toUpperCase(),
              'resolucionNumeracionPorTipo': true,
            },
            if (_adminUser.text.trim().isNotEmpty &&
                _adminPass.text.isNotEmpty) ...{
              'adminNombre': _adminUser.text.trim(),
              'adminClave': _adminPass.text,
            },
            if (hasCredenciales)
              'credenciales': {
                'usuarioApi': _usuarioApi.text.trim(),
                'claveApi': _claveApi.text,
                'certificado': _certificadoFirma,
                if (_certificadoNombre != null)
                  'certificadoNombre': _certificadoNombre,
                if (_claveFirmador.text.isNotEmpty)
                  'claveFirmador': _claveFirmador.text,
              },
          }),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = _errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
      withData: true,
    );
    if (result == null) return;
    final file = result.files.single;
    if (file.bytes == null ||
        file.bytes!.isEmpty ||
        file.bytes!.length > 1_000_000) {
      if (mounted) {
        setState(() => _error = 'El logo debe pesar menos de 1 MB.');
      }
      return;
    }
    final extension = file.extension?.toLowerCase();
    final mime = switch (extension) {
      'png' => 'png',
      'jpg' || 'jpeg' => 'jpeg',
      'webp' => 'webp',
      _ => null,
    };
    if (mime == null) return;
    if (mounted) {
      setState(() {
        _logoBytes = file.bytes;
        _logoData = 'data:image/$mime;base64,${base64Encode(file.bytes!)}';
        _logoName = file.name;
        _error = null;
      });
    }
  }

  Future<void> _pickFirma() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xml', 'crt'],
      withData: true,
    );
    if (result == null) return;
    final file = result.files.single;
    if (file.bytes == null || file.bytes!.length > 1_000_000) {
      if (mounted) {
        setState(() => _error = 'El certificado debe pesar menos de 1 MB.');
      }
      return;
    }
    final content = utf8.decode(file.bytes!, allowMalformed: true);
    if (!content.contains('<privateKey>')) {
      if (mounted) {
        setState(
          () => _error =
              'El certificado debe ser XML e incluir la clave privada para firmar DTE.',
        );
      }
      return;
    }
    if (mounted) {
      setState(() {
        _certificadoFirma = content;
        _certificadoNombre = file.name;
        _error = null;
      });
    }
  }

  Widget _fieldLabel(MegaadminPalette p, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: p.textMuted,
      ),
    ),
  );

  Widget _buildTabBar(MegaadminPalette p) {
    final items = const [
      (icon: Icons.check_rounded, label: '1. General y Ubicación'),
      (icon: Icons.description_outlined, label: '2. Operación y DTEs'),
      (icon: Icons.group_outlined, label: '3. Admin y Hacienda'),
    ];
    return Container(
      color: p.surfaceHeader,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: InkWell(
                onTap: _saving ? null : () => setState(() => _step = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: _step == i ? p.primary : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        items[i].icon,
                        size: 14,
                        color: _step == i ? p.textPrimary : p.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          items[i].label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: _step == i
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: _step == i ? p.textPrimary : p.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDireccionFields(MegaadminPalette p) {
    if (widget.direcciones.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fieldLabel(p, 'Departamento'),
                TextFormField(controller: _depto),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fieldLabel(p, 'Municipio'),
                TextFormField(controller: _muni),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fieldLabel(p, 'Distrito'),
                TextFormField(controller: _distrito),
              ],
            ),
          ),
        ],
      );
    }

    final deptosMap = <String, String>{};
    for (final d in widget.direcciones) {
      final code = d['codigo_departamento'].toString().padLeft(2, '0');
      deptosMap[code] = (d['departamento'] ?? code).toString();
    }
    final deptoCode = _depto.text.trim().padLeft(2, '0');
    final selectedDepto = deptosMap.containsKey(deptoCode)
        ? deptoCode
        : deptosMap.keys.first;

    final munisMap = <String, String>{};
    for (final d in widget.direcciones) {
      if (d['codigo_departamento'].toString().padLeft(2, '0') ==
          selectedDepto) {
        final code = d['codigo_municipio'].toString().padLeft(2, '0');
        munisMap[code] = (d['municipio'] ?? code).toString();
      }
    }
    final muniCode = _muni.text.trim().padLeft(2, '0');
    final selectedMuni = munisMap.containsKey(muniCode)
        ? muniCode
        : (munisMap.isNotEmpty ? munisMap.keys.first : '');

    final distsMap = <String, String>{};
    for (final d in widget.direcciones) {
      if (d['codigo_departamento'].toString().padLeft(2, '0') ==
              selectedDepto &&
          d['codigo_municipio'].toString().padLeft(2, '0') == selectedMuni) {
        final code = d['codigo_distrito'].toString().padLeft(2, '0');
        distsMap[code] = (d['distrito'] ?? code).toString();
      }
    }
    final distCode = _distrito.text.trim().padLeft(2, '0');
    final selectedDist = distsMap.containsKey(distCode)
        ? distCode
        : (distsMap.isNotEmpty ? distsMap.keys.first : '');

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldLabel(p, 'Departamento'),
              DropdownButtonFormField<String>(
                initialValue: selectedDepto,
                isExpanded: true,
                items: deptosMap.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(
                          '${e.key} · ${e.value}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (v) {
                        if (v == null) return;
                        final firstRow = widget.direcciones.firstWhere(
                          (d) =>
                              d['codigo_departamento'].toString().padLeft(
                                2,
                                '0',
                              ) ==
                              v,
                        );
                        setState(() {
                          _depto.text = v;
                          _muni.text = firstRow['codigo_municipio']
                              .toString()
                              .padLeft(2, '0');
                          _distrito.text = firstRow['codigo_distrito']
                              .toString()
                              .padLeft(2, '0');
                        });
                      },
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldLabel(p, 'Municipio'),
              DropdownButtonFormField<String>(
                initialValue: selectedMuni.isEmpty ? null : selectedMuni,
                isExpanded: true,
                items: munisMap.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(
                          '${e.key} · ${e.value}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (v) {
                        if (v == null) return;
                        final firstRow = widget.direcciones.firstWhere(
                          (d) =>
                              d['codigo_departamento'].toString().padLeft(
                                2,
                                '0',
                              ) ==
                                  selectedDepto &&
                              d['codigo_municipio'].toString().padLeft(
                                2,
                                '0',
                              ) ==
                                  v,
                        );
                        setState(() {
                          _depto.text = selectedDepto;
                          _muni.text = v;
                          _distrito.text = firstRow['codigo_distrito']
                              .toString()
                              .padLeft(2, '0');
                        });
                      },
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldLabel(p, 'Distrito'),
              DropdownButtonFormField<String>(
                initialValue: selectedDist.isEmpty ? null : selectedDist,
                isExpanded: true,
                items: distsMap.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(
                          '${e.key} · ${e.value}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _saving
                    ? null
                    : (v) {
                        if (v == null) return;
                        setState(() {
                          _depto.text = selectedDepto;
                          _muni.text = selectedMuni;
                          _distrito.text = v;
                        });
                      },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep1(MegaadminPalette p) {
    Widget ambienteOption(String code, String label) {
      final selected = _ambiente == code;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: _saving ? null : () => setState(() => _ambiente = code),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? p.primary.withValues(alpha: 0.16) : p.baseBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: selected ? p.primary.withValues(alpha: 0.55) : p.border,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(Icons.check_rounded, size: 13, color: p.sky),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? p.textPrimary : p.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _fieldLabel(p, 'Logo'),
                Tooltip(
                  message: _logoName ?? 'Subir logo (opcional)',
                  child: InkWell(
                    onTap: _saving ? null : _pickLogo,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: p.baseBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _logoBytes != null
                          ? Image.memory(_logoBytes!, fit: BoxFit.cover)
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.upload_rounded,
                                  size: 18,
                                  color: p.textMuted,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '+ Subir',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final nameField = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel(p, 'Nombre de la empresa'),
                      TextFormField(
                        controller: _nombre,
                        decoration: const InputDecoration(
                          hintText: 'Nombre comercial o razón social',
                        ),
                      ),
                    ],
                  );
                  final envField = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _fieldLabel(p, 'Ambiente inicial'),
                      Row(
                        children: [
                          ambienteOption('00', 'Pruebas (00)'),
                          const SizedBox(width: 6),
                          ambienteOption('01', 'Producción (01)'),
                        ],
                      ),
                    ],
                  );
                  if (constraints.maxWidth >= 480) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: nameField),
                        const SizedBox(width: 12),
                        Expanded(flex: 2, child: envField),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      nameField,
                      const SizedBox(height: 10),
                      envField,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'NIT'),
                  TextFormField(
                    controller: _nit,
                    style: p.monoStyle(fontSize: 12.5),
                    decoration: const InputDecoration(
                      hintText: 'NIT de la empresa (14 dígitos)',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'NRC'),
                  TextFormField(
                    controller: _nrc,
                    style: p.monoStyle(fontSize: 12.5),
                    decoration: const InputDecoration(
                      hintText: 'NRC de la empresa (6-8 dígitos)',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Código de actividad'),
                  TextFormField(
                    controller: _codAct,
                    style: p.monoStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Actividad económica'),
                  TextFormField(controller: _descAct),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildDireccionFields(p),
        const SizedBox(height: 12),
        _fieldLabel(p, 'Dirección (complemento)'),
        TextFormField(
          controller: _comp,
          decoration: const InputDecoration(
            hintText: 'Colonia, calle, número, referencia',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Teléfono'),
                  TextFormField(
                    controller: _tel,
                    style: p.tabularStyle(fontSize: 12.5),
                    decoration: const InputDecoration(hintText: '2222-0000'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Correo electrónico'),
                  TextFormField(
                    controller: _correo,
                    decoration: const InputDecoration(
                      hintText: 'correo@empresa.com',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2(MegaadminPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MegaadminModalSectionTitle('Configuración operativa y PDF'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Establecimiento (M001)'),
                  TextFormField(
                    controller: _estab,
                    style: p.monoStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Punto de venta (P001)'),
                  TextFormField(
                    controller: _punto,
                    style: p.monoStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _fieldLabel(p, 'Plantilla PDF'),
        DropdownButtonFormField<int>(
          initialValue: widget.plantillas.any(
            (pl) => int.parse(pl['id'].toString()) == _plantillaId,
          )
              ? _plantillaId
              : (widget.plantillas.isNotEmpty
                  ? int.parse(widget.plantillas.first['id'].toString())
                  : null),
          isExpanded: true,
          items: widget.plantillas
              .map(
                (pl) => DropdownMenuItem<int>(
                  value: int.parse(pl['id'].toString()),
                  child: Text(
                    pl['nombre'].toString(),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: _saving
              ? null
              : (v) {
                  if (v != null) setState(() => _plantillaId = v);
                },
        ),
        const SizedBox(height: 18),
        const MegaadminModalSectionTitle('Documentos tributarios habilitados'),
        const SizedBox(height: 4),
        Text(
          'Selecciona los tipos DTE autorizados para esta empresa.',
          style: TextStyle(fontSize: 11.5, color: p.textMuted),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.tiposDte.map((t) {
            final cod = t['codigo'].toString();
            final selected = _dtes.contains(cod);
            final accent = cod == '100' ? p.red : p.primary;
            return InkWell(
              borderRadius: BorderRadius.circular(7),
              onTap: _saving
                  ? null
                  : () => setState(() {
                      if (selected) {
                        _dtes.remove(cod);
                      } else {
                        _dtes.add(cod);
                      }
                    }),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: selected ? accent.withValues(alpha: 0.14) : p.baseBg,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: selected
                        ? accent.withValues(alpha: 0.55)
                        : p.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 16,
                      color: selected ? accent : p.textMuted,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '$cod · ${t['nombre']}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected ? p.textPrimary : p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep3(MegaadminPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MegaadminModalSectionTitle('Administrador inicial (opcional)'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Usuario admin inicial'),
                  TextFormField(
                    controller: _adminUser,
                    decoration: const InputDecoration(hintText: 'Ej. admin'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Contraseña admin (mín. 8)'),
                  TextFormField(
                    controller: _adminPass,
                    obscureText: !_showAdminPass,
                    decoration: InputDecoration(
                      hintText: 'Mínimo 8 caracteres',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showAdminPass
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: p.textMuted,
                        ),
                        onPressed: () =>
                            setState(() => _showAdminPass = !_showAdminPass),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Divider(height: 1, color: p.border),
        ),
        const MegaadminModalSectionTitle(
          'Credenciales fiscales (opcional al crear)',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Usuario API MH'),
                  TextFormField(controller: _usuarioApi),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _fieldLabel(p, 'Clave API MH'),
                  TextFormField(
                    controller: _claveApi,
                    obscureText: !_showApiPass,
                    decoration: InputDecoration(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showApiPass
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                          color: p.textMuted,
                        ),
                        onPressed: () =>
                            setState(() => _showApiPass = !_showApiPass),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _fieldLabel(p, 'Clave del firmador (si aplica)'),
        TextFormField(
          controller: _claveFirmador,
          obscureText: !_showFirmadorPass,
          decoration: InputDecoration(
            suffixIcon: IconButton(
              icon: Icon(
                _showFirmadorPass
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: p.textMuted,
              ),
              onPressed: () =>
                  setState(() => _showFirmadorPass = !_showFirmadorPass),
            ),
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: _saving ? null : _pickFirma,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: p.baseBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _certificadoFirma != null
                    ? p.emerald.withValues(alpha: 0.5)
                    : p.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _certificadoFirma != null
                      ? Icons.verified_user_outlined
                      : Icons.upload_file_outlined,
                  size: 18,
                  color: _certificadoFirma != null ? p.emerald : p.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _certificadoNombre == null
                        ? 'Subir certificado XML de firma (.xml o .crt)'
                        : 'Certificado: $_certificadoNombre',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: _certificadoFirma != null
                          ? p.textPrimary
                          : p.textMuted,
                    ),
                  ),
                ),
                if (_certificadoFirma != null)
                  MegaadminModalTag(label: 'Listo', color: p.emerald),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = MegaadminPalette.of(context);
    return MegaadminModalShell(
      title: 'Nueva empresa',
      subtitle: 'Crea el tenant, su esquema fiscal y su administrador inicial',
      icon: Icons.add_business_outlined,
      tabBar: _buildTabBar(p),
      maxWidth: 740,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_step == 0)
              _buildStep1(p)
            else if (_step == 1)
              _buildStep2(p)
            else
              _buildStep3(p),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: p.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: p.red.withValues(alpha: 0.35)),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(fontSize: 12, color: p.red),
                ),
              ),
            ],
          ],
        ),
      ),
      footerLeading: Text(
        'Paso ${_step + 1} de 3 · ${_stepLabels[_step]}',
        style: p.tabularStyle(fontSize: 11.5, color: p.textMuted),
      ),
      actions: [
        MegaadminModalButton(
          label: 'Cancelar',
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        if (_step > 0)
          MegaadminModalButton(
            label: 'Anterior',
            icon: Icons.arrow_back_rounded,
            onPressed: _saving ? null : () => setState(() => _step--),
          ),
        if (_step < 2)
          MegaadminModalButton(
            label: 'Siguiente',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: _saving ? null : () => setState(() => _step++),
          ),
        MegaadminModalButton(
          label: _saving ? 'Creando…' : 'Crear empresa',
          primary: true,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}

class _ConfigEmpresaDialog extends StatefulWidget {
  const _ConfigEmpresaDialog({
    required this.empresa,
    required this.plantillas,
  });

  final Map<String, dynamic> empresa;
  final List<Map<String, dynamic>> plantillas;

  @override
  State<_ConfigEmpresaDialog> createState() => _ConfigEmpresaDialogState();
}

class _ConfigEmpresaDialogState extends State<_ConfigEmpresaDialog> {
  late final TextEditingController _nombre;
  late final TextEditingController _primario;
  late final TextEditingController _secundario;
  late final TextEditingController _acento;
  late bool _activa;
  late bool _resolucion;
  late int? _plantillaId;
  String? _logoData;
  bool _logoChanged = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.empresa;
    final cfg = e['configuracion'] is Map ? e['configuracion'] as Map : {};
    final col = e['colores'] is Map ? e['colores'] as Map : {};
    _nombre = TextEditingController(text: (e['nombre'] ?? '').toString());
    _primario = TextEditingController(text: (col['primario'] ?? '#1E3A8A').toString());
    _secundario = TextEditingController(text: (col['secundario'] ?? '#0F172A').toString());
    _acento = TextEditingController(text: (col['acento'] ?? '#2563EB').toString());
    _activa = e['activa'] == true;
    _resolucion = cfg['resolucionNumeracionPorTipo'] == true;
    _plantillaId = int.tryParse((e['plantilla_id'] ?? '').toString());
    _logoData = e['imagen']?.toString();
  }

  Future<void> _pickLogo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
      withData: true,
    );
    if (result == null) return;
    final file = result.files.single;
    if (file.bytes == null || file.bytes!.isEmpty || file.bytes!.length > 1_000_000) {
      if (mounted) setState(() => _error = 'El logo debe pesar menos de 1 MB.');
      return;
    }
    final extension = file.extension?.toLowerCase();
    final mime = switch (extension) {
      'png' => 'png',
      'jpg' || 'jpeg' => 'jpeg',
      'webp' => 'webp',
      _ => null,
    };
    if (mime == null) return;
    if (mounted) {
      setState(() {
        _logoData = 'data:image/$mime;base64,${base64Encode(file.bytes!)}';
        _logoChanged = true;
        _error = null;
      });
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _primario.dispose();
    _secundario.dispose();
    _acento.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await readApiResponse(
        apiClient.patch(
          _empresasUri('${widget.empresa['id']}'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'nombre': _nombre.text.trim(),
            'activa': _activa,
            'plantillaId': _plantillaId,
            if (_logoChanged) 'imagen': _logoData,
            'configuracion': {'resolucionNumeracionPorTipo': _resolucion},
            'colores': {
              'primario': _primario.text.trim(),
              'secundario': _secundario.text.trim(),
              'acento': _acento.text.trim(),
            },
          }),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = _errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return WorkDialog(
      title: 'Configurar empresa',
      subtitle: widget.empresa['esquema'].toString(),
      icon: Icons.settings_outlined,
      width: 520,
      busy: _saving,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nombre,
            decoration: const InputDecoration(labelText: 'Nombre'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Builder(builder: (context) {
                final bytes = _decodeLogoDataUri(_logoData);
                if (bytes != null) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      bytes,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, size: 48),
                    ),
                  );
                }
                return Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.image_outlined, color: colors.onSurfaceVariant),
                );
              }),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pickLogo,
                      icon: const Icon(Icons.upload_outlined, size: 17),
                      label: Text(_logoData == null ? 'Subir logo' : 'Cambiar logo'),
                    ),
                    if (_logoData != null)
                      TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () => setState(() {
                                  _logoData = null;
                                  _logoChanged = true;
                                }),
                        icon: Icon(Icons.delete_outline, size: 17, color: colors.error),
                        label: Text('Quitar', style: TextStyle(color: colors.error)),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int?>(
            initialValue: _plantillaId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Plantilla PDF'),
            items: widget.plantillas
                .map(
                  (p) => DropdownMenuItem<int?>(
                    value: int.parse(p['id'].toString()),
                    child: Text(
                      p['nombre'].toString(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _plantillaId = v),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _primario,
                  decoration: const InputDecoration(labelText: 'Color primario (#hex)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _secundario,
                  decoration: const InputDecoration(labelText: 'Color secundario (#hex)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _acento,
                  decoration: const InputDecoration(labelText: 'Color acento (#hex)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Empresa activa'),
            value: _activa,
            onChanged: (v) => setState(() => _activa = v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Resolución numeración por tipo DTE'),
            value: _resolucion,
            onChanged: (v) => setState(() => _resolucion = v),
          ),
          if (_error != null) Text(_error!, style: TextStyle(color: colors.error)),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Guardando…' : 'Guardar'),
        ),
      ],
    );
  }
}

class _DtesEmpresaDialog extends StatefulWidget {
  const _DtesEmpresaDialog({
    required this.empresaId,
    required this.nombre,
    required this.actuales,
    required this.catalogo,
  });

  final int empresaId;
  final String nombre;
  final List<String> actuales;
  final List<Map<String, dynamic>> catalogo;

  @override
  State<_DtesEmpresaDialog> createState() => _DtesEmpresaDialogState();
}

class _DtesEmpresaDialogState extends State<_DtesEmpresaDialog> {
  late final Set<String> _selected = widget.actuales.toSet();
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await readApiResponse(
        apiClient.put(
          _empresasUri('${widget.empresaId}/dtes'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'codigos': _selected.toList()}),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = _errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WorkDialog(
      title: 'DTEs permitidos',
      subtitle: widget.nombre,
      icon: Icons.receipt_long_outlined,
      width: 440,
      busy: _saving,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...widget.catalogo.map((t) {
            final cod = t['codigo'].toString();
            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('$cod · ${t['nombre']}'),
              value: _selected.contains(cod),
              onChanged: (v) => setState(() {
                if (v == true) {
                  _selected.add(cod);
                } else {
                  _selected.remove(cod);
                }
              }),
            );
          }),
          if (_error != null)
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Guardando…' : 'Guardar DTEs'),
        ),
      ],
    );
  }
}

class _CredencialesEmpresaDialog extends StatefulWidget {
  const _CredencialesEmpresaDialog({
    required this.empresaId,
    required this.nombre,
  });

  final int empresaId;
  final String nombre;

  @override
  State<_CredencialesEmpresaDialog> createState() =>
      _CredencialesEmpresaDialogState();
}

class _CredencialesEmpresaDialogState
    extends State<_CredencialesEmpresaDialog> {
  final _usuarioApi = TextEditingController();
  final _claveApi = TextEditingController();
  final _clavePrivada = TextEditingController();
  final _claveFirmador = TextEditingController();
  final _certificado = TextEditingController();
  final _correoUser = TextEditingController();
  final _correoPass = TextEditingController();
  final _correoHost = TextEditingController();
  final _correoPort = TextEditingController();
  String? _certificadoNombre;
  bool _loading = true;
  bool _saving = false;
  bool _showClaveApi = false;
  bool _showClavePrivada = false;
  bool _showClaveFirmador = false;
  bool _showCorreoPass = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await readApiResponse(
        apiClient.get(
          _empresasUri('${widget.empresaId}/credenciales'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted) return;
      final data = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
      setState(() {
        _usuarioApi.text = (data['usuarioApi'] ?? '').toString();
        _claveApi.text = (data['claveApi'] ?? '').toString();
        _clavePrivada.text = (data['clavePrivada'] ?? '').toString();
        _claveFirmador.text = (data['claveFirmador'] ?? '').toString();
        _certificado.text = (data['certificado'] ?? '').toString();
        _certificadoNombre = data['certificadoNombre']?.toString();
        _correoUser.text = (data['correoUsuario'] ?? '').toString();
        _correoPass.text = (data['correoClave'] ?? '').toString();
        _correoHost.text = (data['correoHost'] ?? '').toString();
        _correoPort.text = data['correoPuerto'] != null
            ? data['correoPuerto'].toString()
            : '';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _errMsg(e);
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [
      _usuarioApi,
      _claveApi,
      _clavePrivada,
      _claveFirmador,
      _certificado,
      _correoUser,
      _correoPass,
      _correoHost,
      _correoPort,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickCert() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['crt', 'xml'],
      withData: true,
    );
    if (res == null) return;
    final file = res.files.single;
    final content = file.bytes != null
        ? utf8.decode(file.bytes!, allowMalformed: true)
        : (file.path != null ? await File(file.path!).readAsString() : '');
    if (content.isEmpty) return;
    if (mounted) {
      setState(() {
        _certificado.text = content;
        _certificadoNombre = file.name;
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final body = <String, dynamic>{
        if (_usuarioApi.text.trim().isNotEmpty) 'usuarioApi': _usuarioApi.text.trim(),
        if (_claveApi.text.isNotEmpty) 'claveApi': _claveApi.text,
        if (_clavePrivada.text.isNotEmpty) 'clavePrivada': _clavePrivada.text,
        if (_claveFirmador.text.isNotEmpty) 'claveFirmador': _claveFirmador.text,
        if (_certificado.text.trim().isNotEmpty) 'certificado': _certificado.text.trim(),
        if (_certificadoNombre != null && _certificadoNombre!.isNotEmpty)
          'certificadoNombre': _certificadoNombre,
        if (_correoUser.text.trim().isNotEmpty) 'correoUsuario': _correoUser.text.trim(),
        if (_correoPass.text.isNotEmpty) 'correoClave': _correoPass.text,
        if (_correoHost.text.trim().isNotEmpty) 'correoHost': _correoHost.text.trim(),
        if (int.tryParse(_correoPort.text.trim()) != null)
          'correoPuerto': int.parse(_correoPort.text.trim()),
      };
      await readApiResponse(
        apiClient.put(
          _empresasUri('${widget.empresaId}/credenciales'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode(body),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = _errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return WorkDialog(
      title: 'Certificado y claves (cifrado AES-256)',
      subtitle: '${widget.nombre} · Visualiza o actualiza las credenciales guardadas',
      icon: Icons.vpn_key_outlined,
      width: 580,
      busy: _saving,
      body: _loading
          ? const SizedBox(
              height: 180,
              child: SkeletonShimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SkeletonStaggerItem(index: 0, child: SkeletonBone(height: 44)),
                    SizedBox(height: 10),
                    SkeletonStaggerItem(index: 1, child: SkeletonBone(height: 44)),
                    SizedBox(height: 10),
                    SkeletonStaggerItem(index: 2, child: SkeletonBone(height: 44)),
                  ],
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _usuarioApi,
                        decoration: const InputDecoration(labelText: 'Usuario API MH'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _claveApi,
                        obscureText: !_showClaveApi,
                        decoration: InputDecoration(
                          labelText: 'Clave API MH',
                          suffixIcon: IconButton(
                            tooltip: _showClaveApi ? 'Ocultar' : 'Mostrar',
                            icon: Icon(_showClaveApi ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _showClaveApi = !_showClaveApi),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _clavePrivada,
                        obscureText: !_showClavePrivada,
                        decoration: InputDecoration(
                          labelText: 'Clave privada cert.',
                          suffixIcon: IconButton(
                            tooltip: _showClavePrivada ? 'Ocultar' : 'Mostrar',
                            icon: Icon(_showClavePrivada ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _showClavePrivada = !_showClavePrivada),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _claveFirmador,
                        obscureText: !_showClaveFirmador,
                        decoration: InputDecoration(
                          labelText: 'Clave firmador',
                          suffixIcon: IconButton(
                            tooltip: _showClaveFirmador ? 'Ocultar' : 'Mostrar',
                            icon: Icon(_showClaveFirmador ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _showClaveFirmador = !_showClaveFirmador),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_certificadoNombre != null && _certificadoNombre!.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(Icons.verified_user_outlined, size: 16, color: colors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Certificado actual: $_certificadoNombre',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colors.primary,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _certificado,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Certificado XML (.crt)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pickCert,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Cargar .crt'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _correoHost,
                        decoration: const InputDecoration(labelText: 'SMTP Host'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _correoPort,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Puerto'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _correoUser,
                        decoration: const InputDecoration(labelText: 'Correo SMTP'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _correoPass,
                        obscureText: !_showCorreoPass,
                        decoration: InputDecoration(
                          labelText: 'Clave SMTP',
                          suffixIcon: IconButton(
                            tooltip: _showCorreoPass ? 'Ocultar' : 'Mostrar',
                            icon: Icon(_showCorreoPass ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _showCorreoPass = !_showCorreoPass),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: TextStyle(color: colors.error)),
                ],
              ],
            ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _loading || _saving ? null : _save,
          child: Text(_saving ? 'Cifrando…' : 'Guardar credenciales'),
        ),
      ],
    );
  }
}

class _CorrelativosEmpresaDialog extends StatefulWidget {
  const _CorrelativosEmpresaDialog({
    required this.empresaId,
    required this.nombre,
  });

  final int empresaId;
  final String nombre;

  @override
  State<_CorrelativosEmpresaDialog> createState() =>
      _CorrelativosEmpresaDialogState();
}

class _CorrelativosEmpresaDialogState extends State<_CorrelativosEmpresaDialog> {
  bool _loading = true;
  bool _resetting = false;
  bool _changed = false;
  String? _error;
  int _anioActual = DateTime.now().year;
  String _ambienteActual = '00';
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await readApiResponse(
        apiClient.get(
          _empresasUri('${widget.empresaId}/correlativos'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted) return;
      final data = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
      setState(() {
        _anioActual = int.tryParse((data['anioActual'] ?? '').toString()) ?? DateTime.now().year;
        _ambienteActual = (data['ambienteActual'] ?? '00').toString();
        _rows = ((data['correlativos'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _errMsg(e);
        _loading = false;
      });
    }
  }

  Future<void> _reiniciar({String? tipoDte, required int anio, required String ambiente}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => MegaadminConfirmDialog(
        title: 'Reiniciar correlativo a 1',
        subtitle: 'Año $anio · Ambiente $ambiente',
        message: tipoDte != null
            ? '¿Reiniciar el contador de DTE $tipoDte (año $anio, ambiente $ambiente) para que la próxima factura comience en 1?'
            : '¿Reiniciar todos los contadores del año $anio (ambiente $ambiente) para que comiencen en 1?',
        icon: Icons.restart_alt_rounded,
        confirmLabel: 'Reiniciar',
        danger: true,
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _resetting = true);
    try {
      await readApiResponse(
        apiClient.post(
          _empresasUri('${widget.empresaId}/correlativos/reiniciar'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'anio': anio,
            'ambiente': ambiente,
            if (tipoDte != null) 'tipoDte': tipoDte,
            'valor': 0,
          }),
        ),
      );
      _changed = true;
      if (mounted) {
        ToastService.showSuccess(context, 'Correlativo reiniciado. El próximo iniciará en 1.');
      }
      await _load();
    } catch (e) {
      if (mounted) ToastService.showError(context, _errMsg(e));
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return WorkDialog(
      title: 'Correlativos de ${widget.nombre}',
      subtitle: 'Año $_anioActual · Ambiente ${_ambienteActual == '01' ? 'Producción (01)' : 'Pruebas (00)'} · Se reinician a 1 cada año',
      icon: Icons.pin_outlined,
      width: 640,
      busy: _resetting,
      body: _loading
          ? const SizedBox(
              height: 180,
              child: SkeletonShimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SkeletonStaggerItem(index: 0, child: SkeletonBone(width: 220, height: 14)),
                    SizedBox(height: 12),
                    SkeletonStaggerItem(index: 1, child: SkeletonBone(height: 42)),
                    SizedBox(height: 10),
                    SkeletonStaggerItem(index: 2, child: SkeletonBone(height: 42)),
                  ],
                ),
              ),
            )
          : _error != null
              ? Text(_error!, style: TextStyle(color: colors.error))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Los correlativos se agrupan por año fiscal, ambiente y tipo de DTE. '
                        'Al iniciar un nuevo año, todas las facturas de cada empresa comienzan automáticamente en 1.',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 260,
                      child: _rows.isEmpty
                          ? const Center(child: Text('Aún no se han emitido documentos este año.'))
                          : ListView.separated(
                              itemCount: _rows.length,
                              separatorBuilder: (_, _) => const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final r = _rows[i];
                                final anio = int.tryParse((r['anio'] ?? '').toString()) ?? _anioActual;
                                final amb = (r['ambiente'] ?? '00').toString();
                                final tipo = (r['tipoDte'] ?? '').toString();
                                final ultimo = r['ultimoCorrelativo'] ?? 0;
                                return ListTile(
                                  dense: true,
                                  title: Text('$tipo · ${r['nombre'] ?? ''}'),
                                  subtitle: Text(
                                    'Año $anio · Ambiente ${amb == '01' ? 'Producción (01)' : 'Pruebas (00)'} · ${r['codigoEstablecimiento']}-${r['codigoPuntoEmision']}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppStatusBadge(
                                        label: 'Emitidas: $ultimo',
                                        color: colors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        tooltip: 'Reiniciar a 1',
                                        onPressed: _resetting
                                            ? null
                                            : () => _reiniciar(
                                                  tipoDte: tipo,
                                                  anio: anio,
                                                  ambiente: amb,
                                                ),
                                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
      actions: [
        if (_rows.isNotEmpty)
          TextButton.icon(
            onPressed: _resetting
                ? null
                : () => _reiniciar(anio: _anioActual, ambiente: _ambienteActual),
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: Text('Reiniciar año $_anioActual'),
          ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, _changed),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}

class _UsuariosEmpresaDialog extends StatefulWidget {
  const _UsuariosEmpresaDialog({
    required this.empresaId,
    required this.nombre,
    required this.onCreated,
  });

  final int empresaId;
  final String nombre;
  final VoidCallback onCreated;

  @override
  State<_UsuariosEmpresaDialog> createState() => _UsuariosEmpresaDialogState();
}

class _UsuariosEmpresaDialogState extends State<_UsuariosEmpresaDialog> {
  late Future<List<Map<String, dynamic>>> _future = _fetch();

  Future<List<Map<String, dynamic>>> _fetch() async {
    final res = await readApiResponse(
      apiClient.get(
        _empresasUri('${widget.empresaId}/usuarios'),
        headers: ApiConstants.defaultHeaders,
      ),
    );
    return (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  void _reload() {
    setState(() => _future = _fetch());
    widget.onCreated();
  }

  Future<void> _crear() async {
    final result = await showDialog<({int empresaId, bool saved})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MegaadminUserFormDialog(
        empresas: [
          {'id': widget.empresaId, 'nombre': widget.nombre},
        ],
        initialEmpresaId: widget.empresaId,
        lockEmpresa: true,
      ),
    );
    if (!mounted || result == null || !result.saved) return;
    ToastService.showSuccess(context, 'Usuario creado.');
    _reload();
  }

  Future<void> _editar(Map<String, dynamic> user) async {
    final result = await showDialog<({int empresaId, bool saved})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MegaadminUserFormDialog(
        empresas: [
          {'id': widget.empresaId, 'nombre': widget.nombre},
        ],
        initialEmpresaId: widget.empresaId,
        lockEmpresa: true,
        existingUser: {...user, 'empresa_id': widget.empresaId},
      ),
    );
    if (!mounted || result == null || !result.saved) return;
    ToastService.showSuccess(context, 'Usuario y módulos actualizados.');
    _reload();
  }

  Future<void> _cambiarClave(Map<String, dynamic> user) async {
    final userId = int.tryParse((user['id'] ?? '').toString());
    if (userId == null) return;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MegaadminChangePasswordDialog(
        empresaId: widget.empresaId,
        userId: userId,
        userName: (user['nombre'] ?? '').toString(),
      ),
    );
    if (!mounted || ok != true) return;
    ToastService.showSuccess(context, 'Contraseña actualizada.');
  }

  Future<void> _eliminar(Map<String, dynamic> user) async {
    final userId = int.tryParse((user['id'] ?? '').toString());
    if (userId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => MegaadminConfirmDialog(
        title: 'Eliminar usuario',
        subtitle: widget.nombre,
        message: '¿Eliminar a "${user['nombre']}" de ${widget.nombre}? Esta acción no se puede deshacer.',
        icon: Icons.delete_outline_rounded,
        confirmLabel: 'Eliminar',
        danger: true,
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await readApiResponse(
        apiClient.delete(
          _empresasUri('${widget.empresaId}/usuarios/$userId'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted) return;
      ToastService.showSuccess(context, 'Usuario eliminado.');
      _reload();
    } catch (e) {
      if (mounted) ToastService.showError(context, _errMsg(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return WorkDialog(
      title: 'Usuarios de ${widget.nombre}',
      subtitle: 'Crea cuentas, cambia contraseñas y configura módulos visibles en la app',
      icon: Icons.people_outline,
      width: 640,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _crear,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Crear usuario'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 280,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) return Text(_errMsg(snap.error));
                if (!snap.hasData) {
                  return StaggeredSkeletonList(
                    itemCount: 4,
                    spacing: 8,
                    itemBuilder: (_, index) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Row(
                        children: [
                          const SkeletonBone(width: 34, height: 34, borderRadius: 17),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBone(width: index.isEven ? 150 : 120, height: 13),
                                const SizedBox(height: 4),
                                const SkeletonBone(width: 80, height: 10),
                              ],
                            ),
                          ),
                          const SkeletonBone(width: 68, height: 22, borderRadius: 99),
                        ],
                      ),
                    ),
                  );
                }
                final rows = snap.data!;
                if (rows.isEmpty) return const Center(child: Text('Sin usuarios.'));
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final u = rows[i];
                    final activo = u['activo'] == true;
                    final protegido = u['protegido'] == true;
                    final permisos = (u['permisos'] is List)
                        ? (u['permisos'] as List).map((e) => e.toString()).toList()
                        : const <String>[];
                    final modulos = MegaadminModuleAccess.fromPermisos(
                      (u['rol'] ?? '').toString(),
                      permisos,
                    );
                    return ListTile(
                      dense: true,
                      title: Row(
                        children: [
                          Text(u['nombre'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(width: 8),
                          AppStatusBadge(
                            label: activo ? 'Activo' : 'Inactivo',
                            color: activo ? const Color(0xFF087A55) : colors.error,
                          ),
                          if (protegido) ...[
                            const SizedBox(width: 6),
                            const AppStatusBadge(
                              label: 'Protegido',
                              color: Color(0xFF6B7280),
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        'Rol: ${u['rol']} · Módulos: ${modulos.map((m) => m.label).join(', ')}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Editar módulos y cuenta',
                            onPressed: () => _editar(u),
                            icon: const Icon(Icons.tune_rounded, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Cambiar contraseña',
                            onPressed: () => _cambiarClave(u),
                            icon: const Icon(Icons.lock_reset_rounded, size: 18),
                          ),
                          if (!protegido)
                            IconButton(
                              tooltip: 'Eliminar usuario',
                              onPressed: () => _eliminar(u),
                              icon: Icon(Icons.delete_outline, size: 18, color: colors.error),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
