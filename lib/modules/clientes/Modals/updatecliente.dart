import 'package:flutter/material.dart';

import 'package:frenzos/modules/clientes/Models/ClientesModel.dart';
import 'package:frenzos/modules/clientes/Modals/ClienteFormDialog.dart';

class EditarClienteModal extends StatelessWidget {
  const EditarClienteModal({
    super.key,
    required this.cliente,
    required this.onClienteEditado,
  });

  final ClienteModel cliente;
  final ValueChanged<ClienteModel> onClienteEditado;

  @override
  Widget build(BuildContext context) => ClienteFormDialog(
    initial: cliente,
    onSaved: onClienteEditado,
  );
}
