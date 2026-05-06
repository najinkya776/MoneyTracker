import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart' as p;

class DbService {
  static Database? _db;

  static Future<Database> get instance async {
    _db ??= await _init();
    return _db!;
  }

  static Future<Database> _init() async {
    final path = p.join(await getDatabasesPath(), 'money_tracker.db');
    return openDatabase(path, version: 1, onCreate: _onCreate);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        account_id TEXT NOT NULL,
        category_id TEXT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT 'INR',
        description TEXT NOT NULL,
        merchant TEXT,
        source TEXT NOT NULL DEFAULT 'manual',
        notes TEXT,
        receipt_url TEXT,
        is_recurring INTEGER NOT NULL DEFAULT 0,
        transaction_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        institution TEXT,
        currency TEXT NOT NULL DEFAULT 'INR',
        current_balance REAL NOT NULL DEFAULT 0,
        color TEXT NOT NULL DEFAULT '#6C63FF',
        icon TEXT NOT NULL DEFAULT 'account_balance',
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL DEFAULT 'category',
        color TEXT NOT NULL DEFAULT '#6C63FF',
        parent_id TEXT,
        type TEXT NOT NULL,
        is_system INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'synced'
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        category_id TEXT NOT NULL,
        account_id TEXT,
        amount REAL NOT NULL,
        period TEXT NOT NULL,
        start_date TEXT,
        end_date TEXT,
        alert_at_percent INTEGER NOT NULL DEFAULT 80,
        rollover INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
      )
    ''');

    await db.execute('CREATE INDEX idx_txn_user ON transactions(user_id)');
    await db.execute('CREATE INDEX idx_txn_date ON transactions(transaction_date)');
    await db.execute('CREATE INDEX idx_acc_user ON accounts(user_id)');
  }

  static Future<void> close() async => _db?.close();
}
