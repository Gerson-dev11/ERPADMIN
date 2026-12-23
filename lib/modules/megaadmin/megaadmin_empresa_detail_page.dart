import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/app_skeleton.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_ui.dart';
import 'package:frenzos/modules/megaadmin/megaadmin_user_modules.dart';

Uri _empUri([String path = '']) => Uri.parse(
  path.isEmpty
      ? '${ApiConstants.baseUrl}/megaadmin/empresas'
      : '${ApiConstants.baseUrl}/megaadmin/empresas/$path',
);

String _empErr(Object? e) =>
    e is ApiException ? e.message : 'No se pudo completar la operación.';

Uint8List? decodeEmpresaLogo(Object? raw) {
  final text = raw?.toString() ?? '';
  final idx = text.indexOf('base64,');
  if (idx == -1) return null;
  try {
    return base64Decode(text.substring(idx + 7));
  } catch (_) {
    return null;
  }
}

Color _parseHexColor(String text, Color fallback) {
  final clean = text.trim().replaceFirst('#', '');
  if (clean.length != 6 && clean.length != 8) return fallback;
  final parsed = int.tryParse(clean, radix: 16);
  if (parsed == null) return fallback;
  return Color(clean.length == 6 ? (0xFF000000 | parsed) : parsed);
}

const _activityIcons = <String, IconData>{
  'menu_book': Icons.menu_book_rounded,
  'inventory_2': Icons.inventory_2_rounded,
  'store': Icons.store_rounded,
  'local_shipping': Icons.local_shipping_rounded,
  'shopping_bag': Icons.shopping_bag_rounded,
  'work': Icons.work_rounded,
};

String _activityAcronym(Map<String, dynamic> activity) {
  final saved = (activity['acronimo'] ?? '').toString().trim();
  if (saved.isNotEmpty) return saved;
  final description = (activity['descripcion'] ?? '').toString();
  if (description.contains('LIBRO')) return 'LIBRERÍA';
  if (description.contains('ENCOMIENDA')) return 'ENCOMIENDAS';
  return 'ACTIVIDAD';
}

class MegaadminEmpresaDetailPage extends StatefulWidget {
  const MegaadminEmpresaDetailPage({
    super.key,
    required this.empresa,
    required this.tiposDte,
    required this.plantillas,
    this.actividadesEconomicas = const [],
    this.direcciones = const [],
  });

  final Map<String, dynamic> empresa;
  final List<Map<String, dynamic>> tiposDte;
  final List<Map<String, dynamic>> plantillas;
  final List<Map<String, dynamic>> actividadesEconomicas;
  final List<Map<String, dynamic>> direcciones;

  @override
  State<MegaadminEmpresaDetailPage> createState() =>
      _MegaadminEmpresaDetailPageState();
}

class _MegaadminEmpresaDetailPageState
    extends State<MegaadminEmpresaDetailPage> {
  late Map<String, dynamic> _empresa;
  bool _dirty = false;
  bool _cambiandoAmbiente = false;
  bool _cambiandoActiva = false;

  late List<Map<String, dynamic>> _actividadesCatalogo;
  late List<Map<String, dynamic>> _direccionesCatalogo;

  late String _nombreComercial;
  late String _razonSocial;
  late String _ambiente;
  late bool _activa;
  late String? _logoData;
  late int? _plantillaId;
  late String _primarioHex;
  late String _secundarioHex;
  late String _acentoHex;

  @override
  void initState() {
    super.initState();
    _empresa = Map<String, dynamic>.from(widget.empresa);
    _actividadesCatalogo = widget.actividadesEconomicas;
    _direccionesCatalogo = widget.direcciones;
    final cfg = _empresa['configuracion'] is Map
        ? Map<String, dynamic>.from(_empresa['configuracion'] as Map)
        : <String, dynamic>{};
    final colores = _empresa['colores'] is Map
        ? Map<String, dynamic>.from(_empresa['colores'] as Map)
        : <String, dynamic>{};
    _razonSocial = (cfg['nombre'] ?? _empresa['nombre'] ?? '').toString();
    _nombreComercial =
        (cfg['nombreComercial'] ?? _empresa['nombre'] ?? _razonSocial)
            .toString();
    _ambiente = (_empresa['ambiente'] ?? cfg['ambiente'] ?? '00').toString();
    _activa = _empresa['activa'] == true;
    _logoData = _empresa['imagen']?.toString();
    _plantillaId = int.tryParse((_empresa['plantilla_id'] ?? '').toString());
    _primarioHex = (colores['primario'] ?? '#1E3A8A').toString();
    _secundarioHex = (colores['secundario'] ?? '#0F172A').toString();
    _acentoHex = (colores['acento'] ?? '#2563EB').toString();

    if (_actividadesCatalogo.isEmpty || _direccionesCatalogo.isEmpty) {
      _loadMissingCatalogs();
    }
  }

  Future<void> _loadMissingCatalogs() async {
    try {
      final res = await readApiResponse(
        apiClient.get(
          _empUri('catalogos'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted || res is! Map) return;
      setState(() {
        if (_actividadesCatalogo.isEmpty) {
          _actividadesCatalogo = ((res['actividadesEconomicas'] as List?) ?? [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
        if (_direccionesCatalogo.isEmpty) {
          _direccionesCatalogo = ((res['direcciones'] as List?) ?? [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      });
    } catch (_) {}
  }

  void _markDirty() => _dirty = true;

  Future<void> _toggleEmpresaActivaGlobal(bool next) async {
    if (next == _activa || _cambiandoActiva) return;
    setState(() => _cambiandoActiva = true);
    try {
      final empId = int.parse(_empresa['id'].toString());
      await readApiResponse(
        apiClient.patch(
          _empUri('$empId'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'activa': next}),
        ),
      );
      if (!mounted) return;
      setState(() {
        _activa = next;
        _empresa['activa'] = next;
        _dirty = true;
      });
      ToastService.showSuccess(
        context,
        next ? 'Empresa activada.' : 'Empresa desactivada.',
      );
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    } finally {
      if (mounted) setState(() => _cambiandoActiva = false);
    }
  }

  Future<void> _cambiarAmbienteGlobal(String nuevo) async {
    if (nuevo == _ambiente || _cambiandoAmbiente) return;
    final esProd = nuevo == '01';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => MegaadminConfirmDialog(
        title: esProd
            ? 'Cambiar a Producción (01)'
            : 'Cambiar a Pruebas (00)',
        subtitle: (_empresa['nombre'] ?? '').toString(),
        message: esProd
            ? 'Los documentos se transmitirán al Ministerio de Hacienda con validez fiscal y se cerrarán las sesiones activas de la empresa.'
            : 'Los documentos se enviarán al ambiente de pruebas (00) sin validez fiscal y se cerrarán las sesiones activas.',
        icon: Icons.warning_amber_rounded,
        confirmLabel: esProd ? 'Activar Producción' : 'Activar Pruebas',
      ),
    );
    if (ok != true) return;
    setState(() => _cambiandoAmbiente = true);
    try {
      final empId = int.parse(_empresa['id'].toString());
      await readApiResponse(
        apiClient.patch(
          _empUri('$empId/ambiente'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'ambiente': nuevo}),
        ),
      );
      if (!mounted) return;
      setState(() {
        _ambiente = nuevo;
        _empresa['ambiente'] = nuevo;
        if (_empresa['configuracion'] is Map) {
          (_empresa['configuracion'] as Map)['ambiente'] = nuevo;
        }
        _dirty = true;
      });
      ToastService.showSuccess(
        context,
        esProd
            ? 'Ambiente cambiado a Producción (01).'
            : 'Ambiente cambiado a Pruebas (00).',
      );
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    } finally {
      if (mounted) setState(() => _cambiandoAmbiente = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final id = int.parse(_empresa['id'].toString());
    final cfg = _empresa['configuracion'] is Map
        ? Map<String, dynamic>.from(_empresa['configuracion'] as Map)
        : <String, dynamic>{};
    final esProd = _ambiente == '01';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_dirty);
      },
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          backgroundColor: colors.surfaceContainerLow,
          appBar: AppBar(
            backgroundColor: colors.surface,
            elevation: 0,
            scrolledUnderElevation: 1,
            leading: IconButton(
              tooltip: 'Volver',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).pop(_dirty),
            ),
            titleSpacing: 4,
            title: LayoutBuilder(
              builder: (context, constraints) {
                final compactHeader = constraints.maxWidth < 860;
                final controls = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.only(left: 10, right: 4),
                      decoration: BoxDecoration(
                        color: _activa
                            ? const Color(0xFF16A34A).withValues(alpha: 0.14)
                            : colors.errorContainer.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _activa
                              ? const Color(0xFF16A34A).withValues(alpha: 0.45)
                              : colors.error.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 8,
                            color: _activa ? const Color(0xFF22C55E) : colors.error,
                          ),
                          const SizedBox(width: 6),
                          if (!compactHeader) ...[
                            Text(
                              _activa ? 'Empresa activa' : 'Inactiva',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: _activa
                                    ? const Color(0xFF22C55E)
                                    : colors.error,
                              ),
                            ),
                          ],
                          Transform.scale(
                            scale: 0.8,
                            child: Switch.adaptive(
                              value: _activa,
                              onChanged: _cambiandoActiva
                                  ? null
                                  : _toggleEmpresaActivaGlobal,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SegmentedButton<String>(
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected)) {
                            return esProd
                                ? const Color(0xFF087A55).withValues(alpha: 0.22)
                                : colors.primaryContainer;
                          }
                          return null;
                        }),
                        foregroundColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected)) {
                            return esProd
                                ? const Color(0xFF34D399)
                                : colors.onPrimaryContainer;
                          }
                          return colors.onSurfaceVariant;
                        }),
                      ),
                      segments: [
                        ButtonSegment(
                          value: '00',
                          label: Text(compactHeader ? '00' : 'Pruebas (00)'),
                        ),
                        ButtonSegment(
                          value: '01',
                          label: Text(compactHeader ? '01' : 'Producción (01)'),
                        ),
                      ],
                      selected: {esProd ? '01' : '00'},
                      onSelectionChanged: _cambiandoAmbiente
                          ? null
                          : (sel) => _cambiarAmbienteGlobal(sel.first),
                    ),
                  ],
                );
                return Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _nombreComercial.isEmpty
                                ? _razonSocial
                                : _nombreComercial,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${_razonSocial.isNotEmpty ? '$_razonSocial · ' : ''}ID $id · ${_empresa['esquema']} · NIT ${cfg['nit'] ?? '—'} · NRC ${cfg['nrc'] ?? '—'} · Tel ${cfg['telefono'] ?? '—'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      flex: 0,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: controls,
                      ),
                    ),
                  ],
                );
              },
            ),
            bottom: const TabBar(
              isScrollable: true,
              tabs: [
                Tab(
                  icon: Icon(Icons.settings_outlined, size: 18),
                  text: 'General, DTEs y Credenciales',
                ),
                Tab(
                  icon: Icon(Icons.people_outline_rounded, size: 18),
                  text: 'Usuarios',
                ),
                Tab(
                  icon: Icon(Icons.palette_outlined, size: 18),
                  text: 'Apariencia y Vista Previa PDF',
                ),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _GeneralOperacionTab(
                empresa: _empresa,
                ambiente: _ambiente,
                tiposDte: widget.tiposDte,
                actividadesCatalogo: _actividadesCatalogo,
                direccionesCatalogo: _direccionesCatalogo,
                onEmpresaChanged:
                    ({
                      String? nombreComercial,
                      String? razonSocial,
                      bool? activa,
                      String? logoData,
                      Map<String, dynamic>? configuracion,
                    }) {
                      setState(() {
                        if (nombreComercial != null) {
                          _nombreComercial = nombreComercial;
                        }
                        if (razonSocial != null) _razonSocial = razonSocial;
                        if (activa != null) {
                          _activa = activa;
                          _empresa['activa'] = activa;
                        }
                        if (logoData != null) {
                          _logoData = logoData.isEmpty ? null : logoData;
                          _empresa['imagen'] = _logoData;
                        }
                        if (configuracion != null) {
                          _empresa['configuracion'] = configuracion;
                        }
                      });
                    },
                onSaved: _markDirty,
              ),
              _UsuariosTab(
                empresa: _empresa,
                empresaId: id,
                onChanged: _markDirty,
              ),
              _AparienciaPdfTab(
                empresa: _empresa,
                nombre: _nombreComercial.isEmpty
                    ? _razonSocial
                    : _nombreComercial,
                ambiente: _ambiente,
                logoData: _logoData,
                plantillas: widget.plantillas,
                plantillaId: _plantillaId,
                primarioHex: _primarioHex,
                secundarioHex: _secundarioHex,
                acentoHex: _acentoHex,
                direccionesCatalogo: _direccionesCatalogo,
                onChanged:
                    ({
                      int? plantillaId,
                      String? primarioHex,
                      String? secundarioHex,
                      String? acentoHex,
                    }) {
                      setState(() {
                        if (plantillaId != null) {
                          _plantillaId = plantillaId;
                          _empresa['plantilla_id'] = plantillaId;
                        }
                        if (primarioHex != null) _primarioHex = primarioHex;
                        if (secundarioHex != null) {
                          _secundarioHex = secundarioHex;
                        }
                        if (acentoHex != null) _acentoHex = acentoHex;
                      });
                      _markDirty();
                    },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// TAB 1: GENERAL, DTES Y CREDENCIALES (3 COLUMNAS EN DESKTOP)
// =============================================================================

class _GeneralOperacionTab extends StatefulWidget {
  const _GeneralOperacionTab({
    required this.empresa,
    required this.ambiente,
    required this.tiposDte,
    required this.actividadesCatalogo,
    required this.direccionesCatalogo,
    required this.onEmpresaChanged,
    required this.onSaved,
  });

  final Map<String, dynamic> empresa;
  final String ambiente;
  final List<Map<String, dynamic>> tiposDte;
  final List<Map<String, dynamic>> actividadesCatalogo;
  final List<Map<String, dynamic>> direccionesCatalogo;
  final void Function({
    String? nombreComercial,
    String? razonSocial,
    bool? activa,
    String? logoData,
    Map<String, dynamic>? configuracion,
  })
  onEmpresaChanged;
  final VoidCallback onSaved;

  @override
  State<_GeneralOperacionTab> createState() => _GeneralOperacionTabState();
}

class _GeneralOperacionTabState extends State<_GeneralOperacionTab> {
  // Columna 1: Datos del emisor
  late final TextEditingController _nombreComercial;
  late final TextEditingController _razonSocial;
  late final TextEditingController _nit;
  late final TextEditingController _nrc;
  late final TextEditingController _telefono;
  late final TextEditingController _correo;
  late final TextEditingController _complemento;
  late String _depto;
  late String _munDist;
  String? _logoData;
  bool _logoChanged = false;
  String? _imagenLocalData;
  bool _imagenLocalChanged = false;
  bool _savingEmpresa = false;

  // Actividades económicas
  List<Map<String, dynamic>> _actividades = [];
  bool _loadingExtra = true;

  // Columna 2: Credenciales MH y SMTP
  final _usuarioApi = TextEditingController();
  final _claveApi = TextEditingController();
  final _clavePrivada = TextEditingController();
  final _claveFirmador = TextEditingController();
  final _certificado = TextEditingController();
  final _correoHost = TextEditingController();
  final _correoPort = TextEditingController();
  final _correoUser = TextEditingController();
  final _correoPass = TextEditingController();
  String? _certificadoNombre;
  bool _loadingCreds = true;
  bool _savingCreds = false;
  bool _showClaveApi = false;
  bool _showClavePrivada = false;
  bool _showClaveFirmador = false;
  bool _showCorreoPass = false;
  bool _showXml = false;

  // Columna 3: DTEs y Correlativos
  late final Set<String> _dtesSelected;
  List<Map<String, dynamic>> _correlativos = [];
  bool _loadingCorr = true;
  bool _savingDtes = false;

  int get _empresaId => int.parse(widget.empresa['id'].toString());

  @override
  void initState() {
    super.initState();
    final e = widget.empresa;
    final cfg = e['configuracion'] is Map
        ? Map<String, dynamic>.from(e['configuracion'] as Map)
        : <String, dynamic>{};
    final dir = cfg['direccion'] is Map
        ? Map<String, dynamic>.from(cfg['direccion'] as Map)
        : <String, dynamic>{};

    _razonSocial = TextEditingController(
      text: (cfg['nombre'] ?? e['nombre'] ?? '').toString(),
    );
    _nombreComercial = TextEditingController(
      text: (cfg['nombreComercial'] ?? e['nombre'] ?? '').toString(),
    );
    _nit = TextEditingController(text: (cfg['nit'] ?? '').toString());
    _nrc = TextEditingController(text: (cfg['nrc'] ?? '').toString());
    _telefono = TextEditingController(text: (cfg['telefono'] ?? '').toString());
    _correo = TextEditingController(text: (cfg['correo'] ?? '').toString());
    _complemento = TextEditingController(
      text: (dir['complemento'] ?? '').toString(),
    );
    _depto = (dir['departamento'] ?? '06').toString().padLeft(2, '0');
    final mun = (dir['municipio'] ?? '14').toString().padLeft(2, '0');
    final dist = (dir['distrito'] ?? '01').toString().padLeft(2, '0');
    _munDist = '$mun-$dist';

    _logoData = e['imagen']?.toString();
    _imagenLocalData = e['imagen_local']?.toString();
    _dtesSelected = ((e['tipos_dte'] as List?) ?? [])
        .map((x) => x.toString())
        .toSet();

    _actividades = ((e['actividades'] as List?) ?? [])
        .whereType<Map>()
        .map((x) => Map<String, dynamic>.from(x))
        .toList();
    _correlativos = ((e['correlativos'] as List?) ?? [])
        .whereType<Map>()
        .map((x) => Map<String, dynamic>.from(x))
        .toList();

    _loadAllDetails();
  }

  @override
  void didUpdateWidget(covariant _GeneralOperacionTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ambiente != widget.ambiente) {
      _loadCorrelativos();
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nombreComercial,
      _razonSocial,
      _nit,
      _nrc,
      _telefono,
      _correo,
      _complemento,
      _usuarioApi,
      _claveApi,
      _clavePrivada,
      _claveFirmador,
      _certificado,
      _correoHost,
      _correoPort,
      _correoUser,
      _correoPass,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadAllDetails() async {
    await Future.wait([
      _loadActividadesYEstablecimientos(),
      _loadCredenciales(),
      _loadCorrelativos(),
    ]);
  }

  Future<void> _loadActividadesYEstablecimientos() async {
    try {
      final res = await readApiResponse(
        apiClient.get(
          _empUri('$_empresaId/actividades'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted) return;
      setState(() {
        _actividades = (res as List<dynamic>? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loadingExtra = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loadingExtra = false);
        ToastService.showError(context, _empErr(e));
      }
    }
  }

  Future<void> _loadCredenciales() async {
    setState(() => _loadingCreds = true);
    try {
      final data =
          await readApiResponse(
                apiClient.get(
                  _empUri('$_empresaId/credenciales'),
                  headers: ApiConstants.defaultHeaders,
                ),
              )
              as Map;
      if (!mounted) return;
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
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    } finally {
      if (mounted) setState(() => _loadingCreds = false);
    }
  }

  Future<void> _loadCorrelativos() async {
    setState(() => _loadingCorr = true);
    try {
      final data =
          await readApiResponse(
                apiClient.get(
                  _empUri('$_empresaId/correlativos'),
                  headers: ApiConstants.defaultHeaders,
                ),
              )
              as Map;
      if (!mounted) return;
      final list = ((data['correlativos'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() => _correlativos = list);
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    } finally {
      if (mounted) setState(() => _loadingCorr = false);
    }
  }

  Future<void> _pickLogo() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    final file = res.files.first;
    var bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null || bytes.isEmpty) return;
    if (bytes.length > 900 * 1024) {
      if (mounted) {
        ToastService.showError(
          context,
          'El logo supera 900 KB. Usa una imagen más ligera.',
        );
      }
      return;
    }
    final ext = (file.extension ?? 'png').toLowerCase();
    final mime = ext == 'jpg' || ext == 'jpeg'
        ? 'image/jpeg'
        : ext == 'webp'
        ? 'image/webp'
        : 'image/png';
    final uri = 'data:$mime;base64,${base64Encode(bytes)}';
    setState(() {
      _logoData = uri;
      _logoChanged = true;
    });
    widget.onEmpresaChanged(logoData: uri);
  }

  Future<void> _pickImagenLocal() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null || bytes.isEmpty) return;
    if (bytes.length > 2 * 1024 * 1024) {
      if (mounted) {
        ToastService.showError(
          context,
          'La imagen del local supera 2 MB. Usa una imagen más ligera.',
        );
      }
      return;
    }
    final ext = (file.extension ?? 'jpg').toLowerCase();
    final mime = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
        ? 'image/webp'
        : 'image/jpeg';
    final uri = 'data:$mime;base64,${base64Encode(bytes)}';
    setState(() {
      _imagenLocalData = uri;
      _imagenLocalChanged = true;
    });
  }

  Future<void> _saveEmpresa() async {
    final nomCom = _nombreComercial.text.trim();
    final razSoc = _razonSocial.text.trim();
    if (nomCom.length < 2 || razSoc.length < 2) {
      ToastService.showError(
        context,
        'Ingresa nombre comercial y razón social válidos.',
      );
      return;
    }
    setState(() => _savingEmpresa = true);
    try {
      final cfg = widget.empresa['configuracion'] is Map
          ? Map<String, dynamic>.from(widget.empresa['configuracion'] as Map)
          : <String, dynamic>{};
      final parts = _munDist.split('-');
      final mun = parts.isNotEmpty ? parts[0] : '14';
      final dist = parts.length > 1 ? parts[1] : '01';
      final nextCfg = {
        ...cfg,
        'nombre': razSoc,
        'nombreComercial': nomCom,
        'nit': _nit.text.trim(),
        'nrc': _nrc.text.trim(),
        'telefono': _telefono.text.trim(),
        'correo': _correo.text.trim(),
        'codEstable': (cfg['codEstable'] ?? '0001').toString(),
        'codPuntoVenta': (cfg['codPuntoVenta'] ?? '0001').toString(),
        'resolucionNumeracionPorTipo':
            cfg['resolucionNumeracionPorTipo'] ?? true,
        'direccion': {
          'departamento': _depto,
          'municipio': mun,
          'distrito': dist,
          'complemento': _complemento.text.trim(),
        },
      };
      await readApiResponse(
        apiClient.patch(
          _empUri('$_empresaId'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'nombre': nomCom,
            'configuracion': nextCfg,
            if (_logoChanged) 'imagen': _logoData,
            if (_imagenLocalChanged) 'imagenLocal': _imagenLocalData,
          }),
        ),
      );
      _logoChanged = false;
      if (_imagenLocalChanged) {
        widget.empresa['imagen_local'] = _imagenLocalData;
        _imagenLocalChanged = false;
      }
      widget.onEmpresaChanged(
        nombreComercial: nomCom,
        razonSocial: razSoc,
        configuracion: nextCfg,
      );
      widget.onSaved();
      if (mounted) {
        ToastService.showSuccess(context, 'Datos del emisor guardados.');
      }
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    } finally {
      if (mounted) setState(() => _savingEmpresa = false);
    }
  }

  Future<void> _saveActividades(List<Map<String, dynamic>> nextList) async {
    try {
      final res = await readApiResponse(
        apiClient.put(
          _empUri('$_empresaId/actividades'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'actividades': nextList
                .map(
                  (a) => {
                    'codigo': a['codigo'],
                    'principal': a['principal'] == true,
                    'acronimo': _activityAcronym(a),
                    'icono': _activityIcons.containsKey(a['icono'])
                        ? a['icono']
                        : 'store',
                  },
                )
                .toList(),
          }),
        ),
      );
      if (!mounted) return;
      final saved = (res as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() => _actividades = saved);
      final principal = saved.firstWhere(
        (a) => a['principal'] == true,
        orElse: () => saved.first,
      );
      final cfg = widget.empresa['configuracion'] is Map
          ? Map<String, dynamic>.from(widget.empresa['configuracion'] as Map)
          : <String, dynamic>{};
      cfg['codActividad'] = principal['codigo'];
      cfg['descActividad'] = principal['descripcion'];
      widget.onEmpresaChanged(configuracion: cfg);
      widget.onSaved();
      ToastService.showSuccess(context, 'Actividades económicas actualizadas.');
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    }
  }

  Future<void> _addActividadDialog() async {
    if (_actividades.length >= 3) {
      ToastService.showError(
        context,
        'Solo se permiten máximo 3 actividades económicas.',
      );
      return;
    }
    final existingCodes = _actividades
        .map((a) => a['codigo'].toString())
        .toSet();
    final available = widget.actividadesCatalogo
        .where((a) => !existingCodes.contains(a['codigo'].toString()))
        .toList();
    final searchCtrl = TextEditingController();
    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = searchCtrl.text.trim().toLowerCase();
          final filtered = q.isEmpty
              ? available.take(80).toList()
              : available
                    .where(
                      (a) =>
                          a['codigo'].toString().toLowerCase().contains(q) ||
                          a['descripcion'].toString().toLowerCase().contains(q),
                    )
                    .take(80)
                    .toList();
          final p = MegaadminPalette.of(ctx);
          return MegaadminModalShell(
            title: 'Agregar actividad económica',
            subtitle: 'Busca en el catálogo oficial de Hacienda',
            icon: Icons.category_outlined,
            maxWidth: 560,
            scrollable: false,
            body: SizedBox(
              height: 380,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por código o descripción',
                      prefixIcon: Icon(Icons.search_rounded, size: 18),
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.baseBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.border),
                      ),
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                'Sin coincidencias.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.textMuted,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  Divider(height: 1, color: p.border),
                              itemBuilder: (_, i) {
                                final item = filtered[i];
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    '${item['codigo']} · ${item['descripcion']}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  onTap: () => Navigator.pop(dialogCtx, item),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              MegaadminModalButton(
                label: 'Cancelar',
                onPressed: () => Navigator.pop(dialogCtx),
              ),
            ],
          );
        },
      ),
    );
    searchCtrl.dispose();
    if (picked == null) return;
    final next = [
      ..._actividades,
      {
        'codigo': picked['codigo'],
        'descripcion': picked['descripcion'],
        'principal': _actividades.isEmpty,
      },
    ];
    await _saveActividades(next);
  }

  Future<void> _editActividad(Map<String, dynamic> activity) async {
    final acronym = TextEditingController(text: _activityAcronym(activity));
    var iconName = _activityIcons.containsKey(activity['icono'])
        ? activity['icono'].toString()
        : 'store';
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) {
          final p = MegaadminPalette.of(context);
          return MegaadminModalShell(
            title: 'Editar actividad',
            subtitle: (activity['codigo'] ?? '').toString(),
            icon: Icons.edit_outlined,
            maxWidth: 440,
            body: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  (activity['descripcion'] ?? '').toString(),
                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                ),
                const SizedBox(height: 14),
                Text(
                  'Acrónimo',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 5),
                TextField(
                  controller: acronym,
                  maxLength: 40,
                  decoration: const InputDecoration(counterText: ''),
                ),
                const SizedBox(height: 12),
                Text(
                  'Ícono de Flutter',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 5),
                DropdownButtonFormField<String>(
                  initialValue: iconName,
                  isExpanded: true,
                  items: _activityIcons.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Row(
                            children: [
                              Icon(entry.value, size: 17, color: p.textPrimary),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  entry.key,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) update(() => iconName = value);
                  },
                ),
              ],
            ),
            actions: [
              MegaadminModalButton(
                label: 'Cancelar',
                onPressed: () => Navigator.pop(dialogContext),
              ),
              MegaadminModalButton(
                label: 'Guardar',
                primary: true,
                onPressed: () => Navigator.pop(dialogContext, {
                  'acronimo': acronym.text.trim(),
                  'icono': iconName,
                }),
              ),
            ],
          );
        },
      ),
    );
    acronym.dispose();
    if (result == null) return;
    final next = _actividades
        .map((a) => a['codigo'] == activity['codigo'] ? {...a, ...result} : a)
        .toList();
    await _saveActividades(next);
  }

  Future<void> _pickCertificadoFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['crt', 'xml', 'pem'],
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    final file = res.files.first;
    String content = '';
    if (file.bytes != null) {
      content = utf8.decode(file.bytes!, allowMalformed: true);
    } else if (file.path != null) {
      content = await File(file.path!).readAsString();
    }
    if (!content.contains('<privateKey>')) {
      if (mounted) {
        ToastService.showError(
          context,
          'El archivo no contiene <privateKey>. Verifica el certificado XML.',
        );
      }
      return;
    }
    setState(() {
      _certificado.text = content.trim();
      _certificadoNombre = file.name;
    });
    if (mounted) {
      ToastService.showSuccess(
        context,
        'Certificado "${file.name}" cargado. Presiona Guardar Credenciales.',
      );
    }
  }

  Future<void> _saveCredenciales() async {
    setState(() => _savingCreds = true);
    try {
      await readApiResponse(
        apiClient.put(
          _empUri('$_empresaId/credenciales'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            if (_usuarioApi.text.trim().isNotEmpty)
              'usuarioApi': _usuarioApi.text.trim(),
            if (_claveApi.text.isNotEmpty) 'claveApi': _claveApi.text,
            if (_clavePrivada.text.isNotEmpty)
              'clavePrivada': _clavePrivada.text,
            if (_claveFirmador.text.isNotEmpty)
              'claveFirmador': _claveFirmador.text,
            if (_certificado.text.trim().isNotEmpty) ...{
              'certificado': _certificado.text.trim(),
              if (_certificadoNombre != null && _certificadoNombre!.isNotEmpty)
                'certificadoNombre': _certificadoNombre,
            },
            if (_correoUser.text.trim().isNotEmpty)
              'correoUsuario': _correoUser.text.trim(),
            if (_correoPass.text.isNotEmpty) 'correoClave': _correoPass.text,
            if (_correoHost.text.trim().isNotEmpty)
              'correoHost': _correoHost.text.trim(),
            if (int.tryParse(_correoPort.text.trim()) != null)
              'correoPuerto': int.parse(_correoPort.text.trim()),
          }),
        ),
      );
      widget.onSaved();
      if (mounted) ToastService.showSuccess(context, 'Credenciales guardadas.');
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    } finally {
      if (mounted) setState(() => _savingCreds = false);
    }
  }

  Future<void> _saveDtes() async {
    setState(() => _savingDtes = true);
    try {
      await readApiResponse(
        apiClient.put(
          _empUri('$_empresaId/dtes'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'codigos': _dtesSelected.toList()}),
        ),
      );
      widget.onSaved();
      if (mounted) {
        ToastService.showSuccess(context, 'DTEs permitidos actualizados.');
      }
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    } finally {
      if (mounted) setState(() => _savingDtes = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final logoBytes = decodeEmpresaLogo(_logoData);
    final anio = DateTime.now().year;

    // Build departamentos & municipios/distritos from catalog
    final deptosMap = <String, String>{};
    for (final d in widget.direccionesCatalogo) {
      deptosMap[d['codigo_departamento'].toString()] = d['departamento']
          .toString();
    }
    if (!deptosMap.containsKey(_depto)) deptosMap[_depto] = 'Depto $_depto';

    final munDistMap = <String, String>{};
    for (final d in widget.direccionesCatalogo.where(
      (x) => x['codigo_departamento'].toString() == _depto,
    )) {
      final key =
          '${d['codigo_municipio'].toString().padLeft(2, '0')}-${d['codigo_distrito'].toString().padLeft(2, '0')}';
      munDistMap[key] = '${d['municipio']} / ${d['distrito']}';
    }
    if (!munDistMap.containsKey(_munDist)) {
      munDistMap[_munDist] = 'Mun/Dist $_munDist';
    }

    // COLUMNA 1: DATOS DEL EMISOR
    final col1 = WorkSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Datos del Emisor (Identidad y Operación)',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: logoBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: Image.memory(logoBytes, fit: BoxFit.cover),
                          )
                        : Icon(
                            Icons.image_outlined,
                            color: colors.onSurfaceVariant,
                          ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    onPressed: _pickLogo,
                    child: const Text(
                      '+ Subir logo',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    TextField(
                      controller: _nombreComercial,
                      decoration: const InputDecoration(
                        labelText: 'Nombre Comercial',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _razonSocial,
                      decoration: const InputDecoration(
                        labelText: 'Razón Social / Nombre',
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Builder(
            builder: (_) {
              final localBytes = decodeEmpresaLogo(_imagenLocalData);
              final localUrl =
                  localBytes == null &&
                      (_imagenLocalData?.startsWith('http') ?? false)
                  ? _imagenLocalData!
                  : null;
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.75),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Foto del local para correos (opcional)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: _pickImagenLocal,
                          icon: const Icon(Icons.upload_outlined, size: 15),
                          label: Text(
                            _imagenLocalData == null ||
                                    _imagenLocalData!.isEmpty
                                ? 'Subir'
                                : 'Cambiar',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                        if (_imagenLocalData != null &&
                            _imagenLocalData!.isNotEmpty)
                          IconButton(
                            tooltip: 'Quitar foto del local',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: colors.error,
                            ),
                            onPressed: () => setState(() {
                              _imagenLocalData = null;
                              _imagenLocalChanged = true;
                            }),
                          ),
                      ],
                    ),
                    if (localBytes != null || localUrl != null) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: 110,
                          width: double.infinity,
                          child: localBytes != null
                              ? Image.memory(localBytes, fit: BoxFit.cover)
                              : Image.network(localUrl!, fit: BoxFit.cover),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nit,
                  decoration: const InputDecoration(
                    labelText: 'NIT',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _nrc,
                  decoration: const InputDecoration(
                    labelText: 'NRC',
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _telefono,
                  decoration: const InputDecoration(
                    labelText: 'Teléfono',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _correo,
                  decoration: const InputDecoration(
                    labelText: 'Correo Emisor',
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _complemento,
            decoration: const InputDecoration(
              labelText: 'Dirección (Complemento)',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _depto,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Departamento',
                    isDense: true,
                  ),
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
                  onChanged: (v) {
                    if (v == null) return;
                    final firstChild = widget.direccionesCatalogo
                        .where((x) => x['codigo_departamento'].toString() == v)
                        .firstOrNull;
                    setState(() {
                      _depto = v;
                      if (firstChild != null) {
                        _munDist =
                            '${firstChild['codigo_municipio'].toString().padLeft(2, '0')}-${firstChild['codigo_distrito'].toString().padLeft(2, '0')}';
                      }
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _munDist,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Municipio / Distrito',
                    isDense: true,
                  ),
                  items: munDistMap.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(
                            e.value,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _munDist = v);
                  },
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Actividades Económicas (Máx. 3) - Para Punto de Venta',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _actividades.length >= 3
                    ? null
                    : _addActividadDialog,
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text('Agregar actividad (${_actividades.length}/3)'),
              ),
            ],
          ),
          if (_loadingExtra && _actividades.isEmpty)
            const LinearProgressIndicator(minHeight: 2)
          else
            for (var i = 0; i < _actividades.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _activityIcons[_actividades[i]['icono']] ??
                      Icons.store_rounded,
                  size: 20,
                  color: colors.primary,
                ),
                title: Text(
                  '${_actividades[i]['codigo']} · ${_actividades[i]['descripcion']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                subtitle: Text(
                  _activityAcronym(_actividades[i]),
                  style: TextStyle(fontSize: 10, color: colors.primary),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Editar acrónimo e ícono',
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      onPressed: () => _editActividad(_actividades[i]),
                    ),
                    if (_actividades[i]['principal'] == true)
                      AppStatusBadge(label: 'Principal', color: colors.primary)
                    else
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: () {
                          final next = _actividades
                              .asMap()
                              .entries
                              .map((e) => {...e.value, 'principal': e.key == i})
                              .toList();
                          _saveActividades(next);
                        },
                        icon: const Icon(Icons.star_outline_rounded, size: 14),
                        label: const Text(
                          'Fijar principal',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    if (_actividades.length > 1)
                      IconButton(
                        tooltip: 'Quitar',
                        icon: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: colors.error,
                        ),
                        onPressed: () {
                          final next = List<Map<String, dynamic>>.from(
                            _actividades,
                          )..removeAt(i);
                          if (!next.any((a) => a['principal'] == true) &&
                              next.isNotEmpty) {
                            next[0] = {...next[0], 'principal': true};
                          }
                          _saveActividades(next);
                        },
                      ),
                  ],
                ),
              ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _savingEmpresa ? null : _saveEmpresa,
            icon: const Icon(Icons.save_outlined, size: 18),
            label: Text(_savingEmpresa ? 'Guardando…' : 'Guardar Empresa'),
          ),
        ],
      ),
    );

    // COLUMNA 2: CREDENCIALES API HACIENDA Y SMTP
    final certCargado = _certificado.text.trim().isNotEmpty;
    final col2 = WorkSurface(
      padding: const EdgeInsets.all(16),
      child: _loadingCreds
          ? SkeletonShimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SkeletonStaggerItem(
                    index: 0,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SkeletonBone(width: 235, height: 16, borderRadius: 5),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const SkeletonStaggerItem(
                    index: 1,
                    child: Row(
                      children: [
                        Expanded(child: SkeletonBone(height: 44, borderRadius: 8)),
                        SizedBox(width: 8),
                        Expanded(child: SkeletonBone(height: 44, borderRadius: 8)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const SkeletonStaggerItem(
                    index: 2,
                    child: Row(
                      children: [
                        Expanded(child: SkeletonBone(height: 44, borderRadius: 8)),
                        SizedBox(width: 8),
                        Expanded(child: SkeletonBone(height: 44, borderRadius: 8)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SkeletonStaggerItem(
                    index: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                      child: const Row(
                        children: [
                          SkeletonBone(width: 18, height: 18, borderRadius: 5),
                          SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SkeletonBone(width: 210, height: 12, borderRadius: 4),
                            ),
                          ),
                          SizedBox(width: 8),
                          SkeletonBone(width: 56, height: 22, borderRadius: 999),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const SkeletonStaggerItem(
                    index: 4,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SkeletonBone(width: 176, height: 34, borderRadius: 18),
                        SkeletonBone(width: 82, height: 34, borderRadius: 8),
                      ],
                    ),
                  ),
                  const Divider(height: 22),
                  const SkeletonStaggerItem(
                    index: 5,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SkeletonBone(width: 215, height: 16, borderRadius: 5),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const SkeletonStaggerItem(
                    index: 6,
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: SkeletonBone(height: 44, borderRadius: 8)),
                        SizedBox(width: 8),
                        Expanded(flex: 1, child: SkeletonBone(height: 44, borderRadius: 8)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const SkeletonStaggerItem(
                    index: 7,
                    child: Row(
                      children: [
                        Expanded(child: SkeletonBone(height: 44, borderRadius: 8)),
                        SizedBox(width: 8),
                        Expanded(child: SkeletonBone(height: 44, borderRadius: 8)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const SkeletonStaggerItem(
                    index: 8,
                    child: SkeletonBone(height: 40, borderRadius: 20),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Credenciales API Hacienda (AES-256)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _usuarioApi,
                        decoration: const InputDecoration(
                          labelText: 'Usuario API MH',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _claveApi,
                        obscureText: !_showClaveApi,
                        decoration: InputDecoration(
                          labelText: 'Clave API MH',
                          isDense: true,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _showClaveApi
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                            ),
                            onPressed: () =>
                                setState(() => _showClaveApi = !_showClaveApi),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _clavePrivada,
                        obscureText: !_showClavePrivada,
                        decoration: InputDecoration(
                          labelText: 'Clave privada cert.',
                          isDense: true,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _showClavePrivada
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                            ),
                            onPressed: () => setState(
                              () => _showClavePrivada = !_showClavePrivada,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _claveFirmador,
                        obscureText: !_showClaveFirmador,
                        decoration: InputDecoration(
                          labelText: 'Clave firmador',
                          isDense: true,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _showClaveFirmador
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                            ),
                            onPressed: () => setState(
                              () => _showClaveFirmador = !_showClaveFirmador,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        certCargado
                            ? Icons.verified_user_outlined
                            : Icons.warning_amber_rounded,
                        size: 18,
                        color: certCargado
                            ? const Color(0xFF16A34A)
                            : colors.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          certCargado
                              ? 'Certificado cargado (.crt): ${_certificadoNombre ?? _nit.text}'
                              : 'Sin certificado XML (.crt)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AppStatusBadge(
                        label: certCargado ? 'Válido' : 'Pendiente',
                        color: certCargado
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFD97706),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickCertificadoFile,
                      icon: const Icon(Icons.upload_file_outlined, size: 16),
                      label: const Text('Cargar/Reemplazar .crt'),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _showXml = !_showXml),
                      icon: Icon(
                        _showXml ? Icons.visibility_off : Icons.code_rounded,
                        size: 16,
                      ),
                      label: Text(_showXml ? 'Ocultar XML' : 'Ver XML'),
                    ),
                  ],
                ),
                if (_showXml) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _certificado,
                    maxLines: 5,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'XML del certificado',
                      isDense: true,
                    ),
                  ),
                ],
                const Divider(height: 22),
                Text(
                  'Configuración SMTP (Correo DTE)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _correoHost,
                        decoration: const InputDecoration(
                          labelText: 'Host SMTP',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: _correoPort,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Puerto',
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _correoUser,
                        decoration: const InputDecoration(
                          labelText: 'Correo SMTP',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _correoPass,
                        obscureText: !_showCorreoPass,
                        decoration: InputDecoration(
                          labelText: 'Clave SMTP',
                          isDense: true,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _showCorreoPass
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                            ),
                            onPressed: () => setState(
                              () => _showCorreoPass = !_showCorreoPass,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _savingCreds ? null : _saveCredenciales,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    _savingCreds ? 'Guardando…' : 'Guardar Credenciales',
                  ),
                ),
              ],
            ),
    );

    // COLUMNA 3: DTES PERMITIDOS Y CORRELATIVOS FUSIONADOS
    final corrAmbiente = _correlativos
        .where((c) => (c['ambiente'] ?? '00').toString() == widget.ambiente)
        .toList();
    final col3 = WorkSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'DTEs y Correlativos (Año $anio)',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ambiente activo: ${widget.ambiente == '01' ? 'Producción (01)' : 'Pruebas (00)'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          if (_loadingCorr && _correlativos.isEmpty)
            const LinearProgressIndicator(minHeight: 2),
          for (final t in widget.tiposDte) ...[
            Builder(
              builder: (_) {
                final cod = t['codigo'].toString();
                final checked = _dtesSelected.contains(cod);
                final corr = corrAmbiente
                    .where((c) => c['tipoDte'].toString() == cod)
                    .firstOrNull;
                final emitidas = corr?['ultimoCorrelativo'] ?? 0;
                final estab = corr?['codigoEstablecimiento'] ?? 'M001';
                final punto = corr?['codigoPuntoEmision'] ?? 'P001';
                return CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: checked,
                  onChanged: _savingDtes
                      ? null
                      : (v) => setState(() {
                          if (v == true) {
                            _dtesSelected.add(cod);
                          } else {
                            _dtesSelected.remove(cod);
                          }
                        }),
                  title: Text(
                    '$cod · ${t['nombre']}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '$estab-$punto',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  secondary: AppStatusBadge(
                    label: '$emitidas emitidas',
                    color: checked ? colors.primary : colors.onSurfaceVariant,
                  ),
                );
              },
            ),
            const Divider(height: 6),
          ],
          const SizedBox(height: 8),
          Text(
            'El correlativo se reinicia a 1 al inicio de cada año.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _savingDtes ? null : _saveDtes,
            icon: const Icon(Icons.save_outlined, size: 18),
            label: Text(_savingDtes ? 'Guardando…' : 'Guardar DTEs'),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (w >= 1160) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: col1),
                const SizedBox(width: 14),
                Expanded(flex: 4, child: col2),
                const SizedBox(width: 14),
                Expanded(flex: 4, child: col3),
              ],
            ),
          );
        }
        if (w >= 780) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: col1),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [col2, const SizedBox(height: 14), col3],
                  ),
                ),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              col1,
              const SizedBox(height: 14),
              col2,
              const SizedBox(height: 14),
              col3,
            ],
          ),
        );
      },
    );
  }
}

// =============================================================================
// TAB 2: USUARIOS (TABLA COMPACTA DE 1 FILA POR USUARIO)
// =============================================================================

class _UsuariosTab extends StatefulWidget {
  const _UsuariosTab({
    required this.empresa,
    required this.empresaId,
    required this.onChanged,
  });

  final Map<String, dynamic> empresa;
  final int empresaId;
  final VoidCallback onChanged;

  @override
  State<_UsuariosTab> createState() => _UsuariosTabState();
}

class _UsuariosTabState extends State<_UsuariosTab> {
  bool _loading = true;
  String? _error;
  String _search = '';
  int? _filterPuestoId;
  List<Map<String, dynamic>> _rows = [];
  List<Map<String, dynamic>> _establecimientos = [];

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
      final results = await Future.wait([
        readApiResponse(
          apiClient.get(
            _empUri('${widget.empresaId}/usuarios'),
            headers: ApiConstants.defaultHeaders,
          ),
        ),
        readApiResponse(
          apiClient.get(
            _empUri('${widget.empresaId}/establecimientos'),
            headers: ApiConstants.defaultHeaders,
          ),
        ),
      ]);
      if (!mounted) return;
      final data = results[0] as List<dynamic>? ?? [];
      final ests = results[1] as List<dynamic>? ?? [];
      setState(() {
        _rows = data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _establecimientos = ests
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _empErr(e);
        _loading = false;
      });
    }
  }

  Future<void> _createUser() async {
    final result = await showDialog<({int empresaId, bool saved})>(
      context: context,
      builder: (_) => MegaadminUserFormDialog(
        empresas: [widget.empresa],
        initialEmpresaId: widget.empresaId,
        lockEmpresa: true,
        establecimientos: _establecimientos,
      ),
    );
    if (result?.saved == true) {
      widget.onChanged();
      await _load();
    }
  }

  Future<void> _editUser(Map<String, dynamic> user) async {
    final result = await showDialog<({int empresaId, bool saved})>(
      context: context,
      builder: (_) => MegaadminUserFormDialog(
        empresas: [widget.empresa],
        initialEmpresaId: widget.empresaId,
        lockEmpresa: true,
        existingUser: user,
        establecimientos: _establecimientos,
      ),
    );
    if (result?.saved == true) {
      widget.onChanged();
      await _load();
    }
  }

  Future<void> _changePassword(Map<String, dynamic> user) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => MegaadminChangePasswordDialog(
        empresaId: widget.empresaId,
        userId: int.parse(user['id'].toString()),
        userName: (user['nombre'] ?? '').toString(),
      ),
    );
    if (saved == true) widget.onChanged();
  }

  Future<void> _toggleActivo(Map<String, dynamic> user) async {
    final id = int.parse(user['id'].toString());
    final next = !(user['activo'] == true);
    try {
      await readApiResponse(
        apiClient.patch(
          _empUri('${widget.empresaId}/usuarios/$id'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'activo': next}),
        ),
      );
      widget.onChanged();
      await _load();
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    }
  }

  Future<void> _removeUserPuesto(Map<String, dynamic> user) async {
    try {
      await readApiResponse(
        apiClient.patch(
          _empUri('${widget.empresaId}/usuarios/${user['id']}'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'puestoIds': <int>[]}),
        ),
      );
      widget.onChanged();
      await _load();
      if (mounted) {
        ToastService.showSuccess(
          context,
          'Punto de venta quitado. El módulo Punto de venta quedó deshabilitado.',
        );
      }
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    }
  }

  Future<void> _addEstablecimiento() async {
    final codSuc = TextEditingController(text: '0002');
    final nomSuc = TextEditingController(text: 'Sucursal 2');
    final codPto = TextEditingController(text: 'P0002');
    final nomPto = TextEditingController(text: 'Caja 2');
    bool saving = false;
    String? err;

    final created = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final p = MegaadminPalette.of(ctx);
          final labelStyle = TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: p.textMuted,
          );
          return MegaadminModalShell(
            title: 'Agregar Sucursal / Punto de Venta',
            subtitle: 'No se permiten códigos de punto duplicados en la misma sucursal',
            icon: Icons.add_business_outlined,
            maxWidth: 480,
            busy: saving,
            body: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cód. Sucursal (ej. 0002)', style: labelStyle),
                          const SizedBox(height: 5),
                          TextField(
                            controller: codSuc,
                            enabled: !saving,
                            style: p.monoStyle(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Nombre Sucursal', style: labelStyle),
                          const SizedBox(height: 5),
                          TextField(
                            controller: nomSuc,
                            enabled: !saving,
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cód. Punto (ej. P0002)', style: labelStyle),
                          const SizedBox(height: 5),
                          TextField(
                            controller: codPto,
                            enabled: !saving,
                            style: p.monoStyle(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Nombre Punto', style: labelStyle),
                          const SizedBox(height: 5),
                          TextField(
                            controller: nomPto,
                            enabled: !saving,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (err != null) ...[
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
                      err!,
                      style: TextStyle(fontSize: 12, color: p.red),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              MegaadminModalButton(
                label: 'Cancelar',
                onPressed: saving ? null : () => Navigator.pop(dialogCtx),
              ),
              MegaadminModalButton(
                label: saving ? 'Guardando…' : 'Agregar',
                primary: true,
                onPressed: saving
                    ? null
                    : () async {
                        setModalState(() {
                          saving = true;
                          err = null;
                        });
                        try {
                          final res = await readApiResponse(
                            apiClient.post(
                              _empUri('${widget.empresaId}/establecimientos'),
                              headers: ApiConstants.defaultHeaders,
                              body: jsonEncode({
                                'codigoSucursal': codSuc.text.trim(),
                                'nombreSucursal': nomSuc.text.trim(),
                                'codigoPunto': codPto.text.trim(),
                                'nombrePunto': nomPto.text.trim(),
                              }),
                            ),
                          );
                          if (dialogCtx.mounted) {
                            Navigator.pop(
                              dialogCtx,
                              Map<String, dynamic>.from(res as Map),
                            );
                          }
                        } catch (e) {
                          setModalState(() {
                            saving = false;
                            err = _empErr(e);
                          });
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
    for (final c in [codSuc, nomSuc, codPto, nomPto]) {
      c.dispose();
    }
    if (created != null && mounted) {
      setState(() => _establecimientos.add(created));
      widget.onChanged();
      ToastService.showSuccess(context, 'Punto de venta agregado.');
    }
  }

  Future<void> _deleteEstablecimiento(Map<String, dynamic> item) async {
    final puestoId = int.tryParse(item['puestoId'].toString());
    if (puestoId == null || item['principal'] == true) return;
    final assigned = _rows
        .where(
          (user) => (user['puestoIds'] as List<dynamic>? ?? []).any(
            (id) => int.tryParse(id.toString()) == puestoId,
          ),
        )
        .toList();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => MegaadminConfirmDialog(
        title: 'Eliminar punto de venta',
        subtitle:
            '${item['codigoSucursal']} · ${item['codigoPunto']}',
        message: assigned.isEmpty
            ? 'Este punto de venta no está ligado a ningún usuario. ¿Deseas eliminarlo?'
            : 'Este punto de venta tiene ${assigned.length} usuario(s) asignado(s): '
                  '${assigned.map((u) => u['nombre']).join(', ')}. Quedarán sin punto de venta '
                  'y no podrán facturar hasta asignarles uno nuevo.',
        icon: Icons.delete_outline_rounded,
        confirmLabel:
            assigned.isEmpty ? 'Sí, eliminar' : 'Sí, eliminar y desvincular',
        danger: true,
      ),
    );
    if (ok != true) return;
    try {
      await readApiResponse(
        apiClient.delete(
          _empUri('${widget.empresaId}/establecimientos/$puestoId'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (!mounted) return;
      setState(
        () => _establecimientos.removeWhere(
          (e) => int.tryParse(e['puestoId'].toString()) == puestoId,
        ),
      );
      widget.onChanged();
      await _load();
      if (mounted) {
        ToastService.showSuccess(context, 'Punto de venta eliminado.');
      }
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final id = int.parse(user['id'].toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => MegaadminConfirmDialog(
        title: 'Eliminar usuario',
        subtitle: (user['nombre'] ?? '').toString(),
        message:
            '¿Eliminar a "${user['nombre']}" de forma permanente? Esta acción no se puede deshacer.',
        icon: Icons.delete_outline_rounded,
        confirmLabel: 'Eliminar',
        danger: true,
      ),
    );
    if (ok != true) return;
    try {
      await readApiResponse(
        apiClient.delete(
          _empUri('${widget.empresaId}/usuarios/$id'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      widget.onChanged();
      await _load();
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (_loading) {
      Widget posVerticalCardSkeleton(int index, bool showBadge) {
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonBone(width: 34, height: 34, borderRadius: 8),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(
                      width: index == 0 ? 156 : 138,
                      height: 13,
                      borderRadius: 4,
                    ),
                    const SizedBox(height: 6),
                    const SkeletonBone(
                      width: 112,
                      height: 10,
                      borderRadius: 4,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const SkeletonBone(
                          width: 68,
                          height: 10,
                          borderRadius: 4,
                        ),
                        const Spacer(),
                        if (showBadge)
                          const SkeletonBone(
                            width: 56,
                            height: 18,
                            borderRadius: 999,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      Widget userRowSkeleton(int index) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.35),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 20,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(
                    width: index.isEven ? 92 : 76,
                    height: 13,
                    borderRadius: 4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 15,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(
                    width: index.isEven ? 88 : 64,
                    height: 12,
                    borderRadius: 4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 25,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 152, height: 12, borderRadius: 4),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 12,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 56, height: 22, borderRadius: 999),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                flex: 10,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBone(width: 38, height: 22, borderRadius: 999),
                ),
              ),
              const SizedBox(width: 12),
              const SizedBox(
                width: 184,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SkeletonBone(width: 18, height: 18, borderRadius: 4),
                    SizedBox(width: 14),
                    SkeletonBone(width: 18, height: 18, borderRadius: 999),
                    SizedBox(width: 14),
                    SkeletonBone(width: 18, height: 18, borderRadius: 4),
                    SizedBox(width: 14),
                    SkeletonBone(width: 24, height: 14, borderRadius: 999),
                    SizedBox(width: 14),
                    SkeletonBone(width: 18, height: 18, borderRadius: 4),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      final posPanelSkeleton = SkeletonStaggerItem(
        index: 0,
        child: WorkSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SkeletonBone(width: 196, height: 18, borderRadius: 5),
              const SizedBox(height: 6),
              const SkeletonBone(height: 11, borderRadius: 4),
              const SizedBox(height: 4),
              const Align(
                alignment: Alignment.centerLeft,
                child: SkeletonBone(width: 180, height: 11, borderRadius: 4),
              ),
              const SizedBox(height: 12),
              posVerticalCardSkeleton(0, true),
              const SizedBox(height: 8),
              posVerticalCardSkeleton(1, false),
              const SizedBox(height: 12),
              const SkeletonBone(height: 36, borderRadius: 18),
            ],
          ),
        ),
      );

      final usersPanelSkeleton = SkeletonStaggerItem(
        index: 1,
        child: WorkSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SkeletonBone(
                        width: 112,
                        height: 18,
                        borderRadius: 5,
                      ),
                    ),
                  ),
                  SkeletonBone(width: 142, height: 36, borderRadius: 18),
                ],
              ),
              const SizedBox(height: 14),
              const Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: SkeletonBone(height: 40, borderRadius: 8),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: SkeletonBone(height: 40, borderRadius: 8),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, tableConstraints) {
                  final tableW = tableConstraints.maxWidth > 740
                      ? tableConstraints.maxWidth
                      : 740.0;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    child: SizedBox(
                      width: tableW,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                              border: Border(
                                bottom: BorderSide(
                                  color: colors.outlineVariant
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Expanded(
                                  flex: 20,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: SkeletonBone(
                                      width: 52,
                                      height: 11,
                                      borderRadius: 4,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  flex: 15,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: SkeletonBone(
                                      width: 28,
                                      height: 11,
                                      borderRadius: 4,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  flex: 25,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: SkeletonBone(
                                      width: 88,
                                      height: 11,
                                      borderRadius: 4,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  flex: 12,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: SkeletonBone(
                                      width: 44,
                                      height: 11,
                                      borderRadius: 4,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  flex: 10,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: SkeletonBone(
                                      width: 52,
                                      height: 11,
                                      borderRadius: 4,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12),
                                SizedBox(
                                  width: 184,
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: SkeletonBone(
                                      width: 58,
                                      height: 11,
                                      borderRadius: 4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (var i = 0; i < 4; i++)
                            SkeletonStaggerItem(
                              index: i + 2,
                              child: userRowSkeleton(i),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );

      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SkeletonShimmer(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 960) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 320, child: posPanelSkeleton),
                    const SizedBox(width: 16),
                    Expanded(child: usersPanelSkeleton),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  posPanelSkeleton,
                  const SizedBox(height: 14),
                  usersPanelSkeleton,
                ],
              );
            },
          ),
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: OutlinedButton(
          onPressed: _load,
          child: const Text('Reintentar'),
        ),
      );
    }
    final totalModulos = MegaadminModuleAccess.values.length;
    final visibleRows = _rows.where((u) {
      final matchesText = (u['nombre'] ?? '').toString().toLowerCase().contains(
        _search,
      );
      final matchesPuesto =
          _filterPuestoId == null ||
          (u['puestoIds'] as List<dynamic>? ?? []).any(
            (id) => int.tryParse(id.toString()) == _filterPuestoId,
          );
      return matchesText && matchesPuesto;
    }).toList();

    String formatPosLabel(String codSuc, String nomSuc, String codPto) {
      final suc = nomSuc.trim();
      final cod = codSuc.trim();
      final sucDisplay = (suc.isEmpty || suc.toUpperCase() == cod.toUpperCase())
          ? cod
          : '$cod - $suc';
      return '$sucDisplay · $codPto';
    }

    final headerStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          fontSize: 11,
        );

    final posPanel = WorkSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Puntos de Venta (${_establecimientos.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Varios usuarios pueden compartir el mismo punto de venta. No se permiten códigos duplicados en la misma sucursal.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _establecimientos.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Builder(
              builder: (_) {
                final est = _establecimientos[i];
                final puestoId = int.tryParse(est['puestoId'].toString());
                final isPrincipal = est['principal'] == true;
                final isSelected =
                    puestoId != null && _filterPuestoId == puestoId;
                final userCount = _rows
                    .where(
                      (u) => (u['puestoIds'] as List<dynamic>? ?? []).any(
                        (id) => id.toString() == est['puestoId'].toString(),
                      ),
                    )
                    .length;
                final codSuc = (est['codigoSucursal'] ?? '').toString();
                final nomSuc = (est['nombreSucursal'] ?? '').toString();
                final codPto = (est['codigoPunto'] ?? '').toString();
                final nomPto = (est['nombrePunto'] ?? '').toString();
                final titulo = formatPosLabel(codSuc, nomSuc, codPto);
                return Material(
                  color: isSelected
                      ? colors.primaryContainer.withValues(alpha: 0.25)
                      : colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: puestoId == null
                        ? null
                        : () => setState(
                              () => _filterPuestoId =
                                  isSelected ? null : puestoId,
                            ),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected || isPrincipal
                              ? colors.primary.withValues(
                                  alpha: isSelected ? 0.9 : 0.45,
                                )
                              : colors.outlineVariant,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: isPrincipal
                                  ? colors.primary.withValues(alpha: 0.14)
                                  : colors.surfaceContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              isPrincipal
                                  ? Icons.store_mall_directory_rounded
                                  : Icons.point_of_sale_rounded,
                              size: 18,
                              color: isPrincipal
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titulo,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                ),
                                if (nomPto.trim().isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    nomPto,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: colors.onSurfaceVariant,
                                          fontSize: 11.5,
                                        ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      '$userCount ${userCount == 1 ? 'usuario' : 'usuarios'}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                            fontSize: 11,
                                          ),
                                    ),
                                    const Spacer(),
                                    if (isPrincipal)
                                      AppStatusBadge(
                                        label: 'Principal',
                                        color: colors.primary,
                                      )
                                    else
                                      InkWell(
                                        borderRadius: BorderRadius.circular(6),
                                        onTap: () =>
                                            _deleteEstablecimiento(est),
                                        child: Padding(
                                          padding: const EdgeInsets.all(2),
                                          child: Icon(
                                            Icons.delete_outline_rounded,
                                            size: 17,
                                            color: colors.error,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _addEstablecimiento,
            icon: const Icon(Icons.add_business_outlined, size: 18),
            label: const Text('Agregar sucursal / POS'),
          ),
        ],
      ),
    );

    final usersPanel = WorkSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Usuarios (${_rows.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              FilledButton.icon(
                onPressed: _createUser,
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Nuevo usuario'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar usuario',
                    isDense: true,
                  ),
                  onChanged: (value) =>
                      setState(() => _search = value.toLowerCase().trim()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<int>(
                  initialValue: _filterPuestoId ?? -1,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Punto de venta',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: -1, child: Text('Todos')),
                    ..._establecimientos.map(
                      (e) => DropdownMenuItem(
                        value: int.tryParse(e['puestoId'].toString()) ?? 0,
                        child: Text(
                          '${e['codigoSucursal']} · ${e['codigoPunto']}',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _filterPuestoId = value == -1 ? null : value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, tableConstraints) {
              final tableWidth = tableConstraints.maxWidth > 740
                  ? tableConstraints.maxWidth
                  : 740.0;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          border: Border(
                            bottom: BorderSide(
                              color: colors.outlineVariant
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 20,
                              child: Text('USUARIO', style: headerStyle),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 15,
                              child: Text('ROL', style: headerStyle),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 25,
                              child: Text('PUNTO DE VENTA', style: headerStyle),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 12,
                              child: Text('ESTADO', style: headerStyle),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 10,
                              child: Text('MÓDULOS', style: headerStyle),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 184,
                              child: Text(
                                'ACCIONES',
                                style: headerStyle,
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (visibleRows.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 28,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'No hay usuarios que coincidan con el filtro.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        )
                      else
                        for (final u in visibleRows)
                          Builder(
                            builder: (_) {
                              final activo = u['activo'] == true;
                              final permisos =
                                  (u['permisos'] as List<dynamic>? ?? [])
                                      .map((e) => e.toString())
                                      .where((e) => e.isNotEmpty)
                                      .toList();
                              final modulos = MegaadminModuleAccess.fromPermisos(
                                (u['rol'] ?? '').toString(),
                                permisos,
                              );
                              final hasPuesto =
                                  (u['puestoIds'] as List<dynamic>? ?? [])
                                      .isNotEmpty;
                              final codSuc =
                                  (u['codigoSucursal'] ?? '0001').toString();
                              final nomSuc =
                                  (u['nombreSucursal'] ?? 'Sucursal inicial')
                                      .toString();
                              final codPto =
                                  (u['codigoPunto'] ?? 'P0001').toString();
                              final posText = hasPuesto
                                  ? formatPosLabel(codSuc, nomSuc, codPto)
                                  : 'Sin asignar';

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: colors.outlineVariant
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 20,
                                      child: Text(
                                        (u['nombre'] ?? '').toString(),
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 15,
                                      child: Text(
                                        (u['rol'] ?? '').toString(),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 25,
                                      child: Text(
                                        posText,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 12,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: AppStatusBadge(
                                          label: activo ? 'Activo' : 'Inactivo',
                                          color: activo
                                              ? const Color(0xFF16A34A)
                                              : colors.error,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 10,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Tooltip(
                                          message: modulos
                                              .map((m) => m.label)
                                              .join(', '),
                                          child: AppStatusBadge(
                                            label:
                                                '${modulos.length}/$totalModulos',
                                            color: colors.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 184,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          IconButton(
                                            tooltip: 'Editar',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                            ),
                                            onPressed: () => _editUser(u),
                                          ),
                                          if (hasPuesto)
                                            IconButton(
                                              tooltip: 'Quitar punto de venta',
                                              visualDensity:
                                                  VisualDensity.compact,
                                              icon: const Icon(
                                                Icons.remove_circle_outline,
                                                size: 18,
                                              ),
                                              onPressed: () =>
                                                  _removeUserPuesto(u),
                                            ),
                                          IconButton(
                                            tooltip: 'Cambiar contraseña',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.key_outlined,
                                              size: 18,
                                            ),
                                            onPressed: () => _changePassword(u),
                                          ),
                                          IconButton(
                                            tooltip: activo
                                                ? 'Desactivar'
                                                : 'Activar',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: Icon(
                                              activo
                                                  ? Icons.toggle_on_rounded
                                                  : Icons.toggle_off_outlined,
                                              size: 22,
                                            ),
                                            onPressed: () => _toggleActivo(u),
                                          ),
                                          IconButton(
                                            tooltip: 'Eliminar',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: Icon(
                                              Icons.delete_outline,
                                              size: 18,
                                              color: colors.error,
                                            ),
                                            onPressed: () => _deleteUser(u),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 960) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 320, child: posPanel),
                const SizedBox(width: 16),
                Expanded(child: usersPanel),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              posPanel,
              const SizedBox(height: 14),
              usersPanel,
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// TAB 3: APARIENCIA Y VISTA PREVIA PDF (SPLIT-SCREEN)
// =============================================================================

const _dtePreviewTypes = [
  (code: '01', label: 'Factura', icon: Icons.receipt_outlined),
  (code: '03', label: 'Crédito Fiscal', icon: Icons.business_center_outlined),
  (
    code: '05',
    label: 'Nota de Crédito',
    icon: Icons.assignment_return_outlined,
  ),
  (code: '18', label: 'Retorno', icon: Icons.undo_rounded),
  (code: '100', label: 'Invalidación', icon: Icons.cancel_outlined),
];

class _AparienciaPdfTab extends StatefulWidget {
  const _AparienciaPdfTab({
    required this.empresa,
    required this.nombre,
    required this.ambiente,
    required this.logoData,
    required this.plantillas,
    required this.plantillaId,
    required this.primarioHex,
    required this.secundarioHex,
    required this.acentoHex,
    required this.direccionesCatalogo,
    required this.onChanged,
  });

  final Map<String, dynamic> empresa;
  final String nombre;
  final String ambiente;
  final String? logoData;
  final List<Map<String, dynamic>> plantillas;
  final int? plantillaId;
  final String primarioHex;
  final String secundarioHex;
  final String acentoHex;
  final List<Map<String, dynamic>> direccionesCatalogo;
  final void Function({
    int? plantillaId,
    String? primarioHex,
    String? secundarioHex,
    String? acentoHex,
  })
  onChanged;

  @override
  State<_AparienciaPdfTab> createState() => _AparienciaPdfTabState();
}

class _AparienciaPdfTabState extends State<_AparienciaPdfTab> {
  String _tipoDte = '01';
  List<Map<String, dynamic>> _colorTemplates = [];
  late final TextEditingController _primario;
  late final TextEditingController _secundario;
  late final TextEditingController _acento;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _primario = TextEditingController(text: widget.primarioHex);
    _secundario = TextEditingController(text: widget.secundarioHex);
    _acento = TextEditingController(text: widget.acentoHex);
    _loadColorTemplates();
  }

  Future<void> _loadColorTemplates() async {
    try {
      final id = widget.empresa['id'];
      final data = await readApiResponse(
        apiClient.get(
          _empUri('$id/plantillas-color'),
          headers: ApiConstants.defaultHeaders,
        ),
      );
      if (mounted) {
        setState(
          () => _colorTemplates = (data as List<dynamic>)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList(),
        );
      }
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    }
  }

  Future<void> _addColorTemplate() async {
    final name = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final p = MegaadminPalette.of(dialogContext);
        return MegaadminModalShell(
          title: 'Nueva plantilla de color',
          subtitle: 'Guarda los 3 colores actuales como preset reutilizable',
          icon: Icons.palette_outlined,
          maxWidth: 420,
          body: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Nombre',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(height: 5),
              TextField(
                controller: name,
                maxLength: 80,
                decoration: const InputDecoration(
                  hintText: 'Ej. Corporativo azul',
                  counterText: '',
                ),
              ),
            ],
          ),
          actions: [
            MegaadminModalButton(
              label: 'Cancelar',
              onPressed: () => Navigator.pop(dialogContext),
            ),
            MegaadminModalButton(
              label: 'Crear',
              primary: true,
              onPressed: () => Navigator.pop(dialogContext, name.text.trim()),
            ),
          ],
        );
      },
    );
    name.dispose();
    if (title == null || title.length < 2) return;
    try {
      await readApiResponse(
        apiClient.post(
          _empUri('${widget.empresa['id']}/plantillas-color'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'nombre': title,
            'colores': {
              'primario': _primario.text.trim(),
              'secundario': _secundario.text.trim(),
              'acento': _acento.text.trim(),
            },
          }),
        ),
      );
      await _loadColorTemplates();
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    }
  }

  void _applyColorTemplate(Map<String, dynamic> preset) {
    final colors = Map<String, dynamic>.from(preset['colores'] as Map);
    setState(() {
      _primario.text = (colors['primario'] ?? _primario.text).toString();
      _secundario.text = (colors['secundario'] ?? _secundario.text).toString();
      _acento.text = (colors['acento'] ?? _acento.text).toString();
    });
    widget.onChanged(
      primarioHex: _primario.text,
      secundarioHex: _secundario.text,
      acentoHex: _acento.text,
    );
  }

  @override
  void dispose() {
    _primario.dispose();
    _secundario.dispose();
    _acento.dispose();
    super.dispose();
  }

  Future<void> _saveApariencia() async {
    setState(() => _saving = true);
    try {
      final empId = int.parse(widget.empresa['id'].toString());
      await readApiResponse(
        apiClient.patch(
          _empUri('$empId'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'plantillaId': widget.plantillaId,
            'colores': {
              'primario': _primario.text.trim(),
              'secundario': _secundario.text.trim(),
              'acento': _acento.text.trim(),
            },
          }),
        ),
      );
      if (mounted) {
        ToastService.showSuccess(context, 'Apariencia PDF guardada.');
      }
    } catch (e) {
      if (mounted) ToastService.showError(context, _empErr(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _activeColorKey = 'primario';

  TextEditingController get _activeCtrl => switch (_activeColorKey) {
    'secundario' => _secundario,
    'acento' => _acento,
    _ => _primario,
  };

  Color get _activeFallback => switch (_activeColorKey) {
    'secundario' => const Color(0xFF0F172A),
    'acento' => const Color(0xFF2563EB),
    _ => const Color(0xFF1E3A8A),
  };

  String _toHex(Color c) {
    final argb = c.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  void _applyPickedColor(Color color) {
    final hex = _toHex(color);
    setState(() => _activeCtrl.text = hex);
    switch (_activeColorKey) {
      case 'secundario':
        widget.onChanged(secundarioHex: hex);
      case 'acento':
        widget.onChanged(acentoHex: hex);
      default:
        widget.onChanged(primarioHex: hex);
    }
  }

  Widget _colorRow(
    String keyName,
    String label,
    TextEditingController ctrl,
    Color fallback,
    ValueChanged<String> onHexChanged,
  ) {
    final swatchColor = _parseHexColor(ctrl.text, fallback);
    final selected = _activeColorKey == keyName;
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _activeColorKey = keyName),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: selected
              ? colors.primaryContainer.withValues(alpha: 0.3)
              : null,
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: swatchColor,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: colors.outlineVariant),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  labelText: label,
                  isDense: true,
                  border: InputBorder.none,
                ),
                onTap: () => setState(() => _activeColorKey = keyName),
                onChanged: (v) {
                  setState(() {});
                  onHexChanged(v);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final controls = WorkSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Apariencia PDF (DTE v2)',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (_tipoDte == '100')
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'La invalidación siempre se representa en rojo (#D32F2F).',
                style: TextStyle(fontSize: 11, color: Color(0xFFD32F2F)),
              ),
            )
          else if (_tipoDte == '18')
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'El evento de retorno siempre se representa en rojo (#D32F2F).',
                style: TextStyle(fontSize: 11, color: Color(0xFFD32F2F)),
              ),
            )
          else if (_tipoDte == '05')
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'La nota de crédito siempre se representa en ámbar de devolución (#B45309).',
                style: TextStyle(fontSize: 11, color: Color(0xFFB45309)),
              ),
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            initialValue: widget.plantillaId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Plantilla (5 formatos MH v2)',
              isDense: true,
            ),
            items: widget.plantillas
                .map(
                  (p) => DropdownMenuItem<int?>(
                    value: int.parse(p['id'].toString()),
                    child: Text(p['nombre'].toString()),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) widget.onChanged(plantillaId: v);
            },
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in widget.plantillas)
                ActionChip(
                  label: Text(
                    (p['nombre'] ?? '').toString(),
                    style: const TextStyle(fontSize: 10),
                  ),
                  onPressed: () => widget.onChanged(
                    plantillaId: int.tryParse(p['id'].toString()),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _addColorTemplate,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Agregar nueva plantilla'),
          ),
          if (_colorTemplates.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _colorTemplates
                  .map(
                    (preset) => InputChip(
                      label: Text((preset['nombre'] ?? '').toString()),
                      onPressed: () => _applyColorTemplate(preset),
                      onDeleted: () async {
                        try {
                          await readApiResponse(
                            apiClient.delete(
                              _empUri(
                                '${widget.empresa['id']}/plantillas-color/${preset['id']}',
                              ),
                              headers: ApiConstants.defaultHeaders,
                            ),
                          );
                          await _loadColorTemplates();
                        } catch (e) {
                          if (context.mounted) {
                            ToastService.showError(context, _empErr(e));
                          }
                        }
                      },
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 12),
          _colorRow(
            'primario',
            'Color Primario (#hex)',
            _primario,
            const Color(0xFF1E3A8A),
            (v) => widget.onChanged(primarioHex: v),
          ),
          const SizedBox(height: 8),
          _colorRow(
            'secundario',
            'Color Secundario (#hex)',
            _secundario,
            const Color(0xFF0F172A),
            (v) => widget.onChanged(secundarioHex: v),
          ),
          const SizedBox(height: 8),
          _colorRow(
            'acento',
            'Color Acento (#hex)',
            _acento,
            const Color(0xFF2563EB),
            (v) => widget.onChanged(acentoHex: v),
          ),
          const SizedBox(height: 12),
          _PhotoshopColorPicker(
            color: _parseHexColor(_activeCtrl.text, _activeFallback),
            onChanged: _applyPickedColor,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _saveApariencia,
            icon: const Icon(Icons.save_outlined, size: 18),
            label: Text(_saving ? 'Guardando…' : 'Guardar Apariencia'),
          ),
        ],
      ),
    );

    final previewPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WorkSurface(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in _dtePreviewTypes)
                ChoiceChip(
                  avatar: Icon(
                    item.icon,
                    size: 16,
                    color: _tipoDte == item.code
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                  label: Text('${item.code} · ${item.label}'),
                  selected: _tipoDte == item.code,
                  onSelected: (_) => setState(() => _tipoDte = item.code),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 816,
              child: _DtePdfV2Sheet(
                empresa: widget.empresa,
                nombre: widget.nombre,
                ambiente: widget.ambiente,
                logoData: widget.logoData,
                plantillas: widget.plantillas,
                plantillaId: widget.plantillaId,
                primarioHex: _primario.text,
                secundarioHex: _secundario.text,
                acentoHex: _acento.text,
                tipoDte: _tipoDte,
                direccionesCatalogo: widget.direccionesCatalogo,
              ),
            ),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 320,
                  child: SingleChildScrollView(child: controls),
                ),
                const SizedBox(width: 16),
                Expanded(child: SingleChildScrollView(child: previewPane)),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [controls, const SizedBox(height: 16), previewPane],
          ),
        );
      },
    );
  }
}

class _PhotoshopColorPicker extends StatelessWidget {
  const _PhotoshopColorPicker({required this.color, required this.onChanged});

  final Color color;
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) {
    final hsv = HSVColor.fromColor(color);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const height = 148.0;
            void updateSV(Offset pos) {
              final s = (pos.dx / width).clamp(0.0, 1.0);
              final v = (1.0 - (pos.dy / height)).clamp(0.0, 1.0);
              onChanged(HSVColor.fromAHSV(1, hsv.hue, s, v).toColor());
            }

            return GestureDetector(
              onPanDown: (d) => updateSV(d.localPosition),
              onPanUpdate: (d) => updateSV(d.localPosition),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: height,
                  width: width,
                  child: Stack(
                    children: [
                      CustomPaint(
                        size: Size(width, height),
                        painter: _SvPainter(hsv.hue),
                      ),
                      Positioned(
                        left: (hsv.saturation * width - 7).clamp(
                          0.0,
                          width - 14,
                        ),
                        top: ((1 - hsv.value) * height - 7).clamp(
                          0.0,
                          height - 14,
                        ),
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFFFFFFF),
                              width: 2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const height = 16.0;
            void updateHue(Offset pos) {
              final h = (pos.dx / width).clamp(0.0, 1.0) * 360.0;
              onChanged(
                HSVColor.fromAHSV(1, h, hsv.saturation, hsv.value).toColor(),
              );
            }

            return GestureDetector(
              onPanDown: (d) => updateHue(d.localPosition),
              onPanUpdate: (d) => updateHue(d.localPosition),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: height,
                  width: width,
                  child: Stack(
                    children: [
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFFF0000),
                              Color(0xFFFFFF00),
                              Color(0xFF00FF00),
                              Color(0xFF00FFFF),
                              Color(0xFF0000FF),
                              Color(0xFFFF00FF),
                              Color(0xFFFF0000),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: ((hsv.hue / 360.0) * width - 4).clamp(
                          0.0,
                          width - 8,
                        ),
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 8,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFFFF),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: colors.outlineVariant),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SvPainter extends CustomPainter {
  const _SvPainter(this.hue);
  final double hue;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final hueColor = HSVColor.fromAHSV(1, hue, 1, 1).toColor();
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          colors: [const Color(0xFFFFFFFF), hueColor],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0xFF000000)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _SvPainter oldDelegate) =>
      oldDelegate.hue != hue;
}

class _DtePdfV2Sheet extends StatelessWidget {
  const _DtePdfV2Sheet({
    required this.empresa,
    required this.nombre,
    required this.ambiente,
    required this.logoData,
    required this.plantillas,
    required this.plantillaId,
    required this.primarioHex,
    required this.secundarioHex,
    required this.acentoHex,
    required this.tipoDte,
    this.direccionesCatalogo = const [],
  });

  final Map<String, dynamic> empresa;
  final String nombre;
  final String ambiente;
  final String? logoData;
  final List<Map<String, dynamic>> plantillas;
  final int? plantillaId;
  final String primarioHex;
  final String secundarioHex;
  final String acentoHex;
  final String tipoDte;
  final List<Map<String, dynamic>> direccionesCatalogo;

  String _formatDireccion(Map dir) {
    final comp = (dir['complemento'] ?? '').toString().trim();
    final dep = (dir['departamento'] ?? '').toString().trim().padLeft(2, '0');
    final mun = (dir['municipio'] ?? '').toString().trim().padLeft(2, '0');
    final dist = (dir['distrito'] ?? '').toString().trim().padLeft(2, '0');
    final match = direccionesCatalogo.where((d) {
      return d['codigo_departamento']?.toString().padLeft(2, '0') == dep &&
          d['codigo_municipio']?.toString().padLeft(2, '0') == mun &&
          d['codigo_distrito']?.toString().padLeft(2, '0') == dist;
    }).firstOrNull;
    final parts = <String>[
      if (comp.isNotEmpty) comp,
      if (match != null)
        '${match['distrito']}, ${match['municipio']}, ${match['departamento']}',
    ];
    return parts.isEmpty ? 'San Salvador, El Salvador' : parts.join(' — ');
  }

  String get _versionBadge => switch (tipoDte) {
    '01' => 'Ver.2',
    '03' => 'Ver.4',
    '05' => 'Ver.4',
    '18' => 'Ver.1',
    '100' => 'Ver.3',
    _ => 'Ver.2',
  };

  String get _tipoTitulo => switch (tipoDte) {
    '01' => 'FACTURA',
    '03' => 'COMPROBANTE DE CRÉDITO FISCAL',
    '05' => 'NOTA DE CRÉDITO',
    '18' => 'EVENTO DE RETORNO',
    '100' => 'EVENTO DE INVALIDACIÓN',
    _ => 'FACTURA',
  };

  Widget _kv(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: RichText(
        text: TextSpan(
          style: TextStyle(
            color: color ?? const Color(0xFF111827),
            fontSize: 9.5,
            height: 1.25,
          ),
          children: [
            TextSpan(
              text: '$label ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionBox(String title, Widget child, {Color? borderColor}) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor ?? const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          const SizedBox(height: 5),
          child,
        ],
      ),
    );
  }

  Widget _headerCell(
    String text,
    double width, {
    TextAlign align = TextAlign.center,
  }) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            textAlign: align,
            softWrap: false,
            style: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontWeight: FontWeight.w700,
              fontSize: 8.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dataCell(
    String text,
    double width, {
    TextAlign align = TextAlign.center,
  }) {
    return SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Text(
          text,
          textAlign: align,
          style: const TextStyle(color: Color(0xFF111827), fontSize: 8.8),
        ),
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Color(0xFFCBD5E1), width: 0.7),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 9,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 72,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 9.2,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: valueColor ?? const Color(0xFF111827),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cfg = empresa['configuracion'] is Map
        ? Map<String, dynamic>.from(empresa['configuracion'] as Map)
        : <String, dynamic>{};
    final dir = cfg['direccion'] is Map ? cfg['direccion'] as Map : {};
    final logoBytes = decodeEmpresaLogo(logoData);
    final Color? fixedColor = switch (tipoDte) {
      '100' => const Color(0xFFD32F2F),
      '18' => const Color(0xFFD32F2F),
      '05' => const Color(0xFFB45309),
      _ => null,
    };
    final primario =
        fixedColor ?? _parseHexColor(primarioHex, const Color(0xFF1E3A8A));
    final secundario =
        fixedColor ?? _parseHexColor(secundarioHex, const Color(0xFF0F172A));
    final acento =
        fixedColor ?? _parseHexColor(acentoHex, const Color(0xFF2563EB));

    final plantilla = plantillas.cast<Map<String, dynamic>?>().firstWhere(
      (p) => int.tryParse((p?['id'] ?? '').toString()) == plantillaId,
      orElse: () => null,
    );
    final codigoPlantilla = (plantilla?['codigo'] ?? 'clasica').toString();
    final esProd = ambiente == '01';
    final hoy = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final hora = DateFormat('HH:mm:ss').format(DateTime.now());
    final estab = (cfg['codEstableMH'] ?? 'M001').toString();
    final punto = (cfg['codPuntoVentaMH'] ?? 'P001').toString();
    final razonSocial = (cfg['nombre'] ?? nombre).toString();
    final nit = (cfg['nit'] ?? '0000-000000-000-0').toString();
    final nrc = (cfg['nrc'] ?? '000000-0').toString();
    final actividad = (cfg['descActividad'] ?? 'COMERCIO AL POR MENOR')
        .toString();
    final direccion = _formatDireccion(dir);
    final telefono = (cfg['telefono'] ?? '—').toString();
    final correo = (cfg['correo'] ?? '—').toString();
    const codGen = 'A1B2C3D4-E5F6-4789-9012-ABCDEF123456';
    const codGenOrigen = 'FF54E9DB-79C3-42CE-B432-EC552C97EFB9';
    final numControl = 'DTE-$tipoDte-$estab$punto-000000000000001';
    final selloMh = esProd
        ? '2026PRODSELLO000000000000000000000000001'
        : 'PRUEBAS-SELLO-MH-0001';
    final qrUrl =
        'https://admin.factura.gob.sv/consultaPublica?ambiente=$ambiente&codGen=$codGen&fechaEmi=$hoy';

    final double pad = codigoPlantilla == 'compacta' ? 14 : 20;
    final headerBg = codigoPlantilla == 'ejecutiva' ? secundario : primario;

    Widget brandHeader(String titulo) => Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (logoBytes != null) ...[
          Image.memory(
            logoBytes,
            width: 136,
            height: 68,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 16),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nombre.toUpperCase(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: secundario,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  height: 1.15,
                ),
              ),
              if (razonSocial.trim().isNotEmpty &&
                  razonSocial.trim().toUpperCase() !=
                      nombre.trim().toUpperCase()) ...[
                const SizedBox(height: 2),
                Text(
                  razonSocial,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 9.2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              titulo,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: primario,
                fontWeight: FontWeight.w900,
                fontSize: 14.5,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _versionBadge,
              style: const TextStyle(
                color: Color(0xFF475569),
                fontWeight: FontWeight.w700,
                fontSize: 9.5,
              ),
            ),
          ],
        ),
      ],
    );

    // =========================================================================
    // 100 · EVENTO DE INVALIDACIÓN V3 (PDF página 71 / impresa 68)
    // =========================================================================
    if (tipoDte == '100') {
      return Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(6),
        clipBehavior: Clip.antiAlias,
        color: const Color(0xFFFFFFFF),
        child: Container(
          constraints: const BoxConstraints(minHeight: 1056),
          padding: EdgeInsets.all(pad),
          child: DefaultTextStyle(
            style: TextStyle(
              color: const Color(0xFF111827),
              fontSize: 10,
              fontFamily: codigoPlantilla == 'ejecutiva' ? 'serif' : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!esProd) _testBanner(),
                brandHeader('EVENTO DE INVALIDACIÓN'),
                const SizedBox(height: 12),
                _kv('Código de Generación:', codGen),
                _kv('Fecha y Hora del evento:', '$hoy $hora'),
                _kv('Sello de Recepción:', selloMh, bold: true, color: acento),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _sectionBox(
                        'Identificación del Emisor',
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kv('Nombre:', razonSocial),
                            _kv('NIT:', nit),
                            _kv('Teléfono:', telefono),
                            _kv('Correo Electrónico:', correo),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _sectionBox(
                        'Identificación del Receptor',
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kv('Nombre:', 'CONSUMIDOR FINAL'),
                            _kv(
                              'Tipo de doc. de Identificación:',
                              'DUI   N° de doc. de Identificación: 00000000-0',
                            ),
                            _kv('Correo electrónico:', 'cliente@ejemplo.com'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _sectionBox(
                  'Información relativa al Motivo de Invalidación',
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kv(
                              'Tipo de Invalidación:',
                              '1 - Error en la información del DTE',
                            ),
                            _kv('Motivo:', 'Error en datos del receptor'),
                            _kv(
                              'Nombre de quien realiza el evento:',
                              'Administrador',
                            ),
                            _kv(
                              'Tipo de doc. de Identificación:',
                              'DUI   N°: 00000000-0',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kv(
                              'Nombre de quien solicita el evento:',
                              'Cliente Ejemplo',
                            ),
                            _kv(
                              'Tipo de doc. de Identificación:',
                              'DUI   N°: 00000000-1',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Identificación del Documento/Evento a Invalidar',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 10),
                ),
                const SizedBox(height: 4),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          color: headerBg,
                          child: Row(
                            children: [
                              _headerCell('Tipo DTE/Evento', 105),
                              _headerCell('Código de Generación aplicado', 210),
                              _headerCell('Sello de Recepción', 165),
                              _headerCell('Número de Control', 180),
                              _headerCell('Fecha de Generación', 100),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            _dataCell('01 - Factura', 105),
                            _dataCell(codGenOrigen, 210),
                            _dataCell('2026ORIGINAL00000001', 165),
                            _dataCell(
                              'DTE-01-$estab$punto-000000000000001',
                              180,
                            ),
                            _dataCell(hoy, 100),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _kv('Código de Generación que reemplaza al invalidado:', '—'),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Página 1 de 1',
                    style: TextStyle(fontSize: 9, color: Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // =========================================================================
    // 18 · EVENTO DE RETORNO V1 (PDF página 72 / impresa 69)
    // =========================================================================
    if (tipoDte == '18') {
      return Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(6),
        clipBehavior: Clip.antiAlias,
        color: const Color(0xFFFFFFFF),
        child: Container(
          constraints: const BoxConstraints(minHeight: 1056),
          padding: EdgeInsets.all(pad),
          child: DefaultTextStyle(
            style: TextStyle(
              color: const Color(0xFF111827),
              fontSize: 10,
              fontFamily: codigoPlantilla == 'ejecutiva' ? 'serif' : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!esProd) _testBanner(),
                brandHeader('EVENTO DE RETORNO'),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFF64748B),
                            width: 0.9,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              color: primario.withValues(alpha: 0.14),
                              child: Text(
                                'EVENTO DE RETORNO ($_versionBadge)',
                                style: TextStyle(
                                  color: secundario,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 8.6,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 6,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _kv(
                                            'CÓDIGO DE GENERACIÓN:',
                                            codGen,
                                            bold: true,
                                          ),
                                          _kv(
                                            'SELLO DE RECEPCIÓN:',
                                            selloMh,
                                            bold: true,
                                            color: acento,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      color: const Color(0xFFCBD5E1),
                                    ),
                                    Expanded(
                                      flex: 4,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _kv(
                                            'MODELO DE FACTURACIÓN:',
                                            'Previo',
                                          ),
                                          _kv('TIPO DE TRANSMISIÓN:', 'Normal'),
                                          _kv('FECHA Y HORA:', '$hoy $hora'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    QrImageView(
                      data: qrUrl,
                      version: QrVersions.auto,
                      size: 86,
                      padding: EdgeInsets.zero,
                      backgroundColor: const Color(0xFFFFFFFF),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _sectionBox(
                        'Emisor',
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kv('Nombre:', razonSocial),
                            _kv('NIT:', nit),
                            _kv('Recinto Fiscal:', '—'),
                            _kv('Tipo de Régimen:', '—'),
                            _kv('Régimen de Exportación:', '—'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _sectionBox(
                        'Receptor',
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kv('Nombre:', 'CONSUMIDOR FINAL'),
                            _kv(
                              'Tipo de doc. de Identificación:',
                              'DUI   N°: 00000000-0',
                            ),
                            _kv('Teléfono:', '2222-0000'),
                            _kv('Correo:', 'cliente@ejemplo.com'),
                            _kv('País destino de la exportación:', '—'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _sectionBox(
                  'VENTA POR CUENTA DE TERCEROS',
                  Row(
                    children: [
                      Expanded(child: _kv('NIT:', '—')),
                      Expanded(child: _kv('Nombre del Tercero:', '—')),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                _sectionBox(
                  'DOCUMENTOS RELACIONADOS',
                  Row(
                    children: [
                      Expanded(
                        child: _kv('Tipo de Documento:', '01 - Factura'),
                      ),
                      Expanded(
                        flex: 2,
                        child: _kv('N° de Documento:', codGenOrigen),
                      ),
                      Expanded(child: _kv('Fecha de Documento:', hoy)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          color: headerBg,
                          child: Row(
                            children: [
                              _headerCell('N°', 28),
                              _headerCell('Cód. Gen. DTE', 135),
                              _headerCell('IVA Retenido', 66),
                              _headerCell('Cantidad', 58),
                              _headerCell('Código', 60),
                              _headerCell('Descripción', 130),
                              _headerCell('Unidad', 52),
                              _headerCell('P. Unitario', 66),
                              _headerCell('Desc. Ítem', 66),
                              _headerCell('No Afectos', 68),
                              _headerCell('No Sujetas', 64),
                              _headerCell('Exentas', 58),
                              _headerCell('Gravadas', 64),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            _dataCell('1', 28),
                            _dataCell(codGenOrigen.substring(0, 13), 135),
                            _dataCell('\$0.00', 66, align: TextAlign.right),
                            _dataCell('2', 58),
                            _dataCell('SKU-001', 60),
                            _dataCell(
                              'Retorno de producto',
                              130,
                              align: TextAlign.left,
                            ),
                            _dataCell('59-UND', 52),
                            _dataCell('\$10.00', 66, align: TextAlign.right),
                            _dataCell('\$0.00', 66, align: TextAlign.right),
                            _dataCell('\$0.00', 68, align: TextAlign.right),
                            _dataCell('\$0.00', 64, align: TextAlign.right),
                            _dataCell('\$0.00', 58, align: TextAlign.right),
                            _dataCell('\$20.00', 64, align: TextAlign.right),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: 280,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      children: [
                        _summaryRow('Suma de Ventas:', '\$20.00'),
                        _summaryRow('Suma de operaciones:', '\$20.00'),
                        _summaryRow('Nombre del Tributo:', '\$0.00'),
                        _summaryRow('Total IVA Retenido:', '\$0.00'),
                        _summaryRow('Monto Total de la Operación:', '\$20.00'),
                        _summaryRow('Total Otros Montos no Afectos:', '\$0.00'),
                        _summaryRow(
                          'Total a pagar:',
                          '\$20.00',
                          bold: true,
                          valueColor: primario,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: _kv(
                    'Valor en Letras:',
                    'SON: VEINTE CON 00/100 DÓLARES USD',
                  ),
                ),
                const SizedBox(height: 6),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Página 1 de 1',
                    style: TextStyle(fontSize: 9, color: Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // =========================================================================
    // 01 FACTURA (p.58), 03 CRÉDITO FISCAL (p.59), 05 NOTA DE CRÉDITO (p.61)
    // =========================================================================
    final esCcfONc = tipoDte == '03' || tipoDte == '05';
    final esNc = tipoDte == '05';
    final pUnit = esCcfONc ? '\$8.85' : '\$10.00';
    final gravada = esCcfONc ? '\$17.70' : '\$20.00';

    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      color: const Color(0xFFFFFFFF),
      child: Container(
        constraints: const BoxConstraints(minHeight: 1056),
        padding: EdgeInsets.fromLTRB(pad, pad, pad, pad - 6),
        child: DefaultTextStyle(
          style: TextStyle(
            color: const Color(0xFF111827),
            fontSize: 10,
            fontFamily: codigoPlantilla == 'ejecutiva' ? 'serif' : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!esProd) _testBanner(),
              brandHeader(_tipoTitulo),
              const SizedBox(height: 12),
              // Bloque DTE estilo referencia: Caja con barra superior + todos los IDs MH | QR grande a la derecha
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF64748B),
                          width: 0.9,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            color: primario.withValues(alpha: 0.14),
                            child: Text(
                              'DOCUMENTO TRIBUTARIO ELECTRÓNICO · $_tipoTitulo ($_versionBadge)',
                              style: TextStyle(
                                color: secundario,
                                fontWeight: FontWeight.w800,
                                fontSize: 8.6,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _kv(
                                          'NÚMERO DE CONTROL:',
                                          numControl,
                                          bold: true,
                                        ),
                                        _kv('CÓDIGO DE GENERACIÓN:', codGen),
                                        _kv(
                                          'SELLO DE RECEPCIÓN:',
                                          selloMh,
                                          bold: true,
                                          color: acento,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    color: const Color(0xFFCBD5E1),
                                  ),
                                  Expanded(
                                    flex: 4,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _kv('MODELO DE FACTURACIÓN:', 'Previo'),
                                        _kv('TIPO DE TRANSMISIÓN:', 'Normal'),
                                        _kv(
                                          'FECHA Y HORA:',
                                          '$hoy $hora',
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  QrImageView(
                    data: qrUrl,
                    version: QrVersions.auto,
                    size: 92,
                    padding: EdgeInsets.zero,
                    backgroundColor: const Color(0xFFFFFFFF),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Dos bloques en paralelo con la MISMA altura: EMISOR | RECEPTOR
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  Expanded(
                    child: _sectionBox(
                      'EMISOR',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _kv('Nombre:', razonSocial),
                          _kv('NIT:', nit),
                          _kv('NRC:', nrc),
                          _kv('Actividad económica:', actividad),
                          _kv('Dirección:', direccion),
                          _kv('Teléfono:', telefono),
                          _kv('Correo electrónico:', correo),
                          _kv('Nombre Comercial:', nombre),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _sectionBox(
                      'RECEPTOR',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: esCcfONc
                            ? [
                                _kv(
                                  'Nombre:',
                                  'COMERCIAL EJEMPLO S.A. DE C.V.',
                                ),
                                if (tipoDte == '03')
                                  _kv('NIT:', '0614-120590-101-2')
                                else
                                  _kv(
                                    'Tipo de doc. de Identificación:',
                                    'NIT   N°: 0614-120590-101-2',
                                  ),
                                _kv('NRC:', '123456-7'),
                                _kv(
                                  'Actividad económica:',
                                  'Venta al por mayor de otros productos',
                                ),
                                _kv('Dirección:', 'Col. Escalón, San Salvador'),
                                _kv('Teléfono:', '2222-0000'),
                                _kv(
                                  'Correo electrónico:',
                                  'cliente@ejemplo.com',
                                ),
                                _kv('Nombre Comercial:', 'COMERCIAL EJEMPLO'),
                              ]
                            : [
                                _kv('Nombre:', 'CONSUMIDOR FINAL'),
                                _kv('Tipo de doc. de Identificación:', 'DUI'),
                                _kv(
                                  'N° de doc. de Identificación:',
                                  '00000000-0',
                                ),
                                _kv('NRC:', '—'),
                                _kv('Actividad económica:', '—'),
                                _kv('Dirección:', 'San Salvador, El Salvador'),
                                _kv('Teléfono:', '—'),
                                _kv(
                                  'Correo electrónico:',
                                  'cliente@ejemplo.com',
                                ),
                              ],
                      ),
                    ),
                  ),
                ],
              ),
              ),
              const SizedBox(height: 8),
              // Bloques estructurales del manual (p.58, p.59, p.61)
              _sectionBox(
                'VENTA POR CUENTA DE TERCEROS',
                Row(
                  children: [
                    Expanded(child: _kv('NIT:', '—')),
                    Expanded(flex: 2, child: _kv('Nombre del Tercero:', '—')),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _sectionBox(
                'DOCUMENTOS RELACIONADOS',
                Row(
                  children: [
                    Expanded(
                      child: _kv('Tipo de Documento:', esNc ? '03 - CCF' : '—'),
                    ),
                    Expanded(
                      flex: 2,
                      child: _kv('N° de documento:', esNc ? codGenOrigen : '—'),
                    ),
                    Expanded(
                      child: _kv('Fecha de documento:', esNc ? hoy : '—'),
                    ),
                  ],
                ),
              ),
              if (!esNc) ...[
                const SizedBox(height: 6),
                _sectionBox(
                  'OTROS DOCUMENTOS ASOCIADOS',
                  Row(
                    children: [
                      Expanded(
                        child: _kv('Identificación del documento:', '—'),
                      ),
                      Expanded(child: _kv('Descripción:', '—')),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              // CUERPO: columnas exactas del manual (p.58/59: 11 cols, p.61 NC: 14 cols)
              LayoutBuilder(
                builder: (context, constraints) {
                  final scale = (constraints.maxWidth - 2) / (esNc ? 938 : 742);
                  return Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          color: headerBg,
                          child: Row(
                            children: esNc
                                ? [
                                    _headerCell('N°', 28 * scale),
                                    _headerCell(
                                      'Doc. Relacionado',
                                      108 * scale,
                                    ),
                                    _headerCell('IVA Perc.', 60 * scale),
                                    _headerCell('IVA Ret.', 56 * scale),
                                    _headerCell('Cantidad', 58 * scale),
                                    _headerCell('Unidad', 52 * scale),
                                    _headerCell('Código', 60 * scale),
                                    _headerCell('Descripción', 130 * scale),
                                    _headerCell('P. Unitario', 66 * scale),
                                    _headerCell('Desc. Ítem', 66 * scale),
                                    _headerCell('No Afectos', 68 * scale),
                                    _headerCell('No Sujetas', 64 * scale),
                                    _headerCell('Exentas', 58 * scale),
                                    _headerCell('Gravadas', 64 * scale),
                                  ]
                                : [
                                    _headerCell('N°', 28 * scale),
                                    _headerCell('Cantidad', 58 * scale),
                                    _headerCell('Unidad', 52 * scale),
                                    _headerCell('Código', 62 * scale),
                                    _headerCell('Descripción', 150 * scale),
                                    _headerCell('P. Unitario', 66 * scale),
                                    _headerCell('Desc. Ítem', 66 * scale),
                                    _headerCell('Otros No Afectos', 76 * scale),
                                    _headerCell('No Sujetas', 62 * scale),
                                    _headerCell('Exentas', 58 * scale),
                                    _headerCell('Gravadas', 64 * scale),
                                  ],
                          ),
                        ),
                        Row(
                          children: esNc
                              ? [
                                  _dataCell('1', 28 * scale),
                                  _dataCell(
                                    codGenOrigen.substring(0, 10),
                                    108 * scale,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    60 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    56 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell('2', 58 * scale),
                                  _dataCell('59-UND', 52 * scale),
                                  _dataCell('SKU-001', 60 * scale),
                                  _dataCell(
                                    'Ajuste por devolución',
                                    130 * scale,
                                    align: TextAlign.left,
                                  ),
                                  _dataCell(
                                    pUnit,
                                    66 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    66 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    68 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    64 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    58 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    gravada,
                                    64 * scale,
                                    align: TextAlign.right,
                                  ),
                                ]
                              : [
                                  _dataCell('1', 28 * scale),
                                  _dataCell('2', 58 * scale),
                                  _dataCell('59-UND', 52 * scale),
                                  _dataCell('SKU-001', 62 * scale),
                                  _dataCell(
                                    'PRODUCTO DE EJEMPLO',
                                    150 * scale,
                                    align: TextAlign.left,
                                  ),
                                  _dataCell(
                                    pUnit,
                                    66 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    66 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    76 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    62 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    '\$0.00',
                                    58 * scale,
                                    align: TextAlign.right,
                                  ),
                                  _dataCell(
                                    gravada,
                                    64 * scale,
                                    align: TextAlign.right,
                                  ),
                                ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              // RESUMEN oficial
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: 340,
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Column(
                    children: [
                      _summaryRow('Suma de Ventas:', gravada),
                      _summaryRow(
                        tipoDte == '01'
                            ? 'Sumatoria de ventas:'
                            : 'Suma Total de Operaciones:',
                        gravada,
                      ),
                      if (!esNc) ...[
                        _summaryRow(
                          'Descuento global a ventas no sujetas:',
                          '\$0.00',
                        ),
                        _summaryRow(
                          'Descuento global a ventas exentas:',
                          '\$0.00',
                        ),
                        _summaryRow(
                          'Descuento global a ventas gravadas:',
                          '\$0.00',
                        ),
                      ],
                      _summaryRow(
                        esCcfONc
                            ? 'Nombre del Tributo (IVA 13%) / Valor:'
                            : 'Nombre del Tributo / Valor:',
                        esCcfONc ? '\$2.30' : '\$0.00',
                      ),
                      if (!esNc) _summaryRow('Sub-Total:', gravada),
                      if (tipoDte == '03')
                        _summaryRow('IVA Percibido:', '\$0.00'),
                      if (tipoDte == '03' || tipoDte == '01')
                        _summaryRow('IVA Retenido:', '\$0.00'),
                      _summaryRow('Monto Total de la Operación:', '\$20.00'),
                      if (esNc) ...[
                        _summaryRow('Total IVA Percibido:', '\$0.00'),
                        _summaryRow('Total IVA Retenido:', '\$0.00'),
                      ],
                      _summaryRow('Total Otros Montos No Afectos:', '\$0.00'),
                      _summaryRow(
                        'Total a Pagar:',
                        '\$20.00',
                        bold: true,
                        valueColor: primario,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Bloque inferior oficial: Valor en Letras | Condición de la Operación / Observaciones
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _kv(
                            'Valor en Letras:',
                            'SON: VEINTE CON 00/100 DÓLARES USD',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _kv(
                            'Condición de la Operación:',
                            '1 - Contado',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _kv('Observaciones:', '—'),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Plantilla: ${plantilla?['nombre'] ?? 'Clásica Corporativa (DTE v2)'}',
                    style: const TextStyle(
                      fontSize: 8.8,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const Text(
                    'Página 1 de 1',
                    style: TextStyle(fontSize: 8.8, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _testBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFF59E0B)),
      ),
      child: const Text(
        'AMBIENTE DE PRUEBAS (00) — SIN VALIDEZ FISCAL (MODELO PREVIO)',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFF92400E),
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }
}
