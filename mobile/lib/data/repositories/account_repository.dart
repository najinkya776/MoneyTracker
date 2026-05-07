import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:uuid/uuid.dart';
import '../local/db_service.dart';
import '../../domain/entities/account.dart';

class AccountRepository {
  final _uuid = const Uuid();
  Future<Database> get _db => DbService.instance;

  Future<List<Account>> getAll(String userId) async {
    final db = await _db;
    final rows = await db.query('accounts',
        where: 'user_id = ? AND is_active = 1', whereArgs: [userId], orderBy: 'created_at ASC');
    return rows.map(_fromMap).toList();
  }

  Future<Account?> getById(String id) async {
    final db = await _db;
    final rows = await db.query('accounts', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  Future<Account> create({
    required String userId,
    required String name,
    required AccountType type,
    String? institution,
    required String currency,
    required double initialBalance,
    String color = '#6C63FF',
    String icon = 'account_balance',
  }) async {
    final db = await _db;
    final id = _uuid.v4();
    final now = DateTime.now();
    final map = {
      'id': id,
      'user_id': userId,
      'name': name,
      'type': _typeStr(type),
      'institution': institution,
      'currency': currency,
      'current_balance': initialBalance,
      'color': color,
      'icon': icon,
      'is_active': 1,
      'created_at': now.toIso8601String(),
      'sync_status': 'pending',
    };
    await db.insert('accounts', map);
    return _fromMap(map);
  }

  Future<void> updateBalance(String id, double newBalance) async {
    final db = await _db;
    await db.update('accounts', {'current_balance': newBalance, 'sync_status': 'pending'},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalBalance(String userId) async {
    final accounts = await getAll(userId);
    return accounts.fold<double>(0.0, (sum, a) => sum + a.currentBalance);
  }

  Future<List<Account>> getPending(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'accounts',
      where: 'user_id = ? AND sync_status = ?',
      whereArgs: [userId, 'pending'],
    );
    return rows.map(_fromMap).toList();
  }

  Future<void> markSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _db;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.execute(
      'UPDATE accounts SET sync_status = ? WHERE id IN ($placeholders)',
      ['synced', ...ids],
    );
  }

  static String _typeStr(AccountType t) =>
      const ['bank', 'credit_card', 'cash', 'wallet'][t.index];

  static Account _fromMap(Map<String, dynamic> m) => Account(
        id: m['id'] as String,
        userId: m['user_id'] as String,
        name: m['name'] as String,
        type: AccountType.values.firstWhere(
            (t) => ['bank', 'credit_card', 'cash', 'wallet'][t.index] == m['type']),
        institution: m['institution'] as String?,
        currency: m['currency'] as String,
        currentBalance: (m['current_balance'] as num).toDouble(),
        color: m['color'] as String,
        icon: m['icon'] as String,
        isActive: (m['is_active'] as int) == 1,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
