import 'package:flutter/material.dart';

import 'package:frenzos/modules/clientes/Modals/ClienteFormDialog.dart';

class CrearClienteModal extends StatelessWidget {
  const CrearClienteModal({
    super.key,
    required this.onClienteCreado,
    this.documentoPrecargado,
  });

  final VoidCallback onClienteCreado;
  final String? documentoPrecargado;

  @override
  Widget build(BuildContext context) => ClienteFormDialog(
    document: documentoPrecargado,
    onSaved: (_) => onClienteCreado(),
  );
}
