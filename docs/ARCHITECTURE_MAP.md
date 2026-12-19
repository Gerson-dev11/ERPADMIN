# Mapa de Arquitectura — Frenzo's Frontend (`frenzos`)

Documento de referencia generado a partir del análisis directo del código fuente.

---

## 1. Configuración Base

### `pubspec.yaml`
- **Nombre / Versión:** `frenzos` (`0.1.0`)
- **SDK Dart:** `^3.9.0`
- **Dependencias clave:**
  - **Estado:** `provider: ^6.1.5+1`
  - **Red:** `http: ^1.6.0`
  - **Rutas / DI:** Ninguna librería externa (sin `go_router`, `auto_route`, `get_it` o `injectable`).
  - **Almacenamiento local:** `sqflite: ^2.4.2`, `sqlite3: ^2.9.4`, `sqflite_common_ffi: ^2.3.3`, `sqlite3_flutter_libs: ^0.5.24`, `path_provider: ^2.1.5`, `path: ^1.9.1`.
  - **Desktop / POS / UI:** `window_manager: ^0.5.1`, `flutter_pos_printer_platform_image_3: ^1.2.4`, `esc_pos_utils_plus: ^2.0.4`, `fl_chart: ^1.1.1`, `excel: ^4.0.6`, `file_picker: ^10.3.8`, `qr_flutter: ^4.1.0`, `google_fonts: ^7.0.2`.

### `analysis_options.yaml`
```yaml
include: package:flutter_lints/flutter.yaml
```
- Usa únicamente las reglas estándar de `flutter_lints: ^5.0.0`.
- **No** tiene reglas estrictas personalizadas ni configuración de generación de código (`build_runner` no está en `dev_dependencies`).

---

## 2. Punto de Entrada (`lib/main.dart`)

Antes de ejecutar `runApp`, `main()` realiza la inicialización de plataforma desktop y base de datos local:

1. `WidgetsFlutterBinding.ensureInitialized()`
2. **Ventana Desktop** (`Windows`, `Linux`, `macOS`) con `window_manager`: tamaño `1280x720`, centrado, `TitleBarStyle.hidden` y `maximize()`.
3. **SQLite FFI** (`Windows`, `Linux`): `sqfliteFfiInit()` y `databaseFactory = databaseFactoryFfi`.
4. **Base de datos local:** `await DatabaseHelper.instance.database;`.
5. **`runApp`:** Envuelve `MyApp` en un `MultiProvider` global con 4 ViewModels; `MyApp` construye un `MaterialApp` con `WindowCaption` (barra de título de `32.0` px) y `home: const DashBoardMain()`.

```dart
await DatabaseHelper.instance.database;

runApp(
  MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ProductoViewModel()),
      ChangeNotifierProvider(create: (_) => ClientesViewModel()),
      ChangeNotifierProvider(create: (_) => ContingenciaViewModel()),
      ChangeNotifierProvider(create: (_) => DashboardViewModel()),
    ],
    child: const MyApp(),
  ),
);
```

---

## 3. Gestión de Estado (State Management)

- **Patrón:** **Provider + `ChangeNotifier`** (enfoque MVVM: ViewModels que extienden `ChangeNotifier` y notifican cambios con `notifyListeners()`).
- **Consumo en UI:** `context.read<T>()`, `context.watch<T>()`, `Consumer<T>` y `Provider.of<T>(context)`.

**Ejemplo 1 — ViewModel (`lib/Frontend/Modules/Clientes/ViwModel/ViewModel.dart`):**
```dart
class ClientesViewModel extends ChangeNotifier {
  List<ClienteModel> _clientes = [];
  List<ClienteModel> get clientes => _clientes;
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> cargarClientes() async {
    _isLoading = true;
    notifyListeners();
    // ... petición HTTP y actualización de _clientes
  }
}
```

**Ejemplo 2 — Vista (`lib/Frontend/Modules/Inventario/View/Inventario.dart`):**
```dart
await context.read<ProductoViewModel>().refreshProducts();
// ...
body: Consumer<ProductoViewModel>(
  builder: (context, viewModel, child) { /* ... */ },
)
```

---

## 4. Enrutamiento (Routing)

- **No** se utiliza `GoRouter`, `AutoRoute` ni rutas nombradas (`routes:` / `onGenerateRoute`).
- **Navegación principal:** Shell con Sidebar lateral en `lib/DashBoard.dart` (`DashBoardMain`) que intercambia pantallas mediante un índice de estado local (`_selectedIndex`) sobre una lista fija `_screens`:

```dart
late final List<Widget> _screens = [
  const DashboardModule(),
  const InventorySearchTab(),
  const VentasScreen(),
  const ClientesSearchTab(),
  const HaciendaMain(),
  const ContingenciaView(),
];
// En build():
child: _screens[_selectedIndex],
```

- **Navegación secundaria y modales:** **Navigator 1.0 imperativo** (`Navigator.push(context, MaterialPageRoute(...))` en vistas jerárquicas como `YearsSelectionView.dart` / `MonthsSelectionView.dart`, y `Navigator.pop(context)` para diálogos/modales).

---

## 5. Inyección de Dependencias (DI)

- **No** se utiliza `get_it` ni `injectable`.
- Las dependencias de estado se proveen globalmente desde `MultiProvider` en `lib/main.dart`.
- El resto de dependencias se resuelven mediante:
  - **Singleton manual:** `DatabaseHelper.instance` en `lib/Backend/DataBase/DataBaseHelper.dart`.
  - **Instanciación directa:** servicios/repositorios o llamadas a `http` instanciadas directamente dentro de ViewModels o vistas.

---

## 6. Estructura de Carpetas (Arquitectura)

- Patrón **Feature-First bajo `lib/Frontend/Modules/`**, con una separación de alto nivel entre `Backend/` (BD local) y `Frontend/` (UI, módulos, constantes y utilidades):

```text
lib/
├── main.dart
├── DashBoard.dart
├── Backend/
│   └── DataBase/
│       └── DataBaseHelper.dart
└── Frontend/
    ├── Constants/        # AppConstants.dart (colores, estilos, espaciados)
    ├── Utils/            # CustomToast.dart
    ├── Widgets/          # DashboardWidget.dart
    └── Modules/          # Módulos por feature:
        ├── Clientes/
        ├── Contingencia/
        ├── Dashboard/
        ├── Inventario/
        ├── PuntoDeVenta/
        ├── Ventas/
        └── VentasRegistradas/
```

**Ejemplo interno de una feature (`lib/Frontend/Modules/Inventario/`):**
```text
Inventario/
├── Model/          # ProductosModel.dart, InventarioExcelModel.dart
├── Repository/     # ProductosRepository.dart, ExcelRepository.dart
├── ViewModel/      # InventarioVM.dart (ProductoViewModel)
├── View/           # Inventario.dart
├── Utils/          # InventoryUI.dart, Scanner.dart, TableUtils.dart
└── widgets/        # InventoryToolbar.dart, ProductTableWidget.dart, PaginationWidget.dart, Modals/, Utils/
```

*(Nota: la nomenclatura interna varía ligeramente entre módulos; por ejemplo, `Clientes` usa `ViwModel/ViewModel.dart` y `PuntoDeVenta` usa `Services/`.)*

---

## 7. Red y Datos

- **Cliente HTTP:** Paquete **`http`** (`package:http/http.dart as http`). No se usa `Dio`.
- **Interceptores:** **No existe** un interceptor global (`http.BaseClient` ni similar). Cada ViewModel, Repository o Vista construye sus propios `Uri.parse(...)` y `headers`.
  - Como caso particular, `ClientesViewModel` implementa un helper `_buildUri` que añade `?nocache=<timestamp>` y headers anti-caché.
  - La URL base (`https://frenzos-3iksc.ondigitalocean.app/api/...`) se define localmente en varios archivos (`DashBoard.dart`, `ClientesViewModel`, `ProductoService`, etc.).

```dart
// lib/Frontend/Modules/Inventario/Repository/ProductosRepository.dart
final response = await http.get(
  uri,
  headers: {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  },
).timeout(const Duration(seconds: 15));
```

- **Modelos y serialización:** **Manual** usando `dart:convert` (`jsonDecode` / `jsonEncode`) y métodos `fromJson`, `toJson`, `fromMap` y `toMap` escritos a mano (sin `freezed` ni `json_serializable`).

```dart
// lib/Frontend/Modules/Clientes/Models/ClientesModel.dart
factory ClienteModel.fromJson(Map<String, dynamic> json) {
  return ClienteModel(
    id: json['id_cliente'] is int
        ? json['id_cliente']
        : int.tryParse(json['id_cliente']?.toString() ?? ''),
    nombre: json['nombre']?.toString() ?? '',
    tipoCliente: json['tipo_cliente']?.toString() ?? 'NATURAL',
    nit: json['nit']?.toString() ?? json['dui']?.toString() ?? '',
    // ...
  );
}
```

- **Base de datos local:** SQLite (`sandri_v2.db`) gestionado en `lib/Backend/DataBase/DataBaseHelper.dart` mediante `sqflite` y `sqflite_common_ffi`.
