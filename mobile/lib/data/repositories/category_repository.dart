import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:uuid/uuid.dart';
import '../local/db_service.dart';
import '../../domain/entities/category.dart';

class CategoryRepository {
  final _uuid = const Uuid();
  Future<Database> get _db => DbService.instance;

  static final List<Map<String, String>> _defaults = [
    {'name': 'Food & Dining', 'icon': 'restaurant', 'color': '#E74C3C', 'type': 'expense'},
    {'name': 'Groceries', 'icon': 'local_grocery_store', 'color': '#2ECC71', 'type': 'expense'},
    {'name': 'Transport', 'icon': 'directions_bus', 'color': '#3498DB', 'type': 'expense'},
    {'name': 'Fuel', 'icon': 'local_gas_station', 'color': '#F39C12', 'type': 'expense'},
    {'name': 'Shopping', 'icon': 'shopping_bag', 'color': '#9B59B6', 'type': 'expense'},
    {'name': 'Entertainment', 'icon': 'movie', 'color': '#E91E63', 'type': 'expense'},
    {'name': 'Health & Medical', 'icon': 'local_hospital', 'color': '#1ABC9C', 'type': 'expense'},
    {'name': 'Utilities', 'icon': 'bolt', 'color': '#F39C12', 'type': 'expense'},
    {'name': 'Rent & Housing', 'icon': 'home', 'color': '#34495E', 'type': 'expense'},
    {'name': 'Education', 'icon': 'school', 'color': '#3498DB', 'type': 'expense'},
    {'name': 'Travel', 'icon': 'flight', 'color': '#00BCD4', 'type': 'expense'},
    {'name': 'Insurance', 'icon': 'security', 'color': '#607D8B', 'type': 'expense'},
    {'name': 'Subscriptions', 'icon': 'subscriptions', 'color': '#8BC34A', 'type': 'expense'},
    {'name': 'Personal Care', 'icon': 'face', 'color': '#FF9800', 'type': 'expense'},
    {'name': 'Gifts & Donations', 'icon': 'card_giftcard', 'color': '#E74C3C', 'type': 'expense'},
    {'name': 'Other Expense', 'icon': 'more_horiz', 'color': '#95A5A6', 'type': 'expense'},
    {'name': 'Salary', 'icon': 'work', 'color': '#2ECC71', 'type': 'income'},
    {'name': 'Freelance', 'icon': 'computer', 'color': '#27AE60', 'type': 'income'},
    {'name': 'Business', 'icon': 'business', 'color': '#16A085', 'type': 'income'},
    {'name': 'Investments', 'icon': 'trending_up', 'color': '#2980B9', 'type': 'income'},
    {'name': 'Other Income', 'icon': 'attach_money', 'color': '#8BC34A', 'type': 'income'},
  ];

  Future<List<Category>> getAll() async {
    final db = await _db;
    final rows = await db.query('categories', orderBy: 'name ASC');
    return rows.map(_fromMap).toList();
  }

  Future<List<Category>> getByType(CategoryType type) async {
    final db = await _db;
    final typeStr = const ['expense', 'income', 'transfer'][type.index];
    final rows = await db.query('categories', where: 'type = ?', whereArgs: [typeStr]);
    return rows.map(_fromMap).toList();
  }

  Future<Category?> getById(String id) async {
    final db = await _db;
    final rows = await db.query('categories', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  Future<void> seedDefaults(String userId) async {
    final db = await _db;
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM categories'));
    if ((count ?? 0) > 0) return;

    final now = DateTime.now().toIso8601String();
    final batch = db.batch();
    for (final d in _defaults) {
      batch.insert('categories', {
        'id': _uuid.v4(),
        'user_id': null,
        'name': d['name'],
        'icon': d['icon'],
        'color': d['color'],
        'type': d['type'],
        'is_system': 1,
        'created_at': now,
        'sync_status': 'synced',
      });
    }
    await batch.commit(noResult: true);
  }

  Future<Category> createCustom({
    required String userId,
    required String name,
    required String icon,
    required String color,
    required CategoryType type,
  }) async {
    final db = await _db;
    final id = _uuid.v4();
    final now = DateTime.now();
    final typeStr = const ['expense', 'income', 'transfer'][type.index];
    final map = {
      'id': id,
      'user_id': userId,
      'name': name,
      'icon': icon,
      'color': color,
      'type': typeStr,
      'is_system': 0,
      'created_at': now.toIso8601String(),
      'sync_status': 'pending',
    };
    await db.insert('categories', map);
    return _fromMap(map);
  }

  Future<List<Category>> getPending() async {
    final db = await _db;
    final rows = await db.query(
      'categories',
      where: 'sync_status = ? AND is_system = 0',
      whereArgs: ['pending'],
    );
    return rows.map(_fromMap).toList();
  }

  Future<void> markSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _db;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.execute(
      'UPDATE categories SET sync_status = ? WHERE id IN ($placeholders)',
      ['synced', ...ids],
    );
  }

  static Category _fromMap(Map<String, dynamic> m) => Category(
        id: m['id'] as String,
        userId: m['user_id'] as String?,
        name: m['name'] as String,
        icon: m['icon'] as String,
        color: m['color'] as String,
        parentId: m['parent_id'] as String?,
        type: CategoryType.values.firstWhere(
            (t) => ['expense', 'income', 'transfer'][t.index] == m['type']),
        isSystem: (m['is_system'] as int) == 1,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
