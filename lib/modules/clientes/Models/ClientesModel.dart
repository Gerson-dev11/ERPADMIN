import 'package:frenzos/modules/clientes/Modals/catalogos_direccion.dart';

class ClienteModel {
  final int? id;
  final String nombre;
  final String tipoCliente;
  final String nit;
  final String? dui;
  final String? nrc;
  final String? codActividad;
  final String? descActividad;
  final String? telefono;
  final String? email;
  final String? nombreComercial;

  final String? departamento;
  final String? municipio;
  final String? distrito;
  final String? complemento;
  final String? direccion;

  String? get direccionTraducida => CatalogosDireccion.direccionFormateada(
    departamento: departamento,
    municipio: municipio,
    distrito: distrito,
    complemento: complemento ?? direccion,
  );

  ClienteModel({
    this.id,
    required this.nombre,
    required this.tipoCliente,
    required this.nit,
    this.dui,
    this.nrc,
    this.codActividad,
    this.descActividad,
    this.telefono,
    this.email,
    this.nombreComercial,
    this.departamento,
    this.municipio,
    this.distrito,
    this.complemento,
    this.direccion,
  });

  factory ClienteModel.fromJson(Map<String, dynamic> json) {
    final direccionObj = json['direccion'] is Map<String, dynamic>
        ? json['direccion'] as Map<String, dynamic>
        : null;

    final dep = json['departamento']?.toString() ??
        direccionObj?['departamento']?.toString();
    final mun =
        json['municipio']?.toString() ?? direccionObj?['municipio']?.toString();
    final dist =
        json['distrito']?.toString() ?? direccionObj?['distrito']?.toString();
    final comp = json['complemento']?.toString() ??
        direccionObj?['complemento']?.toString() ??
        (json['direccion'] is String ? json['direccion'].toString() : null);

    return ClienteModel(
      id: json['id_cliente'] is int
          ? json['id_cliente']
          : int.tryParse(json['id_cliente']?.toString() ?? ''),
      nombre: json['nombre']?.toString() ?? '',
      tipoCliente: json['tipo_cliente']?.toString() ?? 'NATURAL',
      nit: json['nit']?.toString() ?? json['dui']?.toString() ?? '',
      dui: json['dui']?.toString(),
      nrc:
          json['registro_contribuyente']?.toString() ?? json['nrc']?.toString(),
      codActividad:
          json['codActividad']?.toString() ?? json['cod_actividad']?.toString(),
      descActividad: json['descActividad']?.toString() ??
          json['desc_actividad']?.toString(),
      telefono: json['telefono']?.toString(),
      email: json['email']?.toString(),
      nombreComercial: json['nombre_comercial']?.toString() ??
          json['nombreComercial']?.toString(),
      departamento: dep,
      municipio: mun,
      distrito: dist,
      complemento: comp,
      direccion: json['direccion'] is String ? json['direccion'].toString() : comp,
    );
  }

  bool get esCreditoFiscal {
    final tipo = tipoCliente.trim().toUpperCase();
    final esTipoFiscal = tipo == 'CREDITO FISCAL' ||
        tipo == 'JURIDICO' ||
        tipo == 'CONTRIBUYENTE';
    final tieneNrc = nrc != null && nrc!.trim().isNotEmpty && nrc != '0';
    return esTipoFiscal && tieneNrc;
  }

  Map<String, dynamic> toMap() {
    String tipoFinal = tipoCliente;
    if (nrc != null && nrc!.trim().isNotEmpty && nrc != '0') {
      if (tipoFinal == 'NATURAL') {
        tipoFinal = 'CREDITO FISCAL';
      }
    }

    final dep = departamento?.trim();
    final mun = municipio?.trim();
    final dist = distrito?.trim();
    final comp = (complemento ?? direccion)?.trim();

    return {
      if (id != null) 'id_cliente': id,
      'nombre': nombre.trim(),
      'tipo_cliente': tipoFinal,
      'nit': nit.trim().isEmpty ? null : nit.trim(),
      if (dui != null && dui!.trim().isNotEmpty) 'dui': dui!.trim(),
      'nrc': nrc?.trim(),
      'registro_contribuyente': nrc?.trim(),
      'codActividad': codActividad?.trim(),
      'descActividad': descActividad?.trim(),
      'telefono': telefono?.trim(),
      'email': email?.trim(),
      'nombreComercial': (nombreComercial?.trim().isNotEmpty == true)
          ? nombreComercial!.trim()
          : nombre.trim(),
      'departamento': (dep != null && dep.isNotEmpty) ? dep : null,
      'municipio': (mun != null && mun.isNotEmpty) ? mun : null,
      'distrito': (dist != null && dist.isNotEmpty) ? dist : null,
      'complemento': (comp != null && comp.isNotEmpty) ? comp : null,
      'direccion': (comp != null && comp.isNotEmpty) ? comp : null,
    };
  }

  factory ClienteModel.fromMap(Map<String, dynamic> map) =>
      ClienteModel.fromJson(map);

  ClienteModel copyWith({
    int? id,
    String? nombre,
    String? tipoCliente,
    String? nit,
    String? dui,
    String? nrc,
    String? codActividad,
    String? descActividad,
    String? telefono,
    String? email,
    String? nombreComercial,
    String? departamento,
    String? municipio,
    String? distrito,
    String? complemento,
    String? direccion,
  }) {
    return ClienteModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      tipoCliente: tipoCliente ?? this.tipoCliente,
      nit: nit ?? this.nit,
      dui: dui ?? this.dui,
      nrc: nrc ?? this.nrc,
      codActividad: codActividad ?? this.codActividad,
      descActividad: descActividad ?? this.descActividad,
      telefono: telefono ?? this.telefono,
      email: email ?? this.email,
      nombreComercial: nombreComercial ?? this.nombreComercial,
      departamento: departamento ?? this.departamento,
      municipio: municipio ?? this.municipio,
      distrito: distrito ?? this.distrito,
      complemento: complemento ?? this.complemento,
      direccion: direccion ?? this.direccion,
    );
  }

  static ClienteModel empty() {
    return ClienteModel(id: null, nombre: '', tipoCliente: 'NATURAL', nit: '');
  }
}