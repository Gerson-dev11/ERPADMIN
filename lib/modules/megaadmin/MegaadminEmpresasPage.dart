import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';
import 'package:frenzos/core/theme/WorkDialog.dart';
import 'package:frenzos/core/theme/WorkSurface.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:frenzos/core/widgets/app_status_badge.dart';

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
  String _ambiente = '00';
  bool _cambiandoAmbiente = false;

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
        _ambiente = (cat['ambienteActual'] ?? '00').toString();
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

  Future<void> _setAmbiente(String nuevo) async {
    if (_cambiandoAmbiente || nuevo == _ambiente) return;
    setState(() => _cambiandoAmbiente = true);
    try {
      await readApiResponse(
        apiClient.patch(
          _empresasUri('ambiente'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({'ambiente': nuevo}),
        ),
      );
      if (!mounted) return;
      setState(() => _ambiente = nuevo);
      ToastService.showSuccess(
        context,
        'Ambiente cambiado a ${nuevo == '01' ? 'Producción (01)' : 'Pruebas (00)'}.',
      );
    } catch (e) {
      if (mounted) ToastService.showError(context, _errMsg(e));
    } finally {
      if (mounted) setState(() => _cambiandoAmbiente = false);
    }
  }

  Future<void> _openCreate() async {
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateEmpresaDialog(
        tiposDte: _tiposDte,
        plantillas: _plantillas,
      ),
    );
    if (created == true && mounted) {
      ToastService.showSuccess(context, 'Empresa creada correctamente.');
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ambiente Hacienda:',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: '00', label: Text('Pruebas (00)')),
                    ButtonSegment(value: '01', label: Text('Producción (01)')),
                  ],
                  selected: {_ambiente},
                  onSelectionChanged: _cambiandoAmbiente
                      ? null
                      : (sel) => _setAmbiente(sel.first),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Actualizar'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _loading ? null : _openCreate,
                  icon: const Icon(Icons.add_business_outlined, size: 18),
                  label: const Text('Nueva empresa'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, style: TextStyle(color: colors.error)),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: _load,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: _empresas.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final emp = _empresas[index];
                        return _EmpresaCard(
                          empresa: emp,
                          tiposDte: _tiposDte,
                          plantillas: _plantillas,
                          onUpdated: _load,
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _EmpresaCard extends StatelessWidget {
  const _EmpresaCard({
    required this.empresa,
    required this.tiposDte,
    required this.plantillas,
    required this.onUpdated,
  });

  final Map<String, dynamic> empresa;
  final List<Map<String, dynamic>> tiposDte;
  final List<Map<String, dynamic>> plantillas;
  final VoidCallback onUpdated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final id = int.parse(empresa['id'].toString());
    final cfg = empresa['configuracion'] is Map
        ? Map<String, dynamic>.from(empresa['configuracion'] as Map)
        : <String, dynamic>{};
    final dtes = ((empresa['tipos_dte'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();
    final estado = (empresa['estado_configuracion'] ?? 'PENDIENTE').toString();
    final activa = empresa['activa'] == true;
    final tieneCert = empresa['tiene_certificado'] == true;
    final tieneApi =
        empresa['tiene_usuario_api'] == true && empresa['tiene_clave_api'] == true;
    final tieneFirm = empresa['tiene_clave_firmador'] == true;

    return WorkSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            empresa['nombre'].toString(),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        AppStatusBadge(
                          label: estado,
                          color: estado == 'ACTIVA'
                              ? const Color(0xFF087A55)
                              : const Color(0xFFD97706),
                        ),
                        const SizedBox(width: 6),
                        AppStatusBadge(
                          label: activa ? 'Activa' : 'Inactiva',
                          color: activa ? colors.primary : colors.error,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID $id · ${empresa['esquema']} · NIT ${cfg['nit'] ?? '—'} · NRC ${cfg['nrc'] ?? '—'} · Usuarios: ${empresa['usuarios_count'] ?? 0}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Documentos: ${empresa['documentos'] ?? 0} · Importe: ${NumberFormat.currency(locale: 'en_US', symbol: r'$').format(double.tryParse(empresa['importe']?.toString() ?? '') ?? 0)} · No aprobados: ${empresa['noAprobados'] ?? 0} · Última fecha: ${empresa['ultimaFecha'] ?? '—'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Chip(
                label: Text('DTEs: ${dtes.isEmpty ? 'Ninguno' : dtes.join(', ')}'),
                visualDensity: VisualDensity.compact,
              ),
              Chip(
                avatar: Icon(
                  tieneCert ? Icons.check_circle : Icons.error_outline,
                  size: 16,
                  color: tieneCert ? const Color(0xFF087A55) : colors.error,
                ),
                label: const Text('Certificado'),
                visualDensity: VisualDensity.compact,
              ),
              Chip(
                avatar: Icon(
                  tieneApi ? Icons.check_circle : Icons.error_outline,
                  size: 16,
                  color: tieneApi ? const Color(0xFF087A55) : colors.error,
                ),
                label: const Text('API MH'),
                visualDensity: VisualDensity.compact,
              ),
              Chip(
                avatar: Icon(
                  tieneFirm ? Icons.check_circle : Icons.info_outline,
                  size: 16,
                  color: tieneFirm ? const Color(0xFF087A55) : colors.onSurfaceVariant,
                ),
                label: const Text('Firmador'),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => _ConfigEmpresaDialog(
                      empresa: empresa,
                      plantillas: plantillas,
                    ),
                  );
                  if (ok == true) onUpdated();
                },
                icon: const Icon(Icons.settings_outlined, size: 17),
                label: const Text('Configurar / Apariencia'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => _DtesEmpresaDialog(
                      empresaId: id,
                      nombre: empresa['nombre'].toString(),
                      actuales: dtes,
                      catalogo: tiposDte,
                    ),
                  );
                  if (ok == true) onUpdated();
                },
                icon: const Icon(Icons.receipt_long_outlined, size: 17),
                label: const Text('DTEs permitidos'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => _CredencialesEmpresaDialog(
                      empresaId: id,
                      nombre: empresa['nombre'].toString(),
                    ),
                  );
                  if (ok == true) onUpdated();
                },
                icon: const Icon(Icons.vpn_key_outlined, size: 17),
                label: const Text('Certificado y claves'),
              ),
              OutlinedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _UsuariosEmpresaDialog(
                    empresaId: id,
                    nombre: empresa['nombre'].toString(),
                    onCreated: onUpdated,
                  ),
                ),
                icon: const Icon(Icons.people_outline, size: 17),
                label: const Text('Usuarios'),
              ),
              OutlinedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _FacturasEmpresaDialog(
                    empresaId: id,
                    nombre: empresa['nombre'].toString(),
                  ),
                ),
                icon: const Icon(Icons.description_outlined, size: 17),
                label: const Text('Facturas'),
              ),
            ],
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
  });

  final List<Map<String, dynamic>> tiposDte;
  final List<Map<String, dynamic>> plantillas;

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
  String? _logoData;
  String? _logoName;
  bool _saving = false;
  String? _error;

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

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final hasCredenciales = _usuarioApi.text.trim().isNotEmpty ||
        _claveApi.text.isNotEmpty || _certificadoFirma != null;
    if (hasCredenciales && (_usuarioApi.text.trim().isEmpty ||
        _claveApi.text.isEmpty || _certificadoFirma == null)) {
      setState(() => _error = 'Completa usuario, clave API y certificado de firma.');
      return;
    }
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
            if (_adminUser.text.trim().isNotEmpty && _adminPass.text.isNotEmpty) ...{
              'adminNombre': _adminUser.text.trim(),
              'adminClave': _adminPass.text,
            },
            if (hasCredenciales) 'credenciales': {
              'usuarioApi': _usuarioApi.text.trim(),
              'claveApi': _claveApi.text,
              'certificado': _certificadoFirma,
              if (_claveFirmador.text.isNotEmpty) 'claveFirmador': _claveFirmador.text,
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
    if (mounted) setState(() {
      _logoData = 'data:image/$mime;base64,${base64Encode(file.bytes!)}';
      _logoName = file.name;
      _error = null;
    });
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
      if (mounted) setState(() => _error = 'El certificado debe pesar menos de 1 MB.');
      return;
    }
    final content = utf8.decode(file.bytes!, allowMalformed: true);
    if (!content.contains('<privateKey>')) {
      if (mounted) setState(() => _error = 'El certificado debe ser XML e incluir la clave privada para firmar DTE.');
      return;
    }
    if (mounted) setState(() {
      _certificadoFirma = content;
      _certificadoNombre = file.name;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return WorkDialog(
      title: 'Nueva empresa',
      subtitle: 'Crea el tenant, su esquema fiscal y su administrador inicial',
      icon: Icons.add_business_outlined,
      width: 640,
      busy: _saving,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nombre,
              decoration: const InputDecoration(labelText: 'Nombre de la empresa'),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Requerido' : null,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickLogo,
              icon: const Icon(Icons.image_outlined),
              label: Text(_logoName == null ? 'Subir logo (opcional)' : 'Logo: $_logoName'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _nit,
                    decoration: const InputDecoration(labelText: 'NIT'),
                    validator: (v) => (v == null || v.trim().length < 9) ? 'Requerido' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _nrc,
                    decoration: const InputDecoration(labelText: 'NRC'),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Requerido' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _codAct,
                    decoration: const InputDecoration(labelText: 'Cód. Actividad'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _descAct,
                    decoration: const InputDecoration(labelText: 'Actividad económica'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _depto,
                    decoration: const InputDecoration(labelText: 'Depto'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _muni,
                    decoration: const InputDecoration(labelText: 'Muni'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _distrito,
                    decoration: const InputDecoration(labelText: 'Distrito'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _comp,
              decoration: const InputDecoration(labelText: 'Dirección (complemento)'),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Requerido' : null,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _tel,
                    decoration: const InputDecoration(labelText: 'Teléfono'),
                    validator: (v) => (v == null || v.trim().length < 6) ? 'Requerido' : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _correo,
                    decoration: const InputDecoration(labelText: 'Correo'),
                    validator: (v) => (v == null || !v.contains('@')) ? 'Correo inválido' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _estab,
                    decoration: const InputDecoration(labelText: 'Establecimiento (M001)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _punto,
                    decoration: const InputDecoration(labelText: 'Punto venta (P001)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _plantillaId,
                    decoration: const InputDecoration(labelText: 'Plantilla PDF'),
                    items: widget.plantillas
                        .map(
                          (p) => DropdownMenuItem(
                            value: int.parse(p['id'].toString()),
                            child: Text(p['nombre'].toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _plantillaId = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: widget.tiposDte.map((t) {
                final cod = t['codigo'].toString();
                return FilterChip(
                  label: Text('$cod · ${t['nombre']}'),
                  selected: _dtes.contains(cod),
                  onSelected: (sel) => setState(() {
                    if (sel) {
                      _dtes.add(cod);
                    } else {
                      _dtes.remove(cod);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _adminUser,
                    decoration: const InputDecoration(
                      labelText: 'Usuario admin inicial (opcional)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _adminPass,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Contraseña admin (mín. 8)',
                    ),
                    validator: (v) {
                      if (_adminUser.text.trim().isNotEmpty && (v ?? '').length < 8) {
                        return 'Mínimo 8 caracteres';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Credenciales fiscales (opcional al crear)',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextFormField(
                controller: _usuarioApi,
                decoration: const InputDecoration(labelText: 'Usuario API MH'),
              )),
              const SizedBox(width: 10),
              Expanded(child: TextFormField(
                controller: _claveApi,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Clave API MH'),
              )),
            ]),
            const SizedBox(height: 10),
            TextFormField(
              controller: _claveFirmador,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Clave del firmador (si aplica)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickFirma,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(_certificadoNombre == null
                  ? 'Subir certificado XML de firma (.xml o .crt)'
                  : 'Certificado: $_certificadoNombre'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: colors.error)),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Creando…' : 'Crear empresa'),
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
          const SizedBox(height: 10),
          DropdownButtonFormField<int?>(
            value: _plantillaId,
            decoration: const InputDecoration(labelText: 'Plantilla PDF'),
            items: widget.plantillas
                .map(
                  (p) => DropdownMenuItem<int?>(
                    value: int.parse(p['id'].toString()),
                    child: Text(p['nombre'].toString()),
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
  bool _saving = false;
  String? _error;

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
    );
    if (res == null || res.files.single.path == null) return;
    final content = await File(res.files.single.path!).readAsString();
    if (mounted) setState(() => _certificado.text = content);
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
    return WorkDialog(
      title: 'Certificado y claves (cifrado AES-256)',
      subtitle: '${widget.nombre} · Deja vacío lo que no desees modificar',
      icon: Icons.vpn_key_outlined,
      width: 560,
      busy: _saving,
      body: Column(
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
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Clave API MH'),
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
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Clave privada cert.'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _claveFirmador,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Clave firmador'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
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
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Clave SMTP'),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Cifrando…' : 'Guardar credenciales'),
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
  final _nombre = TextEditingController();
  final _clave = TextEditingController();
  String _rol = 'vendedor';
  bool _creating = false;

  @override
  void dispose() {
    _nombre.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetch() async {
    final res = await readApiResponse(
      apiClient.get(
        _empresasUri('${widget.empresaId}/usuarios'),
        headers: ApiConstants.defaultHeaders,
      ),
    );
    return (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> _add() async {
    if (_nombre.text.trim().length < 2 || _clave.text.length < 8) {
      ToastService.showError(context, 'Usuario (mín. 2) y contraseña (mín. 8) requeridos.');
      return;
    }
    setState(() => _creating = true);
    try {
      await readApiResponse(
        apiClient.post(
          _empresasUri('${widget.empresaId}/usuarios'),
          headers: ApiConstants.defaultHeaders,
          body: jsonEncode({
            'nombre': _nombre.text.trim(),
            'rol': _rol,
            'clave': _clave.text,
          }),
        ),
      );
      _nombre.clear();
      _clave.clear();
      setState(() => _future = _fetch());
      widget.onCreated();
    } catch (e) {
      if (mounted) ToastService.showError(context, _errMsg(e));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WorkDialog(
      title: 'Usuarios de ${widget.nombre}',
      subtitle: 'Consulta o agrega cuentas directamente en esta empresa',
      icon: Icons.people_outline,
      width: 540,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _nombre,
                  decoration: const InputDecoration(labelText: 'Usuario'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _clave,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Clave (mín. 8)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _rol,
                  items: const [
                    DropdownMenuItem(value: 'administrador', child: Text('Admin')),
                    DropdownMenuItem(value: 'gerente', child: Text('Gerente')),
                    DropdownMenuItem(value: 'vendedor', child: Text('Vendedor')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _rol = v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _creating ? null : _add,
                child: const Text('Agregar'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 240,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) return Text(_errMsg(snap.error));
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final rows = snap.data!;
                if (rows.isEmpty) return const Center(child: Text('Sin usuarios.'));
                return ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final u = rows[i];
                    return ListTile(
                      dense: true,
                      title: Text(u['nombre'].toString()),
                      subtitle: Text('Rol: ${u['rol']}'),
                      trailing: AppStatusBadge(
                        label: u['activo'] == true ? 'Activo' : 'Inactivo',
                        color: u['activo'] == true
                            ? const Color(0xFF087A55)
                            : Theme.of(context).colorScheme.error,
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

class _FacturasEmpresaDialog extends StatelessWidget {
  const _FacturasEmpresaDialog({
    required this.empresaId,
    required this.nombre,
  });

  final int empresaId;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_US', symbol: r'$');
    final future = readApiResponse(
      apiClient.get(
        _empresasUri('$empresaId/facturas'),
        headers: ApiConstants.defaultHeaders,
      ),
    ).then((res) => (res as List).map((e) => Map<String, dynamic>.from(e as Map)).toList());

    return WorkDialog(
      title: 'Facturas de $nombre',
      subtitle: 'Resumen dedicado /api/megaadmin/empresas/$empresaId/facturas',
      icon: Icons.description_outlined,
      width: 680,
      body: SizedBox(
        height: 320,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: future,
          builder: (context, snap) {
            if (snap.hasError) return Text(_errMsg(snap.error));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final rows = snap.data!;
            if (rows.isEmpty) return const Center(child: Text('Sin facturas registradas.'));
            return ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final f = rows[i];
                final total = double.tryParse((f['total'] ?? 0).toString()) ?? 0;
                return ListTile(
                  dense: true,
                  title: Text('${f['tipoDte']} · ${f['numero_control'] ?? f['codigo_generacion']}'),
                  subtitle: Text('${f['cliente']} · ${f['fecha']}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        currency.format(total),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 10),
                      AppStatusBadge(
                        label: (f['estado'] ?? '').toString(),
                        color: f['estado'] == 'APROBADO' || f['estado'] == 'SIMULADO'
                            ? const Color(0xFF087A55)
                            : Theme.of(context).colorScheme.error,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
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
