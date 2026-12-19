// lib/Backend/DataBase/DataBaseHelper.dart
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  // Patrón Singleton CORREGIDO - sin 'late'
  static DatabaseHelper? _instance;
  static Database? _database;

  // Constructor privado
  DatabaseHelper._internal();

  // Factory constructor para obtener la instancia
  factory DatabaseHelper() {
    _instance ??= DatabaseHelper._internal();
    return _instance!;
  }

  // Getter para la instancia (opcional, para compatibilidad)
  static DatabaseHelper get instance {
    _instance ??= DatabaseHelper._internal();
    return _instance!;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sandri_v2.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE productos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sku TEXT UNIQUE NOT NULL,
        nombre TEXT NOT NULL,
        cantidad INTEGER NOT NULL,
        categoria TEXT,
        talla TEXT,
        tipo_empaque TEXT,
        precio_compra REAL,
        precio_venta REAL,
        fecha_creacion TEXT,
        fecha_actualizacion TEXT
      )
    ''');

    // TABLA DE CLIENTES
    await db.execute('''
    CREATE TABLE clientes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      codigo TEXT UNIQUE NOT NULL,
      nombre TEXT NOT NULL,
      tipo_documento TEXT,
      numero_documento TEXT UNIQUE NOT NULL,
      tipo_cliente TEXT,
      telefono TEXT,
      email TEXT,
      direccion TEXT,
      ciudad TEXT,
      fecha_registro TEXT,
      activo INTEGER DEFAULT 1
    )
  ''');

    // Índices para mejorar performance
    await db.execute('CREATE INDEX idx_sku ON productos(sku)');
    await db.execute('CREATE INDEX idx_categoria ON productos(categoria)');
    await db.execute(
      'CREATE INDEX idx_tipo_empaque ON productos(tipo_empaque)',
    );

    // Índices para clientes
    await db.execute(
      'CREATE INDEX idx_cliente_doc ON clientes(numero_documento)',
    );
    await db.execute('CREATE INDEX idx_cliente_nombre ON clientes(nombre)');

    await _createApiCacheTable(db);
  }

  Future<void> _createApiCacheTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS api_cache (
        cache_key TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    // Manejo de migraciones si cambia la versión
    if (oldVersion < 2) {
      await _createApiCacheTable(db);
    }
  }

  // Método genérico para ejecutar consultas personalizadas
  Future<List<Map<String, dynamic>>> query(
    String sql, [
    List<dynamic>? args,
  ]) async {
    final db = await database;
    return await db.rawQuery(sql, args ?? []);
  }

  Future<int> execute(String sql, [List<dynamic>? args]) async {
    final db = await database;
    return await db.rawUpdate(sql, args ?? []);
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
    _instance = null;
  }
}