import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:uuid/uuid.dart';
import '../local/db_service.dart';
import '../../domain/entities/budget.dart';

class BudgetRepository {
  final _uuid = const Uuid();
  Future<Database> get _db => DbService.instance;

  Future<List<Budget>> getAll(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'budgets',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at ASC',
    );
    return rows.map(_fromMap).toList();
  }

  Future<Budget?> getById(String id) async {
    final db = await _db;
    final rows = await db.query('budgets', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  Future<Budget> create({
    required String userId,
    required String categoryId,
    String? accountId,
    required double amount,
    required BudgetPeriod period,
    DateTime? startDate,
    DateTime? endDate,
    int alertAtPercent = 80,
    bool rollover = false,
  }) async {
    final db = await _db;
    final id = _uuid.v4();
    final now = DateTime.now();
    final map = {
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'account_id': accountId,
      'amount': amount,
      'period': _periodStr(period),
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'alert_at_percent': alertAtPercent,
      'rollover': rollover ? 1 : 0,
      'created_at': now.toIso8601String(),
      'sync_status': 'pending',
    };
    await db.insert('budgets', map);
    return _fromMap(map);
  }

  Future<void> update(Budget b) async {
    final db = await _db;
    await db.update(
      'budgets',
      {
        'category_id': b.categoryId,
        'account_id': b.accountId,
        'amount': b.amount,
        'period': _periodStr(b.period),
        'start_date': b.startDate?.toIso8601String(),
        'end_date': b.endDate?.toIso8601String(),
        'alert_at_percent': b.alertAtPercent,
        'rollover': b.rollover ? 1 : 0,
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [b.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  static String _periodStr(BudgetPeriod p) =>
      const ['monthly', 'weekly', 'custom'][p.index];

  static Budget _fromMap(Map<String, dynamic> m) => Budget(
        id: m['id'] as String,
        userId: m['user_id'] as String,
        categoryId: m['category_id'] as String,
        accountId: m['account_id'] as String?,
        amount: (m['amount'] as num).toDouble(),
        period: BudgetPeriod.values.firstWhere(
            (p) => ['monthly', 'weekly', 'custom'][p.index] == m['period']),
        startDate: m['start_date'] != null
            ? DateTime.parse(m['start_date'] as String)
            : null,
        endDate: m['end_date'] != null
            ? DateTime.parse(m['end_date'] as String)
            : null,
        alertAtPercent: m['alert_at_percent'] as int,
        rollover: (m['rollover'] as int) == 1,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
