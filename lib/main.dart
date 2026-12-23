import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:frenzos/modules/dashboard/DashBoard.dart';
import 'package:frenzos/core/theme/AppEntrance.dart';
import 'package:frenzos/core/theme/theme_controller.dart';
import 'package:frenzos/modules/auth/AuthController.dart';
import 'package:frenzos/modules/auth/LoginPage.dart';
import 'package:frenzos/modules/clientes/ViwModel/ViewModel.dart';
import 'package:frenzos/modules/dashboard/DashboardSkeleton.dart';
import 'package:frenzos/modules/dashboard/DashboardViewModel.dart';
import 'package:frenzos/modules/inventario/ViewModel/InventarioVM.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => ThemeController()..load()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _entrancePlayed = false;

  bool _claimEntrance() {
    if (_entrancePlayed) return false;
    _entrancePlayed = true;
    return true;
  }

  int? _lastEmpresaId;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final empresa = auth.empresa;
    final restoring = auth.restoring;
    final themeController = context.watch<ThemeController>();

    final empresaId = int.tryParse(empresa?['id']?.toString() ?? '');
    if (user == null && _lastEmpresaId != null) {
      _lastEmpresaId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<ThemeController>().clearEmpresaColores();
      });
    } else if (user != null && empresaId != _lastEmpresaId) {
      _lastEmpresaId = empresaId;
      final colores = empresa?['colores'];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<ThemeController>().applyEmpresaColores(
            colores is Map ? Map<String, dynamic>.from(colores) : null,
          );
        }
      });
    }

    final app = MaterialApp(
      debugShowCheckedModeBanner: false,
      title: user == null
          ? 'Iniciar sesión'
          : user.isMegaAdmin
          ? 'Mega Admin'
          : (empresa?['nombre']?.toString() ?? 'ERPSocios'),
      locale: const Locale('es', 'SV'),
      supportedLocales: const [Locale('es', 'SV')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: user == null
          ? themeController.buildNeutralTheme()
          : themeController.buildThemeData(),
      home: restoring
          ? const Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(24),
                  child: DashboardSkeleton(),
                ),
              ),
            )
          : AppEntrance(
              claim: _claimEntrance,
              child: user == null
                  ? const LoginPage()
                  : DashBoardMain(user: user),
            ),
    );
    if (user == null) return app;
    return MultiProvider(
      key: ValueKey(user.id),
      providers: [
        ChangeNotifierProvider(create: (_) => ProductoViewModel()),
        ChangeNotifierProvider(create: (_) => ClientesViewModel()),
        ChangeNotifierProvider(create: (_) => DashboardViewModel()),
      ],
      child: app,
    );
  }
}
