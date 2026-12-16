import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static const String _defaultDbName = 'kas_banjar.db';
  static const int _dbVersion = 1;

  static final DatabaseHelper instance = DatabaseHelper._internal();

  final String? _customPath;
  Database? _database;

  DatabaseHelper._internal() : _customPath = null;

  /// Konstruktor khusus untuk pengujian unit dengan path kustom / inMemory.
  DatabaseHelper.forTesting({String? path})
      : _customPath = path ?? inMemoryDatabasePath;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath;
    if (_customPath != null) {
      dbPath = _customPath;
    } else {
      final databasesDir = await getDatabasesPath();
      dbPath = p.join(databasesDir, _defaultDbName);
    }

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE members (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        address TEXT NOT NULL,
        phone TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        member_id INTEGER NOT NULL,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        amount INTEGER NOT NULL,
        paid_at TEXT,
        amount_paid INTEGER,
        FOREIGN KEY (member_id) REFERENCES members (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_invoices_member_period
      ON invoices (member_id, year, month)
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        date TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        invoice_id INTEGER,
        FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_transactions_invoice
      ON transactions (invoice_id)
      WHERE invoice_id IS NOT NULL
    ''');

    await db.execute('''
      CREATE TABLE cash_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        initial_balance INTEGER NOT NULL DEFAULT 0,
        effective_date TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
