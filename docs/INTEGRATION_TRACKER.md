# Frenzos Frontend — Integration Tracker

| Fase | Descripción | Estado | Notas / Archivos |
| :--- | :--- | :--- | :--- |
| **Fase 0** | Auditoría Inicial | ✅ Completada | Inspección de URLs, cliente HTTP, constantes, modelos DTE/Clientes, POS y `flutter analyze`. |
| **Fase 1** | `ApiConstants.dart`, configuración de `baseUrl` (`http://localhost:8080/api`) | ✅ Completada | Ver lista de archivos actualizados abajo. |
| **Fase 2** | Direcciones DTE v2 (`departamento`, `municipio`, `distrito`) en Clientes y DTE | ✅ Completada | Catálogos (`catalogos_direccion.dart`), `SearchableSelectorField`, `ClienteModel`, modales de cliente, `DteDireccion` y contingencia POS. |
| **Fase 3A** | Contratos y endpoints de Inventario y Dashboard | ✅ Completada | Query params `hoy`/`inicioMes`, nuevo contrato Dashboard, paginación `/productos`, parseo/timeouts en Clientes. |
| **Fase 3B** | Contratos y endpoints de PuntoDeVenta / Facturación DTE-01 y DTE-03 | ✅ Completada | Precio neto sin IVA en DTE-03, limpieza de payload, validaciones de receptor DTE-01, timeout 20 s, parseo defensivo y guard en `_procesarContingencia()`. |
| **Fase 3C** | Contratos y endpoints de VentasRegistradas/Hacienda y Contingencia | ✅ Completada | Rutas `/periodos` e `/invalidaciones`, `/procesar-nota-credito` sin `/` final, `selloRecepcion ?? sello`, timeouts, `/contingencia/rechazados` en DashBoard y manejo `404` en `/reportados`. |
| **Fase 3D** | Evento de Retorno 18 (`POST /api/facturacion/procesar-retorno`) | ✅ Completada | Soporte `esRetorno18` en `CreditNoteModal`, botón en `HaciendaTable` para CF no anulados, `_mostrarModalRetorno`/`_procesarRetornoBackend` en `DailyBookView` y recarga `_fetchDetail()`. |
| **Fase 4** | Verificación final | ✅ Completada | `flutter analyze` global: `0 errors, 55 warnings, 501 infos` (556 issues preexistentes). Sin `test/` (`flutter test` N/A). Listo para pruebas E2E contra backend local (`http://localhost:8080`). |

---

## Detalle de Fase 1

### Archivo Creado
- `lib/Frontend/Constants/ApiConstants.dart`

### Archivos Actualizados
- [x] `lib/DashBoard.dart`
- [x] `lib/Frontend/Modules/Clientes/ViwModel/ViewModel.dart`
- [x] `lib/Frontend/Modules/Contingencia/ContingenciaVM.dart`
- [x] `lib/Frontend/Modules/Dashboard/DashboardViewModel.dart`
- [x] `lib/Frontend/Modules/Inventario/Repository/ProductosRepository.dart`
- [x] `lib/Frontend/Modules/Inventario/Repository/ExcelRepository.dart`
- [x] `lib/Frontend/Modules/PuntoDeVenta/Views/VentasView.dart`
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/views/DailyBookView.dart`
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/views/MonthsSelectionView.dart`
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/views/YearsSelectionView.dart`

---

## Detalle de Fase 2

### Archivos Creados
- `lib/Frontend/Modules/Clientes/Modals/catalogos_direccion.dart` *(Auditado y corregido contra el catálogo oficial MH CAT-008 y CAT-013 V1.1)*
- `lib/Frontend/Modules/Clientes/widgets/SearchableSelectorField.dart`

### Archivos Actualizados
- [x] `lib/Frontend/Modules/Clientes/Models/ClientesModel.dart`
- [x] `lib/Frontend/Modules/Clientes/Modals/crearcliente.dart`
- [x] `lib/Frontend/Modules/Clientes/Modals/updatecliente.dart`
- [x] `lib/Frontend/Modules/Ventas/Model/DTE1/CuerpoDTE/DireccionPagoApendice.dart`
- [x] `lib/Frontend/Modules/PuntoDeVenta/Views/VentasView.dart`

---

## Detalle de Fase 3A

### Archivos Actualizados
- [x] `lib/Frontend/Modules/Dashboard/DashboardViewModel.dart`
- [x] `lib/Frontend/Modules/Inventario/Repository/ProductosRepository.dart`
- [x] `lib/Frontend/Modules/Inventario/Repository/ExcelRepository.dart`
- [x] `lib/Frontend/Modules/Clientes/ViwModel/ViewModel.dart`

---

## Detalle de Fase 3B

### Archivos Actualizados
- [x] `lib/Frontend/Modules/PuntoDeVenta/Views/VentasView.dart`

---

## Detalle de Fase 3C

### Archivos Actualizados
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/views/YearsSelectionView.dart`
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/views/MonthsSelectionView.dart`
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/views/DailyBookView.dart`
- [x] `lib/DashBoard.dart`
- [x] `lib/Frontend/Modules/Contingencia/ContingenciaVM.dart`

---

## Detalle de Fase 3D

### Archivos Actualizados
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/widgets/CreditNoteModal.dart`
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/widgets/HaciendaTable.dart`
- [x] `lib/Frontend/Modules/VentasRegistradas/hacienda/views/DailyBookView.dart`

---

## Detalle de Fase 4

### Verificación Final
- Búsqueda de URLs residuales (`ondigitalocean`, `facturacion-evg34`) en `lib/`: **0 ocurrencias**.
- Las llamadas al backend pasan por `ApiClient.dart`, que adjunta la sesión de la cuenta. La consulta pública de Hacienda usa su propia conexión.
- `flutter analyze` global (`C:\Users\david\fvm\versions\3.35.1\bin\flutter.bat analyze`): **0 errors, 55 warnings, 501 infos** (556 issues).
- Pruebas unitarias (`test/`): carpeta `test/` no existe (`flutter test` no aplicable).
- Estado: **Listo para pruebas E2E contra backend local (`http://localhost:8080`)**.

---

## Hotfixes Post-Fase 4 — Contingencia y Precio DTE-03 (`VentasView.dart`)
- **Archivo**: `lib/Frontend/Modules/PuntoDeVenta/Views/VentasView.dart` (`_procesarVentaOnline`).
- **Cambios**:
  - **Contingencia** (`respData['estado'] == 'CONTINGENCIA'`):
    - Extracción segura del motivo real de contingencia con prioridad `respData['motivo']` -> `dteData['resumen']['observaciones']` -> `dteData['identificacion']['motivoContin']` -> `'Sin conexión'`.
    - Actualización del mensaje en `_showPremiumAlert` para mostrar `"El documento pasó a contingencia.\nMotivo: $motivoReal\n\n..."`.
    - Programación de `_refrescarProductos()` (`Future.delayed(Duration(milliseconds: 1500))`) tras `_limpiarVenta()` para reflejar el stock descontado.
  - **Precio en Crédito Fiscal (DTE-03)** (`productosZod`):
    - Eliminada la división `/ 1.13` para `_tipoFactura == 'CREDITO_FISCAL'`, enviando `double.parse(item.precioUnitario.toStringAsFixed(2))` tanto en Consumidor Final como en Crédito Fiscal (el backend divide internamente entre `1.13` al procesar DTE-03).

---

## Hotfix Post-Fase 4 — Fuga de Hilos USB y Estabilidad de Toasts (`VentasView.dart`)
- **Archivo**: `lib/Frontend/Modules/PuntoDeVenta/Views/VentasView.dart`.
- **Cambios**:
  - **Impresión USB (`_imprimirFactura`)**:
    - Agregado flag `_isPrinting` con liberación en `finally` para evitar llamadas concurrentes al puerto USB.
    - Guardada la suscripción de `PrinterManager.instance.discovery(type: PrinterType.usb).listen(...)` en `StreamSubscription? discoverySub` y cancelada garantizadamente en `try ... finally { await discoverySub?.cancel(); }`.
    - Envueltos `connect` y `send` en `try ... finally` para asegurar `PrinterManager.instance.disconnect(type: PrinterType.usb)` incluso si falla `send`.
  - **Toasts (`_showTopToast` y `dispose`)**:
    - Agregados `_activeToastEntry` (`OverlayEntry?`) y `_toastTimer` (`Timer?`) en `_VentasScreenState`.
    - Limpieza de `_toastTimer?.cancel()` y `_activeToastEntry` en `dispose()`, antes de mostrar un nuevo toast y en `onDismiss`.
    - Reemplazado `Future.delayed` por `_toastTimer = Timer(const Duration(seconds: 4), ...)` con validación `mounted`.

---

## Hotfix Post-Fase 4 — Actualización de Clientes y Exposición de Errores (`ClientesModel.dart`, `ViewModel.dart`, `updatecliente.dart`)
- **Archivos**:
  - `lib/Frontend/Modules/Clientes/Models/ClientesModel.dart`
  - `lib/Frontend/Modules/Clientes/ViwModel/ViewModel.dart`
  - `lib/Frontend/Modules/Clientes/Modals/updatecliente.dart`
- **Cambios**:
  - **`ClientesModel.toMap()`**: Reemplazado `'CONTRIBUYENTE'` por `'CREDITO FISCAL'` cuando `nrc` es válido y `tipoCliente == 'NATURAL'`, alineándose al constraint `clientes_tipo_cliente_check` en PostgreSQL (`'NATURAL'`, `'CREDITO FISCAL'`, `'CONSUMIDOR FINAL'`).
  - **`ClientesViewModel`**:
    - Agregado `String? _lastError` y `String? get lastError => _lastError`.
    - En `crearCliente` y `actualizarCliente`: limpieza de `_lastError = null` al inicio, extracción segura de `error` / `message` / `errores` desde `response.body` ante respuestas fallidas, y captura de `e.toString()` en `catch (e)`.
    - En `actualizarCliente`: asignación de `_lastError = 'El cliente no tiene ID válido'` si `cliente.id == null`, eliminación de `'id_cliente'` del body enviado en `PUT` (`cliente.toMap()..remove('id_cliente')`) y aceptación de `200` o `201`.
  - **`updatecliente.dart` (`_actualizarCliente`)**: Cuando `exito` es `false`, muestra `viewModel.lastError ?? "ERROR: NO SE PUDO ACTUALIZAR EL CLIENTE"` en `ToastService.showError(...)`.

---

## Hotfix Post-Fase 4 — Dirección DTE en Cascada en Corrección de Rechazos (`formularioedicion.dart`)
- **Archivo**: `lib/Frontend/Modules/Contingencia/formularioedicion.dart`.
- **Cambios**:
  - Importados `CatalogosDireccion` y `SearchableSelectorField`.
  - Agregados `_selectedDepto`, `_selectedMuni` y `_selectedDistrito` al estado e inicializados en `initState()` desde `receptor['direccion']` (cuando es `Map`) o con fallback directo sobre `receptor`.
  - Agregados los 3 `SearchableSelectorField` en cascada (`Departamento` -> `Municipio` -> `Distrito`) en la sección `"UBICACIÓN Y CONTACTO"`, manteniendo `"Dirección Completa"` (`_direccionCtrl`).
  - En `_enviarCorreccion()`: validación de departamento, municipio y distrito cuando `!esConsumidorFinal || esCCF` y envío de `"departamento"`, `"municipio"`, `"distrito"` y `"complemento"` junto con `"direccion"` en `datosCorregidos`.
  - **Contrato `datosCorregidos.receptor` (`DOCUMENTACION.MD` Módulo 5.5)**: Actualizado `_enviarCorreccion()` para anidar los campos bajo `datosCorregidos["receptor"]` (`correo`, `nrc`/`codActividad`/`descActividad` condicionales para `03`, y `direccion` anidada con `departamento`, `municipio`, `distrito` y `complemento`).
  - **Detalle de observaciones/errores de Hacienda (`ContingenciaVM.dart`, `formularioedicion.dart`)**: `corregirYRefirmarDTE` ahora concatena `observaciones` / `errores` al mensaje de error devuelto, y `_enviarCorreccion()` actualiza `_mensajesError` en el banner rojo del modal además del toast.

---

## Hotfix Post-Fase 4 — Normalización de `tipoCliente` y Limpieza Fiscal en `updatecliente.dart`
- **Archivo**: `lib/Frontend/Modules/Clientes/Modals/updatecliente.dart`.
- **Cambios**:
  - **`initState()`**: Normalización de `widget.cliente.tipoCliente` (`trim().toUpperCase()`): mapea `'CREDITO FISCAL'`, `'JURIDICO'` y `'CONTRIBUYENTE'` a `'CREDITO FISCAL'`, y cualquier otro valor a `'NATURAL'` para alinear `_selectedTipoCliente` con el `SegmentedButton`.
  - **`_actualizarCliente()`**: Cuando `esFiscal == false` (`'NATURAL'` / Consumidor Final), envía `nrc: null`, `codActividad: null` y `descActividad: null` en lugar de conservar `widget.cliente.nrc` / actividad previos, evitando que `ClienteModel.toMap()` revierta `tipo_cliente` a `'CREDITO FISCAL'` y permitiendo que el backend limpie el NRC.

---

## Hotfix Post-Fase 4 — Clasificación Unificada `esCreditoFiscal` y Sincronización POS
- **Archivos**:
  - `lib/Frontend/Modules/Clientes/Models/ClientesModel.dart`
  - `lib/Frontend/Modules/PuntoDeVenta/Widgets/ClientSearchModal.dart`
  - `lib/Frontend/Modules/PuntoDeVenta/Views/VentasView.dart`
  - `lib/Frontend/Modules/PuntoDeVenta/Widgets/POSTicket.dart`
- **Cambios**:
  - **`ClienteModel`**: Agregado getter `esCreditoFiscal` (requiere `tipoCliente` fiscal y `nrc` válido) y agregado `'registro_contribuyente': nrc` en `toMap()` para asegurar limpieza en PostgreSQL al cambiar a Consumidor Final.
  - **`ClientSearchModal.dart`**: `initState()` ahora llama siempre a `vm.cargarClientes()` y la clasificación/filtro de clientes usa `cliente.esCreditoFiscal`.
  - **`VentasView.dart`**: `_seleccionarCliente()` y `_debeEmitirCreditoFiscal()` ahora validan `cliente.esCreditoFiscal && tieneNitValido`; `_clientesCache` se sincroniza con `ClientesViewModel.clientes` tras cerrar el modal.
  - **`POSTicket.dart`**: `_debeEmitirCreditoFiscal` ahora valida `widget.cliente!.esCreditoFiscal && nitValido`.

---

## Hotfix Post-Fase 4 — Estabilidad de Ciclo de Vida (`VentasView.dart`, `YearsSelectionView.dart`, `DashBoard.dart`)
- **Archivos**:
  - `lib/Frontend/Modules/PuntoDeVenta/Views/VentasView.dart`
  - `lib/Frontend/Modules/VentasRegistradas/hacienda/views/YearsSelectionView.dart`
  - `lib/DashBoard.dart`
- **Cambios**:
  - **`VentasView.dart`**:
    - `dispose()`: Eliminada la condición `mounted &&` antes de `_activeToastEntry?.remove()` para garantizar la remoción del `OverlayEntry` antes de `super.dispose()`.
    - `_imprimirFactura()`: Agregado guard `if (mounted)` antes de cada `_showTopToast(...)` (impresora USB no detectada y bloque `catch`).
    - `_showTopToast(...)`: Verificado guard `if (!mounted) return;` al inicio.
  - **`YearsSelectionView.dart`**: Agregado `if (!mounted) return;` antes de `setState(...)` en `try` y `catch` de `_fetchYears()`.
  - **`DashBoard.dart`**: Agregado `if (_selectedIndex == index) return;` en `onTap` del Sidebar para evitar reconstrucciones redundantes.

---

## Mejora UX Post-Fase 4 — Incremento `+1` en Carrito POS (`VentasView.dart`)
- **Archivo**: `lib/Frontend/Modules/PuntoDeVenta/Views/VentasView.dart` (`_agregarAlCarrito`).
- **Cambios**:
  - Validación de stock agotado (`producto.stock <= 0`) antes de agregar al ticket.
  - Al seleccionar un producto ya existente en `_carrito` (por `sku` válido o `nombre` normalizado), en lugar de rechazarlo, incrementa `cantidad += 1` y actualiza `cantidadUnidadesReales` validando contra `producto.stock` (`totalUsado + incrementoReales <= producto.stock`), con feedback vía `_showTopToast`.

---

## Hotfix Post-Fase 4 — Sincronización de Cantidad y Precio en `ExcelRowState` (`celdas.dart`)
- **Archivo**: `lib/Frontend/Modules/PuntoDeVenta/Widgets/celdas.dart`.
- **Cambios**:
  - Implementado `didUpdateWidget(covariant ExcelRow oldWidget)` en `ExcelRowState` para sincronizar `_cantCtrl.text` y `_precioCtrl.text` cuando `widget.item.cantidad` o `widget.item.precioUnitario` cambian externamente (p. ej. incremento `+1` desde `_agregarAlCarrito`) y el respectivo `FocusNode` (`_cantFocus` / `_precioFocus`) no tiene foco.

---

## Mejora Post-Fase 4 — Pestaña Retornos (DTE-18) en Reportes MH (`DailyBookView.dart`, `HaciendaTable.dart`)
- **Archivos**:
  - `lib/Frontend/Modules/VentasRegistradas/hacienda/widgets/HaciendaTable.dart`
  - `lib/Frontend/Modules/VentasRegistradas/hacienda/views/DailyBookView.dart`
- **Cambios**:
  - **`HaciendaTable.dart`**: Agregado `TableType.RET` con columnas `FECHA`, `EVENTO RETORNO`, `DTE AFECTADO`, `CLIENTE`, `TOTAL`, `ESTADO` (`PROCESADO`) y botón/tap de detalle.
  - **`DailyBookView.dart`**: `TabController(length: 5)`, 5ta pestaña `"RETORNOS (DTE-18)"`, extracción/agrupación en `_fetchDetail()` por `evento_retorno_id` desde `productos_afectados` (`RETORNO_18`) cruzado con `cuerpoDocumento` para calcular subtotales, `_buildRetornosContent()` con `StatCard`s y filtro de búsqueda, y diálogo de detalle `_mostrarDetalleRetorno()`.

---

## Mejora Post-Fase 4 — Exportar Inventario a Excel (`.xlsx`)
- **Archivos**:
  - `lib/Frontend/Modules/Inventario/Repository/ExcelExportService.dart` *(nuevo)*
  - `lib/Frontend/Modules/Inventario/ViewModel/InventarioVM.dart`
  - `lib/Frontend/Modules/Inventario/widgets/InventoryToolbar.dart`
  - `lib/Frontend/Modules/Inventario/View/Inventario.dart`
- **Cambios**:
  - **`ExcelExportService.dart`**: Agregado `generarExcelInventario(List<ProductoModel> productos, {required DateTime fechaGeneracion})` usando `excel` e `intl` en la hoja `'Inventario'` con título, fecha/hora de generación (`dd/MM/yyyy HH:mm:ss`) y columnas `SKU | NOMBRE | STOCK | PRECIO`.
  - **`InventarioVM.dart`**: Agregado estado `isExporting` y método `fetchAllProductsForExport()` que recorre todas las páginas (`limit: 100`, tope `page <= 100`) sin alterar la paginación ni la lista de la UI, ordenando alfabéticamente por `nombre`.
  - **`InventoryToolbar.dart`**: Agregados `onExportTap` e `isExporting` opcionales, renderizando el botón `"Exportar"` junto a `"Nuevo"` (deshabilitado durante la exportación).
  - **`Inventario.dart`**: Conectado `onExportTap: _exportarInventarioExcel` e `isExporting` en `InventoryToolbar`, con guardado mediante `FilePicker.platform.saveFile` (`.xlsx`) y feedback con `ToastService`.

---

## Ajuste Post-Fase 4 — Ventana Nativa Estándar en Windows (`lib/main.dart`, `pubspec.yaml`, `win32_window.cpp`)
- **Archivos**: `lib/main.dart`, `pubspec.yaml`, `pubspec.lock`, `windows/flutter/generated_plugin_registrant.*`, `windows/flutter/generated_plugins.cmake`, `windows/runner/win32_window.cpp`.
- **Cambios**:
  - Eliminado el import `package:window_manager/window_manager.dart`.
  - Eliminado en `main()` el bloque `if (Platform.isWindows || Platform.isLinux || Platform.isMacOS)` con la inicialización de `windowManager` (`ensureInitialized`, `WindowOptions`, `TitleBarStyle.hidden`, `waitUntilReadyToShow`, `maximize`). Se mantiene `dart:io` para `sqfliteFfiInit()`.
  - Eliminado en `MyApp.build()` el `builder` de `MaterialApp` que envolvía `child` en un `Scaffold` con `PreferredSize` + `WindowCaption`, dejando `MaterialApp` con `title: "Frenzo's Facturación"` y `home: const DashBoardMain()` sobre la ventana nativa estándar de Flutter Desktop.
  - Eliminada la dependencia `window_manager: ^0.5.1` de `pubspec.yaml` y regenerados `pubspec.lock` y los archivos de plugins en `windows/flutter/` mediante `flutter pub get`.
  - En `windows/runner/win32_window.cpp` (`Win32Window::Show()`), cambiado `SW_SHOWNORMAL` por `SW_SHOWMAXIMIZED` para arrancar maximizada de forma nativa sin plugins externos.

---

## Tickets Abiertos / Pendientes
- **Contingencia (`ContingenciaVM.dart` + `formularioedicion.dart`)**: Verificar/asegurar la concatenación de `observaciones` / `errores` de Hacienda en el mensaje de error y en el banner rojo del modal cuando MH responde `DOCUMENTO NO CUMPLE CON NORMATIVA DE CUMPLIMIENTO`.
