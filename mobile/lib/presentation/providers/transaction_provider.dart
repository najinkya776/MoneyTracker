import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../domain/entities/transaction.dart';
import 'auth_provider.dart';

final transactionRepositoryProvider = Provider((ref) => TransactionRepository());

final transactionsProvider = FutureProvider.family<List<Transaction>, TransactionFilter>((ref, filter) async {
  final repo = ref.read(transactionRepositoryProvider);
  final results = await repo.getAll(
    accountId: filter.accountId,
    categoryId: filter.categoryId,
    from: filter.from,
    to: filter.to,
    type: filter.type,
    limit: filter.limit,
    offset: filter.offset,
  );
  return results;
});

final recentTransactionsProvider = FutureProvider<List<Transaction>>((ref) async {
  final repo = ref.read(transactionRepositoryProvider);
  final results = await repo.getAll(limit: 10);
  return results;
});

final monthlySummaryProvider = FutureProvider<Map<String, double>>((ref) async {
  final repo = ref.read(transactionRepositoryProvider);
  final now = DateTime.now();
  final from = DateTime(now.year, now.month, 1);
  final to = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
  return repo.getSummary(from, to);
});

final spendByCategoryProvider = FutureProvider.family<Map<String, double>, DateRange>((ref, range) async {
  final repo = ref.read(transactionRepositoryProvider);
  return repo.getSpendByCategory(range.from, range.to);
});

final summaryForRangeProvider = FutureProvider.family<Map<String, double>, DateRange>((ref, range) async {
  final repo = ref.read(transactionRepositoryProvider);
  return repo.getSummary(range.from, range.to);
});

final dailyTotalsProvider = FutureProvider.family<Map<String, Map<String, double>>, DateRange>((ref, range) async {
  final repo = ref.read(transactionRepositoryProvider);
  return repo.getDailyTotals(range.from, range.to);
});

final topMerchantsProvider = FutureProvider.family<List<MapEntry<String, double>>, DateRange>((ref, range) async {
  final repo = ref.read(transactionRepositoryProvider);
  return repo.getTopMerchants(range.from, range.to);
});

final monthlyTrendProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.read(transactionRepositoryProvider);
  return repo.getMonthlyTotals();
});

class TransactionNotifier extends StateNotifier<AsyncValue<void>> {
  final TransactionRepository _repo;
  final Ref _ref;

  TransactionNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<Transaction?> addTransaction({
    required String accountId,
    String? categoryId,
    required TransactionType type,
    required double amount,
    required String currency,
    required String description,
    String? merchant,
    String? notes,
    required DateTime transactionDate,
  }) async {
    try {
      state = const AsyncValue.loading();
      final user = _ref.read(authStateProvider).value;
      if (user == null) throw Exception('Not authenticated');

      final transaction = await _repo.create(
        accountId: accountId,
        categoryId: categoryId,
        type: type,
        amount: amount,
        currency: currency,
        description: description,
        merchant: merchant,
        notes: notes,
        transactionDate: transactionDate,
        userId: user.uid,
      );
      state = const AsyncValue.data(null);
      return transaction;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  Future<void> deleteTransaction(String id) async {
    try {
      state = const AsyncValue.loading();
      await _repo.softDelete(id);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final transactionNotifierProvider =
    StateNotifierProvider<TransactionNotifier, AsyncValue<void>>((ref) {
  return TransactionNotifier(ref.read(transactionRepositoryProvider), ref);
});

class TransactionFilter {
  final String? accountId;
  final String? categoryId;
  final DateTime? from;
  final DateTime? to;
  final TransactionType? type;
  final int limit;
  final int offset;

  const TransactionFilter({
    this.accountId,
    this.categoryId,
    this.from,
    this.to,
    this.type,
    this.limit = 50,
    this.offset = 0,
  });

  @override
  bool operator ==(Object other) =>
      other is TransactionFilter &&
      accountId == other.accountId &&
      categoryId == other.categoryId &&
      from == other.from &&
      to == other.to &&
      type == other.type &&
      limit == other.limit &&
      offset == other.offset;

  @override
  int get hashCode => Object.hash(accountId, categoryId, from, to, type, limit, offset);
}

class DateRange {
  final DateTime from;
  final DateTime to;
  const DateRange({required this.from, required this.to});

  @override
  bool operator ==(Object other) =>
      other is DateRange && from == other.from && to == other.to;

  @override
  int get hashCode => Object.hash(from, to);
}
