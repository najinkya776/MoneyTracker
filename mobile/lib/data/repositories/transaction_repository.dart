import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:uuid/uuid.dart';
import '../local/db_service.dart';
import '../../domain/entities/transaction.dart';

class TransactionRepository {
  final _uuid = const Uuid();

  Future<Database> get _db => DbService.instance;

  Future<List<Transaction>> getAll({
    String? accountId,
    String? categoryId,
    DateTime? from,
    DateTime? to,
    TransactionType? type,
    int limit = 50,
    int offset = 0,
  }) async {
    final db = await _db;
    final where = <String>['is_deleted = 0'];
    final args = <dynamic>[];

    if (accountId != null) { where.add('account_id = ?'); args.add(accountId); }
    if (categoryId != null) { where.add('category_id = ?'); args.add(categoryId); }
    if (from != null) { where.add('transaction_date >= ?'); args.add(from.toIso8601String()); }
    if (to != null) { where.add('transaction_date <= ?'); args.add(to.toIso8601String()); }
    if (type != null) { where.add('type = ?'); args.add(_typeStr(type)); }

    final rows = await db.query(
      'transactions',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'transaction_date DESC',
      limit: limit,
      offset: offset,
    );
    return rows.map(_fromMap).toList();
  }

  Future<Transaction?> getById(String id) async {
    final db = await _db;
    final rows = await db.query('transactions', where: 'id = ? AND is_deleted = 0', whereArgs: [id]);
    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  Future<Transaction> create({
    required String accountId,
    String? categoryId,
    required TransactionType type,
    required double amount,
    required String currency,
    required String description,
    String? merchant,
    TransactionSource source = TransactionSource.manual,
    String? notes,
    required DateTime transactionDate,
    required String userId,
  }) async {
    final db = await _db;
    final id = _uuid.v4();
    final now = DateTime.now();
    final map = {
      'id': id,
      'user_id': userId,
      'account_id': accountId,
      'category_id': categoryId,
      'type': _typeStr(type),
      'amount': amount,
      'currency': currency,
      'description': description,
      'merchant': merchant,
      'source': _sourceStr(source),
      'notes': notes,
      'is_recurring': 0,
      'transaction_date': transactionDate.toIso8601String(),
      'created_at': now.toIso8601String(),
      'is_deleted': 0,
      'sync_status': 'pending',
    };
    await db.insert('transactions', map);
    return _fromMap(map);
  }

  Future<void> update(Transaction t) async {
    final db = await _db;
    await db.update(
      'transactions',
      {
        'category_id': t.categoryId,
        'amount': t.amount,
        'description': t.description,
        'merchant': t.merchant,
        'notes': t.notes,
        'transaction_date': t.transactionDate.toIso8601String(),
        'sync_status': 'pending',
      },
      where: 'id = ?',
      whereArgs: [t.id],
    );
  }

  Future<void> softDelete(String id) async {
    final db = await _db;
    await db.update('transactions', {'is_deleted': 1, 'sync_status': 'pending'},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, double>> getSummary(DateTime from, DateTime to) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''SELECT type, SUM(amount) as total FROM transactions
         WHERE is_deleted = 0 AND transaction_date >= ? AND transaction_date <= ?
         GROUP BY type''',
      [from.toIso8601String(), to.toIso8601String()],
    );
    double income = 0, expense = 0;
    for (final r in rows) {
      final total = (r['total'] as num).toDouble();
      if (r['type'] == 'credit') income = total;
      if (r['type'] == 'debit') expense = total;
    }
    return {'income': income, 'expense': expense, 'savings': income - expense};
  }

  Future<Map<String, double>> getSpendByCategory(DateTime from, DateTime to) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''SELECT category_id, SUM(amount) as total FROM transactions
         WHERE is_deleted = 0 AND type = 'debit'
           AND transaction_date >= ? AND transaction_date <= ?
         GROUP BY category_id''',
      [from.toIso8601String(), to.toIso8601String()],
    );
    return {for (final r in rows) (r['category_id'] as String? ?? 'Uncategorized'): (r['total'] as num).toDouble()};
  }

  /// Returns {yyyy-MM-dd → {debit: X, credit: Y}} for the given range.
  Future<Map<String, Map<String, double>>> getDailyTotals(DateTime from, DateTime to) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''SELECT strftime('%Y-%m-%d', transaction_date) as day, type, SUM(amount) as total
         FROM transactions
         WHERE is_deleted = 0 AND transaction_date >= ? AND transaction_date <= ?
         GROUP BY day, type''',
      [from.toIso8601String(), to.toIso8601String()],
    );
    final result = <String, Map<String, double>>{};
    for (final r in rows) {
      final day = r['day'] as String;
      final type = r['type'] as String;
      result[day] ??= {};
      result[day]![type] = (r['total'] as num).toDouble();
    }
    return result;
  }

  /// Top merchants by spend for the period.
  Future<List<MapEntry<String, double>>> getTopMerchants(DateTime from, DateTime to, {int limit = 5}) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''SELECT COALESCE(merchant, description) as name, SUM(amount) as total
         FROM transactions
         WHERE is_deleted = 0 AND type = 'debit'
           AND transaction_date >= ? AND transaction_date <= ?
           AND (merchant IS NOT NULL OR description IS NOT NULL)
         GROUP BY name ORDER BY total DESC LIMIT ?''',
      [from.toIso8601String(), to.toIso8601String(), limit],
    );
    return rows
        .map((r) => MapEntry(r['name'] as String? ?? '—', (r['total'] as num).toDouble()))
        .toList();
  }

  /// Income + expense totals for the last [months] calendar months.
  Future<List<Map<String, dynamic>>> getMonthlyTotals({int months = 6}) async {
    final db = await _db;
    final now = DateTime.now();
    final from = DateTime(now.year, now.month - months + 1, 1);
    final rows = await db.rawQuery(
      '''SELECT strftime('%Y-%m', transaction_date) as month, type, SUM(amount) as total
         FROM transactions
         WHERE is_deleted = 0 AND transaction_date >= ?
         GROUP BY month, type ORDER BY month ASC''',
      [from.toIso8601String()],
    );
    final byMonth = <String, Map<String, double>>{};
    for (final r in rows) {
      final month = r['month'] as String;
      final type = r['type'] as String;
      byMonth[month] ??= {'income': 0.0, 'expense': 0.0};
      if (type == 'credit') byMonth[month]!['income'] = (r['total'] as num).toDouble();
      if (type == 'debit') byMonth[month]!['expense'] = (r['total'] as num).toDouble();
    }
    return byMonth.entries
        .map((e) => {'month': e.key, 'income': e.value['income']!, 'expense': e.value['expense']!})
        .toList();
  }

  /// Build a CSV string for all transactions in the range.
  Future<String> exportCsv(DateTime from, DateTime to) async {
    final txns = await getAll(from: from, to: to, limit: 5000);
    final buf = StringBuffer();
    buf.writeln('Date,Description,Merchant,Type,Amount,Currency,Source,Notes');
    for (final t in txns) {
      String esc(String? s) => '"${(s ?? '').replaceAll('"', '""')}"';
      buf.writeln([
        t.transactionDate.toIso8601String().substring(0, 10),
        esc(t.description),
        esc(t.merchant),
        t.type == TransactionType.debit ? 'Expense' : 'Income',
        t.amount.toStringAsFixed(2),
        t.currency,
        t.source.name,
        esc(t.notes),
      ].join(','));
    }
    return buf.toString();
  }

  Future<List<Transaction>> getPending(String userId) async {
    final db = await _db;
    final rows = await db.query(
      'transactions',
      where: 'user_id = ? AND sync_status = ? AND is_deleted = 0',
      whereArgs: [userId, 'pending'],
    );
    return rows.map(_fromMap).toList();
  }

  Future<void> markSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _db;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.execute(
      'UPDATE transactions SET sync_status = ? WHERE id IN ($placeholders)',
      ['synced', ...ids],
    );
  }

  static String _typeStr(TransactionType t) =>
      const ['debit', 'credit', 'transfer'][t.index];

  static String _sourceStr(TransactionSource s) =>
      const ['manual', 'gmail', 'sms', 'receipt'][s.index];

  static Transaction _fromMap(Map<String, dynamic> m) => Transaction(
        id: m['id'] as String,
        userId: m['user_id'] as String,
        accountId: m['account_id'] as String,
        categoryId: m['category_id'] as String?,
        type: TransactionType.values.firstWhere((t) => ['debit', 'credit', 'transfer'][t.index] == m['type']),
        amount: (m['amount'] as num).toDouble(),
        currency: m['currency'] as String,
        description: m['description'] as String,
        merchant: m['merchant'] as String?,
        source: TransactionSource.values.firstWhere((s) => ['manual', 'gmail', 'sms', 'receipt'][s.index] == m['source']),
        notes: m['notes'] as String?,
        isRecurring: (m['is_recurring'] as int) == 1,
        transactionDate: DateTime.parse(m['transaction_date'] as String),
        createdAt: DateTime.parse(m['created_at'] as String),
        isDeleted: (m['is_deleted'] as int) == 1,
      );
}
