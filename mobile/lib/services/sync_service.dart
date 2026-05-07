import '../core/network/api_client.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/category_repository.dart';
import '../domain/entities/transaction.dart';
import '../domain/entities/account.dart';
import '../domain/entities/category.dart';

class SyncResult {
  final int accounts;
  final int categories;
  final int transactions;
  final List<String> errors;

  const SyncResult({
    this.accounts = 0,
    this.categories = 0,
    this.transactions = 0,
    this.errors = const [],
  });

  int get total => accounts + categories + transactions;
  bool get hasErrors => errors.isNotEmpty;
  bool get nothingToDo => total == 0 && errors.isEmpty;

  static const empty = SyncResult();
}

class SyncService {
  final ApiClient _api;
  final TransactionRepository _txnRepo;
  final AccountRepository _accRepo;
  final CategoryRepository _catRepo;

  const SyncService({
    required ApiClient api,
    required TransactionRepository txnRepo,
    required AccountRepository accRepo,
    required CategoryRepository catRepo,
  })  : _api = api,
        _txnRepo = txnRepo,
        _accRepo = accRepo,
        _catRepo = catRepo;

  Future<SyncResult> push(String userId) async {
    final pendingCats = await _catRepo.getPending();
    final pendingAccs = await _accRepo.getPending(userId);
    final pendingTxns = await _txnRepo.getPending(userId);

    if (pendingCats.isEmpty && pendingAccs.isEmpty && pendingTxns.isEmpty) {
      return SyncResult.empty;
    }

    final resp = await _api.post('/sync', data: {
      'categories': pendingCats.map(_catMap).toList(),
      'accounts': pendingAccs.map(_accMap).toList(),
      'transactions': pendingTxns.map(_txnMap).toList(),
    });

    final data = resp.data as Map<String, dynamic>;
    final syncedAccs = data['synced_accounts'] as int? ?? 0;
    final syncedCats = data['synced_categories'] as int? ?? 0;
    final syncedTxns = data['synced_transactions'] as int? ?? 0;
    final errors = (data['errors'] as List<dynamic>?)?.cast<String>() ?? [];

    if (syncedCats > 0) await _catRepo.markSynced(pendingCats.map((c) => c.id).toList());
    if (syncedAccs > 0) await _accRepo.markSynced(pendingAccs.map((a) => a.id).toList());
    if (syncedTxns > 0) await _txnRepo.markSynced(pendingTxns.map((t) => t.id).toList());

    return SyncResult(
      accounts: syncedAccs,
      categories: syncedCats,
      transactions: syncedTxns,
      errors: errors,
    );
  }

  static Map<String, dynamic> _catMap(Category c) => {
        'id': c.id,
        'name': c.name,
        'icon': c.icon,
        'color': c.color,
        'type': ['expense', 'income', 'transfer'][c.type.index],
        'is_system': c.isSystem,
        'created_at': c.createdAt.toIso8601String(),
      };

  static Map<String, dynamic> _accMap(Account a) => {
        'id': a.id,
        'name': a.name,
        'type': ['bank', 'credit_card', 'cash', 'wallet'][a.type.index],
        'institution': a.institution,
        'currency': a.currency,
        'current_balance': a.currentBalance,
        'color': a.color,
        'icon': a.icon,
        'is_active': a.isActive,
        'created_at': a.createdAt.toIso8601String(),
      };

  static Map<String, dynamic> _txnMap(Transaction t) => {
        'id': t.id,
        'account_id': t.accountId,
        'category_id': t.categoryId,
        'type': ['debit', 'credit', 'transfer'][t.type.index],
        'amount': t.amount,
        'currency': t.currency,
        'description': t.description,
        'merchant': t.merchant,
        'source': ['manual', 'gmail', 'sms', 'receipt'][t.source.index],
        'source_ref': null,
        'notes': t.notes,
        'is_recurring': t.isRecurring,
        'is_deleted': t.isDeleted,
        'transaction_date': t.transactionDate.toIso8601String(),
        'created_at': t.createdAt.toIso8601String(),
      };
}
